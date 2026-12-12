<#
.SYNOPSIS
    Export Active Directory group memberships for a list of users across domains.

.DESCRIPTION
    Reads usernames from a CSV file, queries group memberships across each
    specified domain, and exports the consolidated results to CSV.

.PARAMETER CsvPath
    Path to the CSV file containing a 'username' column.

.PARAMETER Domains
    Array of AD domain FQDNs to check.

.PARAMETER OutputPath
    Path to the exported CSV report.

.PARAMETER Delimiter
    CSV delimiter character. Defaults to ';'.

.EXAMPLE
    .\Get-ADUserGroupMembershipBulk.ps1 -CsvPath ..\templates\employees.csv -Domains corp.example.com,sub.corp.example.com
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$CsvPath,

    [Parameter(Mandatory)]
    [string[]]$Domains,

    [string]$OutputPath = (Join-Path -Path $PSScriptRoot -ChildPath "..\output\UserGroupMembership_$(Get-Date -Format 'yyyyMMdd_HHmm').csv"),

    [string]$Delimiter = ';'
)

Import-Module ActiveDirectory -ErrorAction Stop

$outDir = Split-Path -Path $OutputPath -Parent
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

$users = Import-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -Encoding UTF8
$results = foreach ($user in $users) {
    $username = $user.username.Trim()
    if ([string]::IsNullOrWhiteSpace($username)) { continue }

    foreach ($domain in $Domains) {
        try {
            $membership = Get-ADPrincipalGroupMembership -Identity $username -Server $domain -ErrorAction Stop
            foreach ($group in $membership) {
                [pscustomobject]@{
                    User      = $username
                    Domain    = $domain
                    GroupName = $group.Name
                    GroupType = $group.GroupCategory
                }
            }
        }
        catch {
            Write-Verbose "User '$username' not found or failed on '$domain': $($_.Exception.Message)"
        }
    }
}

$results | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Delimiter $Delimiter -Encoding UTF8
Write-Host "Exported group memberships to '$OutputPath'." -ForegroundColor Green
