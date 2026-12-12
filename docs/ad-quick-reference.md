# Active Directory Quick Reference

Sanitized ad-hoc diagnostic one-liners for day-to-day Active Directory operations. Replace `corp.example.com` and `sub.corp.example.com` with your environment's domain FQDNs.

## 1. Check User Group Membership
```powershell
Get-ADPrincipalGroupMembership -Server corp.example.com -Identity "jdoe" |
    Select-Object Name, GroupCategory, GroupScope, DistinguishedName
```

## 2. Check User Lockout & Password Status
```powershell
Get-ADUser -Server corp.example.com:3268 -Filter { SamAccountName -like "jdoe" } `
    -Properties DisplayName, SamAccountName, PasswordExpired, BadLogonCount, LastBadPasswordAttempt, LockedOut, Enabled, whenCreated, AccountExpirationDate, CanonicalName |
    Format-Table DisplayName, SamAccountName, PasswordExpired, BadLogonCount, LastBadPasswordAttempt, LockedOut, Enabled, whenCreated, AccountExpirationDate, CanonicalName -AutoSize
```

## 3. Search User by Employee ID Across Domains
```powershell
@('corp.example.com', 'sub.corp.example.com') | ForEach-Object {
    Get-ADUser -Server $_ -Filter { EmployeeID -eq "10001" } -Properties DisplayName, SamAccountName, Enabled, CanonicalName
}
```

## 4. Check Computer CanonicalName & OS
```powershell
Get-ADComputer -Server corp.example.com:3268 -Identity "WKS-001" -Properties Name, OperatingSystem, CanonicalName |
    Select-Object Name, OperatingSystem, CanonicalName
```

## 5. Find AD Groups by Wildcard
```powershell
Get-ADGroup -Server corp.example.com:3268 -Filter { Name -like "VPN-*" } -Properties Name, CanonicalName |
    Sort-Object Name |
    Select-Object Name, CanonicalName
```

## 6. Export All Users from Multiple Domains
```powershell
@('corp.example.com', 'sub.corp.example.com') | ForEach-Object {
    $dom = $_
    Get-ADUser -Server $dom -Filter * -Properties DisplayName, SamAccountName, UserPrincipalName, EmailAddress, EmployeeID, MobilePhone, Description, Enabled, Office, CanonicalName |
        Select-Object DisplayName, SamAccountName, UserPrincipalName, EmailAddress, EmployeeID, MobilePhone, Description, Enabled, Office, CanonicalName |
        Export-Csv ".\output\Users_$dom.csv" -NoTypeInformation -Encoding UTF8 -Delimiter ';'
}
```
