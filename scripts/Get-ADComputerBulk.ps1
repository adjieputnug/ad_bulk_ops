<#
.SYNOPSIS
    Query Active Directory computer details from a CSV list or across entire domains.

.DESCRIPTION
    Supports two modes:
    - ByCsv: Looks up computers from a CSV file against a Global Catalog server.
    - AllFromDomains: Exports all computer objects from one or more AD domains.

.PARAMETER CsvPath
    Path to the CSV file containing a 'computername' column (ByCsv mode).

.PARAMETER GlobalCatalog
    Global Catalog server and port, e.g. 'corp.example.com:3268' (ByCsv mode).

.PARAMETER MatchBy
    Attribute to match against: 'Name' or 'SamAccountName'. Defaults to 'Name'.

.PARAMETER Domains
    List of AD domain FQDNs to export all computers from (AllFromDomains mode).

.PARAMETER OutputPath
    Path to the exported CSV file.

.PARAMETER Delimiter
    CSV delimiter character. Defaults to ';'.

.EXAMPLE
    .\Get-ADComputerBulk.ps1 -CsvPath ..\templates\computers.csv -GlobalCatalog corp.example.com:3268

.EXAMPLE
    .\Get-ADComputerBulk.ps1 -Domains corp.example.com,sub.corp.example.com
#>
[CmdletBinding(DefaultParameterSetName = 'ByCsv')]
param(
    [Parameter(ParameterSetName = 'ByCsv', Mandatory)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$CsvPath,

    [Parameter(ParameterSetName = 'ByCsv', Mandatory)]
    [string]$GlobalCatalog,

    [Parameter(ParameterSetName = 'ByCsv')]
    [ValidateSet('Name', 'SamAccountName')]
    [string]$MatchBy = 'Name',

    [Parameter(ParameterSetName = 'AllFromDomains', Mandatory)]
    [string[]]$Domains,

    [string]$OutputPath = (Join-Path -Path $PSScriptRoot -ChildPath "..\output\ADComputers_$(Get-Date -Format 'yyyyMMdd_HHmm').csv"),

    [string]$Delimiter = ';'
)

Import-Module ActiveDirectory -ErrorAction Stop

$outDir = Split-Path -Path $OutputPath -Parent
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

$props = @('DNSHostName', 'IPv4Address', 'OperatingSystem', 'Enabled', 'LastLogonDate', 'whenCreated', 'CanonicalName')

$results = if ($PSCmdlet.ParameterSetName -eq 'ByCsv') {
    $rows = Import-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -Encoding UTF8
    foreach ($row in $rows) {
        $comp = $row.computername.Trim()
        if ([string]::IsNullOrWhiteSpace($comp)) { continue }
        try {
            Get-ADComputer -Server $GlobalCatalog -Filter "$MatchBy -like '$comp'" -Properties $props -ErrorAction Stop |
                Select-Object $props
        }
        catch {
            Write-Warning "Failed to query computer '$comp': $($_.Exception.Message)"
        }
    }
}
else {
    foreach ($domain in $Domains) {
        try {
            Get-ADComputer -Server $domain -Filter * -Properties $props -ErrorAction Stop |
                Select-Object @{ Name = 'Domain'; Expression = { $domain } }, DNSHostName, IPv4Address, OperatingSystem, Enabled, LastLogonDate, whenCreated, CanonicalName
        }
        catch {
            Write-Warning "Failed to query domain '$domain': $($_.Exception.Message)"
        }
    }
}

$results | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Delimiter $Delimiter -Encoding UTF8
Write-Host "Exported computer report to '$OutputPath'." -ForegroundColor Green
