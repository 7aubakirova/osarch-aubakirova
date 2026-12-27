<#
.SYNOPSIS
    Cleans the HR staff export and builds a report by department.
.DESCRIPTION
    Imports a UTF-8 HR staff CSV file, trims and normalises names, emails,
    department names, and hire dates (ISO yyyy-MM-dd), removes duplicate records
    by normalised email address, flags unrepairable records without dropping
    them, prints a summary to the console, and exports both a clean CSV
    (staff-clean.csv) and a readable HTML report (staff-report.html) grouped
    by department.
.PARAMETER InputPath
    Path to the source HR CSV file.
.PARAMETER OutputDir
    Directory where staff-clean.csv and staff-report.html will be written.
.EXAMPLE
    .\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
.EXAMPLE
    Get-Help .\Build-StaffReport.ps1 -Full
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$InputPath,

    [Parameter(Mandatory)]
    [string]$OutputDir
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Validate input file without dumping a stack trace
if (-not (Test-Path -LiteralPath $InputPath -PathType Leaf)) {
    [Console]::Error.WriteLine("ERROR: Input file not found: $InputPath")
    exit 1
}

# Ensure output directory exists
if (-not (Test-Path -LiteralPath $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

function Normalize-Name {
    param([string]$Raw)
    if ([string]::IsNullOrWhiteSpace($Raw)) { return '' }
    $collapsed = ($Raw.Trim() -replace '\s+', ' ')
    $textInfo = [System.Globalization.CultureInfo]::InvariantCulture.TextInfo
    return $textInfo.ToTitleCase($collapsed.ToLowerInvariant())
}

function Normalize-Department {
    param([string]$Raw)
    if ([string]::IsNullOrWhiteSpace($Raw)) { return '' }
    $key = ($Raw.Trim() -replace '\s+', ' ').ToLowerInvariant()
    switch ($key) {
        'it'                     { return 'IT' }
        'i.t.'                   { return 'IT' }
        'information technology' { return 'IT' }
        'fin'                    { return 'Finance' }
        'finance'                { return 'Finance' }
        'hr'                     { return 'HR' }
        'human resources'        { return 'HR' }
        'ops'                    { return 'Operations' }
        'operations'             { return 'Operations' }
        'sales'                  { return 'Sales' }
        default                  { return ($Raw.Trim() -replace '\s+', ' ') }
    }
}

function Normalize-Date {
    param([string]$Raw)
    if ([string]::IsNullOrWhiteSpace($Raw)) { return [pscustomobject]@{ Ok = $false; Value = '' } }
    $s = $Raw.Trim()
    $formats = @('yyyy-MM-dd', 'dd.MM.yyyy', 'd.M.yyyy', 'M/d/yyyy', 'MM/dd/yyyy')
    $parsed = [datetime]::MinValue
    foreach ($fmt in $formats) {
        if ([datetime]::TryParseExact(
                $s,
                $fmt,
                [System.Globalization.CultureInfo]::InvariantCulture,
                [System.Globalization.DateTimeStyles]::None,
                [ref]$parsed)) {
            return [pscustomobject]@{ Ok = $true; Value = $parsed.ToString('yyyy-MM-dd') }
        }
    }
    return [pscustomobject]@{ Ok = $false; Value = $s }
}

function Html-Encode {
    param([string]$Text)
    if ($null -eq $Text) { return '' }
    return [System.Net.WebUtility]::HtmlEncode($Text)
}

$rawRows = @(Import-Csv -LiteralPath $InputPath -Encoding UTF8)
$rowsIn = $rawRows.Count
$seenEmails = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$duplicatesRemoved = 0
$flaggedCount = 0
$cleanRecords = [System.Collections.Generic.List[object]]::new()

foreach ($row in $rawRows) {
    $empId = "$($row.EmployeeID)".Trim()
    $name  = Normalize-Name "$($row.FullName)"
    $email = "$($row.Email)".Trim().ToLowerInvariant()
    $dept  = Normalize-Department "$($row.Department)"
    $pos   = "$($row.Position)".Trim() -replace '\s+', ' '
    $dateInfo = Normalize-Date "$($row.HireDate)"
    $salaryRaw = "$($row.Salary)".Trim()

    # Deduplicate by non-empty normalised email
    if (-not [string]::IsNullOrWhiteSpace($email)) {
        if (-not $seenEmails.Add($email)) {
            $duplicatesRemoved++
            continue
        }
    }

    # Check for unrepairable issues (flag, never drop silently)
    $issues = [System.Collections.Generic.List[string]]::new()
    if ([string]::IsNullOrWhiteSpace($empId)) { $issues.Add('Missing EmployeeID') }
    if ([string]::IsNullOrWhiteSpace($name))  { $issues.Add('Missing FullName') }
    if ([string]::IsNullOrWhiteSpace($email)) { $issues.Add('Missing Email') }
    if ([string]::IsNullOrWhiteSpace($dept))  { $issues.Add('Missing Department') }
    if (-not $dateInfo.Ok) { $issues.Add("Invalid HireDate ($($dateInfo.Value))") }

    $salaryNum = 0
    if (-not [double]::TryParse($salaryRaw, [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$salaryNum)) {
        $issues.Add("Invalid Salary ($salaryRaw)")
    }

    $status = if ($issues.Count -eq 0) { 'Clean' } else { 'Flagged' }
    if ($status -eq 'Flagged') { $flaggedCount++ }

    $cleanRecords.Add([pscustomobject]@{
        EmployeeID = $empId
        FullName   = $name
        Email      = $email
        Department = $dept
        Position   = $pos
        HireDate   = $dateInfo.Value
        Salary     = $salaryRaw
        Status     = $status
        Issues     = ($issues -join '; ')
    })
}

# Export clean CSV (includes Flagged rows marked with Status/Issues — nothing dropped silently)
$csvPath = Join-Path -Path $OutputDir -ChildPath 'staff-clean.csv'
$cleanRecords | Export-Csv -LiteralPath $csvPath -Encoding UTF8

# Build HTML report grouped by department
$cleanOnly = @($cleanRecords | Where-Object { $_.Status -eq 'Clean' })
$flaggedOnly = @($cleanRecords | Where-Object { $_.Status -eq 'Flagged' })

$deptSections = [System.Text.StringBuilder]::new()
$deptGroups = $cleanOnly | Group-Object -Property Department | Sort-Object -Property Name
foreach ($g in $deptGroups) {
    $totalSalary = ($g.Group | ForEach-Object { [double]$_.Salary } | Measure-Object -Sum).Sum
    [void]$deptSections.AppendLine("<section>")
    [void]$deptSections.AppendLine("<h2>$(Html-Encode $g.Name) ($($g.Count) staff | Total Salary: $($totalSalary.ToString('N0')))</h2>")
    [void]$deptSections.AppendLine("<table><thead><tr><th>ID</th><th>Full Name</th><th>Email</th><th>Position</th><th>Hire Date</th><th>Salary</th></tr></thead><tbody>")
    foreach ($p in ($g.Group | Sort-Object FullName)) {
        [void]$deptSections.AppendLine(
            "<tr><td>$(Html-Encode $p.EmployeeID)</td><td>$(Html-Encode $p.FullName)</td><td>$(Html-Encode $p.Email)</td><td>$(Html-Encode $p.Position)</td><td>$(Html-Encode $p.HireDate)</td><td class='num'>$(Html-Encode $p.Salary)</td></tr>"
        )
    }
    [void]$deptSections.AppendLine("</tbody></table></section>")
}

$flaggedHtml = [System.Text.StringBuilder]::new()
if ($flaggedOnly.Count -gt 0) {
    [void]$flaggedHtml.AppendLine("<section class='flagged'>")
    [void]$flaggedHtml.AppendLine("<h2>Flagged / Unrepairable Records ($($flaggedOnly.Count))</h2>")
    [void]$flaggedHtml.AppendLine("<table><thead><tr><th>ID</th><th>Full Name</th><th>Email</th><th>Department</th><th>Hire Date</th><th>Issues</th></tr></thead><tbody>")
    foreach ($f in $flaggedOnly) {
        [void]$flaggedHtml.AppendLine(
            "<tr><td>$(Html-Encode $f.EmployeeID)</td><td>$(Html-Encode $f.FullName)</td><td>$(Html-Encode $f.Email)</td><td>$(Html-Encode $f.Department)</td><td>$(Html-Encode $f.HireDate)</td><td>$(Html-Encode $f.Issues)</td></tr>"
        )
    }
    [void]$flaggedHtml.AppendLine("</tbody></table></section>")
}

$html = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>HR Staff Report by Department</title>
<style>
  body { font-family: Arial, sans-serif; margin: 24px; color: #222; }
  h1 { margin-bottom: 6px; }
  .summary { background: #f4f6f8; padding: 12px 16px; border-radius: 6px; margin-bottom: 20px; }
  table { border-collapse: collapse; width: 100%; margin-bottom: 20px; }
  th, td { border: 1px solid #d0d7de; padding: 8px 10px; text-align: left; }
  th { background: #f0f3f6; }
  .num { text-align: right; }
  .flagged h2 { color: #b42318; }
  .flagged th { background: #fef3f2; }
</style>
</head>
<body>
  <h1>HR Staff Report by Department</h1>
  <div class="summary">
    <strong>Rows in:</strong> $rowsIn &nbsp;|&nbsp;
    <strong>Duplicates removed:</strong> $duplicatesRemoved &nbsp;|&nbsp;
    <strong>Rows flagged (unrepairable):</strong> $flaggedCount &nbsp;|&nbsp;
    <strong>Clean records:</strong> $($cleanOnly.Count)
  </div>
  $($deptSections.ToString())
  $($flaggedHtml.ToString())
</body>
</html>
"@

$resolvedOut = (Resolve-Path -LiteralPath $OutputDir).ProviderPath; $htmlPath = Join-Path -Path $resolvedOut -ChildPath 'staff-report.html'
[System.IO.File]::WriteAllText($htmlPath, $html, [System.Text.UTF8Encoding]::new($true))

# Console summary
Write-Host "=== HR Staff Report Summary ==="
Write-Host "Rows in:                  $rowsIn"
Write-Host "Duplicates removed:       $duplicatesRemoved"
Write-Host "Rows flagged:             $flaggedCount"
Write-Host "Clean records written:    $($cleanOnly.Count)"
Write-Host "CSV output:               $csvPath"
Write-Host "HTML report:              $htmlPath"

