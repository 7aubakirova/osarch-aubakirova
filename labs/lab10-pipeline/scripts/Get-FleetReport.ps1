[CmdletBinding()]
param(
    [string]$InputCsv  = (Join-Path $PSScriptRoot '..\input\staff-fixed.csv'),
    [string]$OutputDir = (Join-Path $PSScriptRoot '..\output')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not (Test-Path -Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

# 47. Сбор живых данных системы
$osInfo     = Get-CimInstance -ClassName Win32_OperatingSystem
$csInfo     = Get-CimInstance -ClassName Win32_ComputerSystem
$sysDrive   = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='C:'"
$uptimeSpan = (Get-Date) - $osInfo.LastBootUpTime

$live = [PSCustomObject]@{
    Hostname     = $env:COMPUTERNAME
    OSVersion    = "$($osInfo.Caption) ($($osInfo.Version))"
    MemoryGB     = [math]::Round($csInfo.TotalPhysicalMemory / 1GB, 2)
    FreeDiskGB   = [math]::Round($sysDrive.FreeSpace / 1GB, 2)
    Uptime       = '{0}d {1}h {2}m' -f $uptimeSpan.Days, $uptimeSpan.Hours, $uptimeSpan.Minutes
    LoggedOnUser = $env:USERNAME
}

# 48. Импорт CSV с разделителем ';'
if (-not (Test-Path -Path $InputCsv)) {
    throw "Входной CSV не найден: $InputCsv"
}
$rawRows = Import-Csv -Path $InputCsv -Delimiter ';'

# 49. Очистка и маркировка строк (без молчаливого удаления)
$seenIds      = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$cleanedRows  = [System.Collections.Generic.List[object]]::new()
$flaggedCount = 0

foreach ($row in $rawRows) {
    $issues = [System.Collections.Generic.List[string]]::new()

    $tabNo    = "$($row.'Таб.№')".Trim()
    $fullName = "$($row.'ФИО')".Trim()
    $position = "$($row.'Должность')".Trim()
    $rawDept  = "$($row.'Отдел')".Trim()
    $email    = "$($row.'E-mail')".Trim()
    $rawDate  = "$($row.'Дата приёма')".Trim()

    # Проверка обязательных полей
    if ([string]::IsNullOrWhiteSpace($fullName)) { $issues.Add('Нет ФИО') }
    if ([string]::IsNullOrWhiteSpace($email))    { $issues.Add('Нет E-mail') }

    # Нормализация отдела
    if ([string]::IsNullOrWhiteSpace($rawDept)) {
        $department = 'Без отдела'
        $issues.Add('Нет отдела')
    } else {
        $department = (Get-Culture).TextInfo.ToTitleCase($rawDept.ToLower())
    }

    # Проверка и нормализация даты
    $parsedDate = [datetime]::MinValue
    $hireDate   = ''
    if ([string]::IsNullOrWhiteSpace($rawDate)) {
        $issues.Add('Нет даты приёма')
    } elseif ([datetime]::TryParse($rawDate, [ref]$parsedDate)) {
        $hireDate = $parsedDate.ToString('yyyy-MM-dd')
    } else {
        $hireDate = $rawDate
        $issues.Add("Неверный формат даты: $rawDate")
    }

    # Проверка дубликатов по Таб.№
    if (-not [string]::IsNullOrWhiteSpace($tabNo) -and -not $seenIds.Add($tabNo)) {
        $issues.Add('Дубликат Таб.№')
    }

    $status = if ($issues.Count -gt 0) { 'Flagged' } else { 'OK' }
    if ($status -eq 'Flagged') { $flaggedCount++ }

    # 50. Объединение с живыми данными
    $cleanedRows.Add([PSCustomObject]@{
        TabNo        = $tabNo
        FullName     = $fullName
        Position     = $position
        Department   = $department
        Email        = $email
        HireDate     = $hireDate
        Hostname     = $live.Hostname
        OSVersion    = $live.OSVersion
        MemoryGB     = $live.MemoryGB
        FreeDiskGB   = $live.FreeDiskGB
        Uptime       = $live.Uptime
        LoggedOnUser = $live.LoggedOnUser
        Status       = $status
        Issues       = ($issues -join '; ')
    })
}

# Сортировка (без Format-Table в конвейере)
$sortedRows = $cleanedRows | Sort-Object -Property Department, FullName

# 51a. Экспорт чистого CSV
$csvOut = Join-Path $OutputDir 'fleet-clean.csv'
$sortedRows | Export-Csv -Path $csvOut -NoTypeInformation -Encoding utf8

# 51b. Экспорт HTML-отчёта с группировкой по отделам
$htmlOut = Join-Path $OutputDir 'fleet-report.html'
$groups  = $sortedRows | Group-Object -Property Department | Sort-Object -Property Name

$style = @'
<style>
  body { font-family: Segoe UI, Arial, sans-serif; margin: 24px; color: #1f2937; background: #f9fafb; }
  h1 { margin-bottom: 4px; }
  .meta { color: #4b5563; font-size: 0.9em; margin-bottom: 20px; }
  h2 { margin-top: 28px; padding-bottom: 6px; border-bottom: 2px solid #2563eb; color: #1e3a8a; }
  table { width: 100%; border-collapse: collapse; background: #fff; margin-top: 8px; }
  th, td { padding: 8px 10px; border: 1px solid #d1d5db; text-align: left; font-size: 0.88em; }
  th { background: #eff6ff; font-weight: 600; }
  tr.flagged { background: #fef2f2; }
  .badge-ok { color: #166534; font-weight: 600; }
  .badge-flagged { color: #991b1b; font-weight: 600; }
</style>
'@

$sections = foreach ($g in $groups) {
    $rowsHtml = foreach ($r in $g.Group) {
        $trClass = if ($r.Status -eq 'Flagged') { ' class="flagged"' } else { '' }
        $badge   = if ($r.Status -eq 'Flagged') { '<span class="badge-flagged">Flagged</span>' } else { '<span class="badge-ok">OK</span>' }
        "<tr$trClass>
            <td>$([System.Net.WebUtility]::HtmlEncode($r.TabNo))</td>
            <td>$([System.Net.WebUtility]::HtmlEncode($r.FullName))</td>
            <td>$([System.Net.WebUtility]::HtmlEncode($r.Position))</td>
            <td>$([System.Net.WebUtility]::HtmlEncode($r.Email))</td>
            <td>$([System.Net.WebUtility]::HtmlEncode($r.HireDate))</td>
            <td>$([System.Net.WebUtility]::HtmlEncode($r.Hostname))</td>
            <td>$badge</td>
            <td>$([System.Net.WebUtility]::HtmlEncode($r.Issues))</td>
        </tr>"
    }

    "<h2>$([System.Net.WebUtility]::HtmlEncode($g.Name)) ($($g.Count))</h2>
    <table>
      <thead>
        <tr>
          <th>Таб.№</th><th>ФИО</th><th>Должность</th><th>E-mail</th>
          <th>Дата приёма</th><th>Hostname</th><th>Статус</th><th>Проблемы</th>
        </tr>
      </thead>
      <tbody>
        $($rowsHtml -join "`n")
      </tbody>
    </table>"
}

$html = @"
<!DOCTYPE html>
<html lang="ru">
<head>
  <meta charset="utf-8">
  <title>Fleet Report</title>
  $style
</head>
<body>
  <h1>Отчёт по парку машин (Fleet Report)</h1>
  <p class="meta">
    Сформирован: $(Get-Date -Format 'yyyy-MM-dd HH:mm') |
    Хост: $([System.Net.WebUtility]::HtmlEncode($live.Hostname)) |
    ОС: $([System.Net.WebUtility]::HtmlEncode($live.OSVersion)) |
    ОЗУ: $($live.MemoryGB) ГБ |
    Свободно: $($live.FreeDiskGB) ГБ |
    Аптайм: $($live.Uptime) |
    Пользователь: $($live.LoggedOnUser) |
    Всего строк: $($sortedRows.Count) |
    Помечено (Flagged): $flaggedCount
  </p>
  $($sections -join "`n")
</body>
</html>
"@

$html | Set-Content -Path $htmlOut -Encoding utf8

Write-Host "Готово!" -ForegroundColor Green
Write-Host "  Всего строк : $($sortedRows.Count)"
Write-Host "  Помечено    : $flaggedCount"
Write-Host "  CSV         : $csvOut"
Write-Host "  HTML        : $htmlOut"
