<#
.SYNOPSIS
    Small admin tool to inspect machine state and onboard a new employee.
.DESCRIPTION
    With no -Action parameter, shows an interactive menu.
    With -Action, runs one entry and exits (for scripts and scheduled tasks).
.PARAMETER Action
    The action to run: Disk, Users, Check, or NewUser.
.PARAMETER UserName
    The account name (3-16 lowercase letters or digits) for Check or NewUser.
.EXAMPLE
    .\tool.ps1 -Action Disk
.EXAMPLE
    .\tool.ps1 -Action Check -UserName dabenova
#>
param(
    [ValidateSet('Disk', 'Users', 'Check', 'NewUser')]
    [string]$Action,
    [string]$UserName
)

function Test-ValidUserName {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) {
        Write-Host "tool.ps1: give a user name, for example: .\tool.ps1 -Action Check -UserName dabenova"
        exit 2
    }
    if ($Name -cmatch '^[a-z][a-z0-9]{2,15}$') {
        return
    }
    Write-Host "tool.ps1: user name must be 3-16 lowercase letters or digits, got '$Name'"
    exit 2
}

function Invoke-Disk {
    Get-PSDrive -PSProvider FileSystem
}

function Invoke-Users {
    quser
}

function Invoke-Check {
    param([string]$Name)
    Test-ValidUserName $Name
    net user $Name
}

function Invoke-NewUser {
    param([string]$Name)
    Test-ValidUserName $Name

    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        Write-Host "tool.ps1: NewUser requires Administrator privileges."
        exit 1
    }

    if (Get-LocalUser -Name $Name -ErrorAction SilentlyContinue) {
        Write-Host "tool.ps1: account '$Name' already exists - nothing changed."
        exit 3
    }

    if (-not (Get-LocalGroup -Name 'staff' -ErrorAction SilentlyContinue)) {
        New-LocalGroup -Name 'staff' | Out-Null
    }

    $pw = Read-Host -AsSecureString "Password for $Name"
    New-LocalUser -Name $Name -Password $pw | Out-Null
    Add-LocalGroupMember -Group 'Users' -Member $Name
    Add-LocalGroupMember -Group 'staff' -Member $Name
    net user $Name /logonpasswordchg:yes | Out-Null
    Write-Host "tool.ps1: account '$Name' created in groups Users and staff (password change forced at first logon)."
}

if (-not $Action) {
    Write-Host "=== Admin Tool (PowerShell) ==="
    Write-Host "1) Disk"
    Write-Host "2) Users"
    Write-Host "3) Check"
    Write-Host "4) NewUser"
    $choice = Read-Host "Choose an entry [1-4 or name]"
    switch ($choice.ToLower()) {
        { $_ -in '1', 'disk' }    { Invoke-Disk }
        { $_ -in '2', 'users' }   { Invoke-Users }
        { $_ -in '3', 'check' }   { $u = Read-Host "User name"; Invoke-Check $u }
        { $_ -in '4', 'newuser' } { $u = Read-Host "User name"; Invoke-NewUser $u }
        default {
            Write-Host "tool.ps1: '$choice' is not an entry. Use Disk, Users, Check or NewUser."
            exit 2
        }
    }
    exit 0
}

switch ($Action) {
    'Disk'    { Invoke-Disk }
    'Users'   { Invoke-Users }
    'Check'   { Invoke-Check $UserName }
    'NewUser' { Invoke-NewUser $UserName }
}
