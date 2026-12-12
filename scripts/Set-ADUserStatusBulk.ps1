<#
.SYNOPSIS
    Bulk enable or disable Active Directory user accounts from a CSV file.

.DESCRIPTION
    Reads username and server columns from a CSV file and enables or disables
    each corresponding Active Directory account.

.PARAMETER Action
    Specify 'Enable' or 'Disable'.

.PARAMETER CsvPath
    Path to the CSV file containing username and server columns.

.PARAMETER Delimiter
    CSV delimiter character. Defaults to ';'.

.PARAMETER LogPath
    Optional path to append operation log entries. Defaults to .\output\user-status-ops.log.

.EXAMPLE
    .\Set-ADUserStatusBulk.ps1 -Action Disable -CsvPath ..\templates\user-status.csv -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [ValidateSet('Enable', 'Disable')]
    [string]$Action,

    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$CsvPath,

    [string]$Delimiter = ';',

    [string]$LogPath = (Join-Path -Path $PSScriptRoot -ChildPath '..\output\user-status-ops.log')
)

Import-Module ActiveDirectory -ErrorAction Stop

$logDir = Split-Path -Path $LogPath -Parent
if ($logDir -and -not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
}

$users = Import-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -Encoding UTF8

foreach ($user in $users) {
    $username = $user.username.Trim()
    $server = $user.server.Trim()

    if ([string]::IsNullOrWhiteSpace($username) -or [string]::IsNullOrWhiteSpace($server)) {
        Write-Warning "Skipping row with empty username or server."
        continue
    }

    try {
        if ($PSCmdlet.ShouldProcess("$username ($server)", "$Action AD Account")) {
            if ($Action -eq 'Enable') {
                Enable-ADAccount -Server $server -Identity $username -ErrorAction Stop
                $msg = "User '$username' enabled on '$server'."
                Write-Host $msg -ForegroundColor Cyan
            }
            else {
                Disable-ADAccount -Server $server -Identity $username -ErrorAction Stop
                $msg = "User '$username' disabled on '$server'."
                Write-Host $msg -ForegroundColor Yellow
            }
            Add-Content -LiteralPath $LogPath -Value "$(Get-Date -Format 's') [OK] $msg" -Encoding UTF8
        }
    }
    catch {
        $errMsg = "Failed to $Action user '$username' on '$server': $($_.Exception.Message)"
        Write-Error $errMsg
        Add-Content -LiteralPath $LogPath -Value "$(Get-Date -Format 's') [ERROR] $errMsg" -Encoding UTF8
    }
}
