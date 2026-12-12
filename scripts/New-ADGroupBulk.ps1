<#
.SYNOPSIS
    Bulk create Active Directory groups from a CSV file.

.DESCRIPTION
    Reads group definitions from a CSV file and creates any groups that do not
    already exist in the target domain/OU.

.PARAMETER CsvPath
    Path to the CSV file containing name, scope, category, path, and optional server columns.

.PARAMETER Server
    Default domain controller / domain name if not specified per row in CSV.

.PARAMETER Delimiter
    CSV delimiter character. Defaults to ';'.

.EXAMPLE
    .\New-ADGroupBulk.ps1 -CsvPath ..\templates\new-groups.csv -Server corp.example.com -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$CsvPath,

    [string]$Server,

    [string]$Delimiter = ';'
)

Import-Module ActiveDirectory -ErrorAction Stop

$groups = Import-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -Encoding UTF8

foreach ($group in $groups) {
    $groupName = $group.name.Trim()
    $targetServer = if (-not [string]::IsNullOrWhiteSpace($group.server)) { $group.server.Trim() } else { $Server }

    if ([string]::IsNullOrWhiteSpace($groupName)) {
        Write-Warning "Skipping row with empty group name."
        continue
    }

    try {
        $checkParams = @{ Filter = "Name -eq '$groupName'"; ErrorAction = 'Stop' }
        if (-not [string]::IsNullOrWhiteSpace($targetServer)) {
            $checkParams['Server'] = $targetServer
        }

        if (Get-ADGroup @checkParams) {
            Write-Warning "Group '$groupName' already exists."
            continue
        }

        $groupProps = @{
            Name          = $groupName
            Path          = $group.path.Trim()
            GroupScope    = $group.scope.Trim()
            GroupCategory = $group.category.Trim()
        }
        if (-not [string]::IsNullOrWhiteSpace($targetServer)) {
            $groupProps['Server'] = $targetServer
        }

        if ($PSCmdlet.ShouldProcess("$groupName ($($group.path))", 'Create AD Group')) {
            New-ADGroup @groupProps -ErrorAction Stop
            Write-Host "Group '$groupName' created successfully." -ForegroundColor Cyan
        }
    }
    catch {
        Write-Error "Failed to create group '$groupName': $($_.Exception.Message)"
    }
}
