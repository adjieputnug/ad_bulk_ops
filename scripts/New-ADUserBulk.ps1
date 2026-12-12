<#
.SYNOPSIS
    Bulk create Active Directory user accounts from a CSV file.

.DESCRIPTION
    Creates new Active Directory users using attributes defined in a CSV file.
    Skips users that already exist and omits empty optional attributes.

.PARAMETER CsvPath
    Path to the CSV file with user creation fields.

.PARAMETER Delimiter
    CSV delimiter character. Defaults to ';'.

.PARAMETER NoChangePasswordAtLogon
    If specified, disables the requirement to change password at next logon.

.EXAMPLE
    .\New-ADUserBulk.ps1 -CsvPath ..\templates\new-users.csv -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$CsvPath,

    [string]$Delimiter = ';',

    [switch]$NoChangePasswordAtLogon
)

Import-Module ActiveDirectory -ErrorAction Stop

$adUsers = Import-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -Encoding UTF8

foreach ($user in $adUsers) {
    $username = $user.Username.Trim()
    $server = $user.Server.Trim()

    if ([string]::IsNullOrWhiteSpace($username) -or [string]::IsNullOrWhiteSpace($server)) {
        Write-Warning "Skipping row with empty Username or Server."
        continue
    }

    try {
        if (Get-ADUser -Server $server -Filter "SamAccountName -eq '$username'" -ErrorAction Stop) {
            Write-Warning "User '$username' already exists in Active Directory ($server)."
            continue
        }

        $fullName = ("$($user.FirstName) $($user.LastName)").Trim()
        $userParams = @{
            Server                = $server
            Name                  = $fullName
            DisplayName           = $fullName
            SamAccountName        = $username
            UserPrincipalName     = "$username@$($user.LogonDomain.Trim())"
            Path                  = $user.OU.Trim()
            Enabled               = $true
            AccountPassword       = (ConvertTo-SecureString -String $user.Password -AsPlainText -Force)
            ChangePasswordAtLogon = (-not $NoChangePasswordAtLogon.IsPresent)
        }

        $optionalMap = @{
            GivenName    = $user.FirstName
            Surname      = $user.LastName
            Initials     = $user.Initials
            EmployeeID   = $user.sn
            EmailAddress = $user.Email
            OfficePhone  = $user.Telephone
            HomePhone    = $user.Telephone
            MobilePhone  = $user.Telephone
            Office       = $user.Office
            Title        = $user.JobTitle
            Department   = $user.Department
            Company      = $user.Company
            Description  = $user.Description
        }

        foreach ($key in $optionalMap.Keys) {
            if (-not [string]::IsNullOrWhiteSpace($optionalMap[$key])) {
                $userParams[$key] = $optionalMap[$key].Trim()
            }
        }

        if ($PSCmdlet.ShouldProcess("$username ($server)", 'Create AD User')) {
            New-ADUser @userParams -ErrorAction Stop
            Write-Host "User '$username' created successfully." -ForegroundColor Cyan
        }
    }
    catch {
        Write-Error "Failed to create user '$username': $($_.Exception.Message)"
    }
}
