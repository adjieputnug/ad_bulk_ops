<#
.SYNOPSIS
    Bulk add or remove Active Directory users from groups using a CSV file.

.DESCRIPTION
    Reads user-to-group mappings from a CSV file and adds or removes each user
    from the target AD group across potentially different domains.

.PARAMETER Action
    Specify 'Add' to add users to groups or 'Remove' to remove them.

.PARAMETER CsvPath
    Path to the CSV file containing Username, DomainUser, Group, and DomainGroup columns.

.PARAMETER Delimiter
    CSV delimiter character. Defaults to ';'.

.PARAMETER LogPath
    Optional path to append operation log entries. Defaults to .\output\group-member-ops.log.

.EXAMPLE
    .\Set-ADGroupMemberBulk.ps1 -Action Add -CsvPath ..\templates\group-members.csv

.EXAMPLE
    .\Set-ADGroupMemberBulk.ps1 -Action Remove -CsvPath ..\templates\group-members.csv -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [ValidateSet('Add', 'Remove')]
    [string]$Action,

    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$CsvPath,

    [string]$Delimiter = ';',

    [string]$LogPath = (Join-Path -Path $PSScriptRoot -ChildPath '..\output\group-member-ops.log')
)

Import-Module ActiveDirectory -ErrorAction Stop

$logDir = Split-Path -Path $LogPath -Parent
if ($logDir -and -not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
}

$rows = Import-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -Encoding UTF8

foreach ($row in $rows) {
    $username = $row.Username.Trim()
    $group = $row.Group.Trim()
    $domainUser = $row.DomainUser.Trim()
    $domainGroup = $row.DomainGroup.Trim()

    if ([string]::IsNullOrWhiteSpace($username) -or [string]::IsNullOrWhiteSpace($group)) {
        Write-Warning "Skipping row with empty Username or Group."
        continue
    }

    try {
        $adUser = Get-ADUser -Server $domainUser -Filter "SamAccountName -eq '$username'" -ErrorAction Stop
        if (-not $adUser) {
            $msg = "User '$username' not found in domain '$domainUser'."
            Write-Warning $msg
            Add-Content -LiteralPath $LogPath -Value "$(Get-Date -Format 's') [WARN] $msg" -Encoding UTF8
            continue
        }

        $targetDesc = "$username -> $group ($domainGroup)"
        if ($PSCmdlet.ShouldProcess($targetDesc, "$Action AD Group Member")) {
            if ($Action -eq 'Add') {
                Add-ADGroupMember -Server $domainGroup -Identity $group -Members $adUser -ErrorAction Stop
                $msg = "$username added to group $group at domain $domainGroup"
                Write-Host $msg -ForegroundColor Cyan
            }
            else {
                Remove-ADGroupMember -Server $domainGroup -Identity $group -Members $adUser -Confirm:$false -ErrorAction Stop
                $msg = "$username removed from group $group at domain $domainGroup"
                Write-Host $msg -ForegroundColor Yellow
            }
            Add-Content -LiteralPath $LogPath -Value "$(Get-Date -Format 's') [OK] $msg" -Encoding UTF8
        }
    }
    catch {
        $errMsg = "Failed to $Action '$username' in group '$group' ($domainGroup): $($_.Exception.Message)"
        Write-Error $errMsg
        Add-Content -LiteralPath $LogPath -Value "$(Get-Date -Format 's') [ERROR] $errMsg" -Encoding UTF8
    }
}
