<#
.SYNOPSIS
    Bulk move Active Directory user or computer objects to target OUs.

.DESCRIPTION
    Reads SamAccountName, DomainServer, and OU from a CSV file and moves each
    user or computer object to its specified Organizational Unit.

.PARAMETER ObjectType
    Specify 'User' or 'Computer'.

.PARAMETER CsvPath
    Path to the CSV file containing SamAccountName, DomainServer, and OU columns.

.PARAMETER Delimiter
    CSV delimiter character. Defaults to ';'.

.PARAMETER LogPath
    Optional path to append move log entries. Defaults to .\output\move-ou-ops.log.

.EXAMPLE
    .\Move-ADObjectOUBulk.ps1 -ObjectType User -CsvPath ..\templates\move-ou.csv -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [ValidateSet('User', 'Computer')]
    [string]$ObjectType,

    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$CsvPath,

    [string]$Delimiter = ';',

    [string]$LogPath = (Join-Path -Path $PSScriptRoot -ChildPath '..\output\move-ou-ops.log')
)

Import-Module ActiveDirectory -ErrorAction Stop

$logDir = Split-Path -Path $LogPath -Parent
if ($logDir -and -not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
}

$rows = Import-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -Encoding UTF8

foreach ($row in $rows) {
    $sam = $row.SamAccountName.Trim()
    $domainServer = $row.DomainServer.Trim()
    $targetOU = $row.OU.Trim()

    if ([string]::IsNullOrWhiteSpace($sam) -or [string]::IsNullOrWhiteSpace($targetOU)) {
        Write-Warning "Skipping row with empty SamAccountName or OU."
        continue
    }

    try {
        $adObject = if ($ObjectType -eq 'User') {
            Get-ADUser -Server $domainServer -Filter "SamAccountName -eq '$sam'" -ErrorAction Stop
        }
        else {
            Get-ADComputer -Server $domainServer -Filter "SamAccountName -eq '$sam'" -ErrorAction Stop
        }

        if (-not $adObject) {
            $msg = "$ObjectType '$sam' not found on '$domainServer'."
            Write-Warning $msg
            Add-Content -LiteralPath $LogPath -Value "$(Get-Date -Format 's') [WARN] $msg" -Encoding UTF8
            continue
        }

        if ($PSCmdlet.ShouldProcess("$sam -> $targetOU ($domainServer)", "Move AD $ObjectType")) {
            $adObject | Move-ADObject -TargetPath $targetOU -ErrorAction Stop
            $msg = "$ObjectType '$sam' moved to OU '$targetOU' at domain '$domainServer'"
            Write-Host $msg -ForegroundColor Cyan
            Add-Content -LiteralPath $LogPath -Value "$(Get-Date -Format 's') [OK] $msg" -Encoding UTF8
        }
    }
    catch {
        $errMsg = "Failed to move $ObjectType '$sam' to '$targetOU': $($_.Exception.Message)"
        Write-Error $errMsg
        Add-Content -LiteralPath $LogPath -Value "$(Get-Date -Format 's') [ERROR] $errMsg" -Encoding UTF8
    }
}
