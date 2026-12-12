<#
.SYNOPSIS
    Bulk update Active Directory user attributes from a CSV file.

.DESCRIPTION
    Reads user records from a CSV file and updates only the non-empty attributes
    on each matching Active Directory user account.

.PARAMETER CsvPath
    Path to the CSV file containing username, Server, and attribute columns.

.PARAMETER Delimiter
    CSV delimiter character. Defaults to ';'.

.EXAMPLE
    .\Update-ADUserBulk.ps1 -CsvPath ..\templates\modify-users.csv -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$CsvPath,

    [string]$Delimiter = ';'
)

Import-Module ActiveDirectory -ErrorAction Stop

$users = Import-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -Encoding UTF8

foreach ($user in $users) {
    $username = $user.username.Trim()
    $server = $user.Server.Trim()

    if ([string]::IsNullOrWhiteSpace($username) -or [string]::IsNullOrWhiteSpace($server)) {
        Write-Warning "Skipping row with empty username or Server."
        continue
    }

    try {
        $adUser = Get-ADUser -Server $server -Filter "SamAccountName -eq '$username'" -ErrorAction Stop
        if (-not $adUser) {
            Write-Warning "User '$username' not found on '$server'."
            continue
        }

        $attributeMap = @{
            EmployeeID  = $user.sn
            Office      = $user.Office
            Title       = $user.JobTitle
            Department  = $user.Department
            Company     = $user.Company
            OfficePhone = $user.Telephone
            HomePhone   = $user.Telephone
            MobilePhone = $user.Telephone
            GivenName   = $user.firstname
            Surname     = $user.lastname
            Description = $user.Description
        }

        $setParams = @{}
        foreach ($attr in $attributeMap.Keys) {
            if (-not [string]::IsNullOrWhiteSpace($attributeMap[$attr])) {
                $setParams[$attr] = $attributeMap[$attr].Trim()
            }
        }

        if ($setParams.Count -eq 0) {
            Write-Warning "No attributes to update for '$username'."
            continue
        }

        if ($PSCmdlet.ShouldProcess("$username ($server)", "Update AD User ($($setParams.Keys -join ', '))")) {
            $adUser | Set-ADUser @setParams -ErrorAction Stop
            Write-Host "Updated attributes for '$username'." -ForegroundColor Cyan
        }
    }
    catch {
        Write-Error "Failed to update '$username': $($_.Exception.Message)"
    }
}
