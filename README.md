# AD Bulk Operations & Audit Toolkit (`ad_bulk_ops`)

A clean, parameterized PowerShell toolkit for Active Directory bulk administration, auditing, and reporting.

## Directory Structure
- `scripts/` — Refactored, parameterized PowerShell scripts with `[CmdletBinding()]`, `SupportsShouldProcess` (`-WhatIf` / `-Confirm`), and error handling.
- `templates/` — Clean CSV input templates with expected headers.
- `docs/` — Quick reference one-liners for ad-hoc AD troubleshooting.
- `third-party/` — Preserved third-party community/vendor tools with original attribution.

## Usage Examples

```powershell
# Preview adding users to AD groups
.\scripts\Set-ADGroupMemberBulk.ps1 -Action Add -CsvPath .\templates\group-members.csv -WhatIf

# Export BitLocker recovery keys across domains
.\scripts\Get-ADBitlockerKeyBulk.ps1 -CsvPath .\templates\computers.csv -Domains corp.example.com,sub.corp.example.com

# Export GPO inheritance links across domains
.\scripts\Export-ADGpoReport.ps1 -Domains corp.example.com,sub.corp.example.com
```

## Third-Party Attribution
- `third-party/New-KrbtgtKeys.ps1` — Written by **Jorge de Almeida Pinto** (MVP-EMS), based on initial script/thoughts by **Jared Poeppelman** (Microsoft).
  - Author Blog: https://jorgequestforknowledge.wordpress.com/
  - Microsoft Reference: https://cloudblogs.microsoft.com/microsoftsecure/2015/02/11/krbtgt-account-password-reset-scripts-now-available-for-customers/
  - Preserved verbatim (`v2.5, 2020-02-17`) with all original headers, notices, and terms intact.

## License
Custom scripts in `scripts/`, `templates/`, and `docs/` are released under the **MIT License**. Files under `third-party/` retain the original authors' terms and notices.
