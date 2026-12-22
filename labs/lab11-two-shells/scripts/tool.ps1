param(
    [string]$Action,
    [string]$Path = "."
)

$ErrorActionPreference = 'Stop'

function Show-Disk {
    Get-PSDrive -PSProvider FileSystem | Format-Table -AutoSize
}

function Show-Largest {
    param([string]$TargetPath)
    if (-not (Test-Path -Path $TargetPath -PathType Container)) {
        Write-Error "Directory '$TargetPath' does not exist. Provide a valid folder path." -ErrorAction Continue
        exit 2
    }
    Get-ChildItem -Path $TargetPath -File -Recurse -ErrorAction SilentlyContinue |
        Sort-Object Length -Descending |
        Select-Object -First 10 FullName, Length |
        Format-Table -AutoSize
}

function Show-Log {
    Get-WinEvent -LogName System -MaxEvents 20 |
        Select-Object TimeCreated, Id, LevelDisplayName, ProviderName |
        Format-Table -AutoSize
}

function Show-Users {
    try {
        quser 2>$null
        if ($LASTEXITCODE -ne 0) {
            Get-CimInstance Win32_ComputerSystem | Select-Object UserName
        }
    } catch {
        Get-CimInstance Win32_ComputerSystem | Select-Object UserName
    }
}

function Invoke-Action {
    param([string]$Choice, [string]$TargetPath)
    switch ($Choice.ToLower()) {
        { $_ -in '1','disk' }    { Show-Disk }
        { $_ -in '2','largest' } { Show-Largest -TargetPath $TargetPath }
        { $_ -in '3','log' }     { Show-Log }
        { $_ -in '4','users' }   { Show-Users }
        default {
            Write-Error "Unknown entry '$Choice'. Use: 1|disk, 2|largest [path], 3|log, or 4|users." -ErrorAction Continue
            exit 2
        }
    }
}

if (-not $Action) {
    Write-Host "=== System Admin Tool (PowerShell) ==="
    Write-Host "1) disk    - Show disk usage"
    Write-Host "2) largest - Show 10 largest files under a path"
    Write-Host "3) log     - Show last 20 log entries"
    Write-Host "4) users   - Show currently logged-on users"
    $choice = Read-Host "Choose an entry [1-4 or name]"
    if ($choice -in '2','largest') {
        $p = Read-Host "Enter directory path [default: .]"
        if (-not $p) { $p = "." }
        Invoke-Action -Choice $choice -TargetPath $p
    } else {
        Invoke-Action -Choice $choice -TargetPath "."
    }
} else {
    Invoke-Action -Choice $Action -TargetPath $Path
}
