<#
.SYNOPSIS
    Bulk retrieve BitLocker recovery keys for computers across multiple AD domains.

.DESCRIPTION
    Searches each specified Active Directory domain for computer names listed in a
    CSV file and exports their msFVE-RecoveryPassword entries to CSV.

.PARAMETER CsvPath
    Path to the CSV file containing a 'computername' column.

.PARAMETER Domains
    Array of Active Directory domain FQDNs to search.

.PARAMETER OutputPath
    Path to the exported CSV report.

.PARAMETER Delimiter
    CSV delimiter character. Defaults to ';'.

.EXAMPLE
    .\Get-ADBitlockerKeyBulk.ps1 -CsvPath ..\templates\computers.csv -Domains corp.example.com,sub.corp.example.com
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$CsvPath,

    [Parameter(Mandatory)]
    [string[]]$Domains,

    [string]$OutputPath = (Join-Path -Path $PSScriptRoot -ChildPath "..\output\BitlockerKeys_$(Get-Date -Format 'yyyyMMdd_HHmm').csv"),

    [string]$Delimiter = ';'
)

Import-Module ActiveDirectory -ErrorAction Stop

$outDir = Split-Path -Path $OutputPath -Parent
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

$computers = Import-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -Encoding UTF8
$results = foreach ($row in $computers) {
    $computerName = $row.computername.Trim()
    if ([string]::IsNullOrWhiteSpace($computerName)) { continue }

    foreach ($domain in $Domains) {
        try {
            $adComp = Get-ADComputer -Server $domain -Filter "Name -like '$computerName'" -ErrorAction Stop
            if (-not $adComp) { continue }

            $keys = Get-ADObject -Server $domain -Filter 'objectClass -eq "msFVE-RecoveryInformation"' `
                -SearchBase $adComp.DistinguishedName -Properties whenCreated, 'msFVE-RecoveryPassword' -ErrorAction Stop

            foreach ($key in $keys) {
                [pscustomobject]@{
                    Hostname     = $adComp.Name
                    DomainServer = $domain
                    WhenCreated  = $key.whenCreated
                    RecoveryKey  = $key.'msFVE-RecoveryPassword'
                }
            }
        }
        catch {
            Write-Warning "Error querying '$computerName' on '$domain': $($_.Exception.Message)"
        }
    }
}

$results | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Delimiter $Delimiter -Encoding UTF8
Write-Host "Exported BitLocker recovery keys to '$OutputPath'." -ForegroundColor Green
