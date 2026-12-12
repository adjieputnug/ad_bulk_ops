<#
.SYNOPSIS
    Export members of an Active Directory group to a CSV file.

.DESCRIPTION
    Retrieves direct (or recursive) members of a specified AD group and exports
    their Name, SamAccountName, and ObjectClass to CSV.

.PARAMETER GroupName
    Name or DistinguishedName of the Active Directory group.

.PARAMETER Server
    Optional AD domain or domain controller to query.

.PARAMETER OutputPath
    Path to the exported CSV file.

.PARAMETER Recursive
    Include nested group members recursively.

.PARAMETER Delimiter
    CSV delimiter character. Defaults to ';'.

.EXAMPLE
    .\Export-ADGroupMembers.ps1 -GroupName "VPN-Users" -Server corp.example.com
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$GroupName,

    [string]$Server,

    [string]$OutputPath = (Join-Path -Path $PSScriptRoot -ChildPath "..\output\GroupMembers_$(Get-Date -Format 'yyyyMMdd_HHmm').csv"),

    [switch]$Recursive,

    [string]$Delimiter = ';'
)

Import-Module ActiveDirectory -ErrorAction Stop

$outDir = Split-Path -Path $OutputPath -Parent
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

$queryParams = @{
    Identity    = $GroupName
    Recursive   = $Recursive.IsPresent
    ErrorAction = 'Stop'
}
if (-not [string]::IsNullOrWhiteSpace($Server)) {
    $queryParams['Server'] = $Server
}

$members = Get-ADGroupMember @queryParams | Select-Object Name, SamAccountName, objectClass
$members | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Delimiter $Delimiter -Encoding UTF8
Write-Host "Exported $($members.Count) members of '$GroupName' to '$OutputPath'." -ForegroundColor Green
