<#
.SYNOPSIS
    Query Active Directory user CanonicalName and DistinguishedName in bulk.

.DESCRIPTION
    Reads a list of usernames or email addresses from a CSV file and queries a
    Global Catalog server for DisplayName, SamAccountName, UserPrincipalName,
    EmailAddress, CanonicalName, and DistinguishedName.

.PARAMETER CsvPath
    Path to the CSV file containing a 'username' column.

.PARAMETER GlobalCatalog
    Global Catalog server and port, e.g. 'corp.example.com:3268'.

.PARAMETER MatchBy
    Attribute to match against: 'EmailAddress', 'SamAccountName', or 'UserPrincipalName'.

.PARAMETER OutputPath
    Path to the exported CSV report.

.PARAMETER Delimiter
    CSV delimiter character. Defaults to ';'.

.EXAMPLE
    .\Get-ADUserInfoBulk.ps1 -CsvPath ..\templates\employees.csv -GlobalCatalog corp.example.com:3268 -MatchBy SamAccountName
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$CsvPath,

    [Parameter(Mandatory)]
    [string]$GlobalCatalog,

    [ValidateSet('EmailAddress', 'SamAccountName', 'UserPrincipalName')]
    [string]$MatchBy = 'SamAccountName',

    [string]$OutputPath = (Join-Path -Path $PSScriptRoot -ChildPath "..\output\ADUsersInfo_$(Get-Date -Format 'yyyyMMdd_HHmm').csv"),

    [string]$Delimiter = ';'
)

Import-Module ActiveDirectory -ErrorAction Stop

$outDir = Split-Path -Path $OutputPath -Parent
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

$props = @('DisplayName', 'SamAccountName', 'UserPrincipalName', 'EmailAddress', 'CanonicalName', 'DistinguishedName')
$users = Import-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -Encoding UTF8

$results = foreach ($user in $users) {
    $identity = $user.username.Trim()
    if ([string]::IsNullOrWhiteSpace($identity)) { continue }

    try {
        Get-ADUser -Server $GlobalCatalog -Filter "$MatchBy -like '$identity'" -Properties $props -ErrorAction Stop |
            Select-Object $props
    }
    catch {
        Write-Warning "Failed to query '$identity': $($_.Exception.Message)"
    }
}

$results | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Delimiter $Delimiter -Encoding UTF8
Write-Host "Exported user info report to '$OutputPath'." -ForegroundColor Green
