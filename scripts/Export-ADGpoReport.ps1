<#
.SYNOPSIS
    Export Active Directory Group Policy Object (GPO) links or settings reports.

.DESCRIPTION
    Supports two modes:
    - GpoLinks: Exports OU GPO link inheritance across one or more domains to CSV.
    - SingleGpoHtml: Exports a detailed HTML settings report for a specific GPO.

.PARAMETER Domains
    Array of AD domain FQDNs (GpoLinks mode).

.PARAMETER Domain
    Target AD domain FQDN (SingleGpoHtml mode).

.PARAMETER GpoName
    Exact display name of the GPO (SingleGpoHtml mode).

.PARAMETER OutputPath
    Output file path (CSV for GpoLinks, HTML for SingleGpoHtml).

.PARAMETER Delimiter
    CSV delimiter character for GpoLinks mode. Defaults to ';'.

.EXAMPLE
    .\Export-ADGpoReport.ps1 -Domains corp.example.com,sub.corp.example.com

.EXAMPLE
    .\Export-ADGpoReport.ps1 -Domain corp.example.com -GpoName "Default Domain Policy"
#>
[CmdletBinding(DefaultParameterSetName = 'GpoLinks')]
param(
    [Parameter(ParameterSetName = 'GpoLinks', Mandatory)]
    [string[]]$Domains,

    [Parameter(ParameterSetName = 'SingleGpoHtml', Mandatory)]
    [string]$Domain,

    [Parameter(ParameterSetName = 'SingleGpoHtml', Mandatory)]
    [string]$GpoName,

    [string]$OutputPath,

    [string]$Delimiter = ';'
)

Import-Module ActiveDirectory -ErrorAction Stop
Import-Module GroupPolicy -ErrorAction Stop

if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $stamp = Get-Date -Format 'yyyyMMdd_HHmm'
    $fileName = if ($PSCmdlet.ParameterSetName -eq 'GpoLinks') { "GpoLinks_$stamp.csv" } else { "GpoReport_$stamp.html" }
    $OutputPath = Join-Path -Path $PSScriptRoot -ChildPath "..\output\$fileName"
}

$outDir = Split-Path -Path $OutputPath -Parent
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

if ($PSCmdlet.ParameterSetName -eq 'GpoLinks') {
    $links = foreach ($dom in $Domains) {
        try {
            (Get-ADOrganizationalUnit -Server $dom -Filter * -ErrorAction Stop | Get-GPInheritance -ErrorAction Stop).GpoLinks |
                Select-Object DisplayName, GpoId, GpoDomainName, Enabled, Enforced, Order, Target
        }
        catch {
            Write-Warning "Failed to query GPO links on '$dom': $($_.Exception.Message)"
        }
    }
    $links | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Delimiter $Delimiter -Encoding UTF8
    Write-Host "Exported GPO links report to '$OutputPath'." -ForegroundColor Green
}
else {
    Get-GPOReport -Domain $Domain -Name $GpoName -ReportType HTML -Path $OutputPath -ErrorAction Stop
    Write-Host "Exported HTML GPO report for '$GpoName' to '$OutputPath'." -ForegroundColor Green
}
