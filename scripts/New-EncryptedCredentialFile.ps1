<#
.SYNOPSIS
    Prompt for a password and save it as a DPAPI-encrypted string file.

.DESCRIPTION
    Prompts interactively using Read-Host -AsSecureString and writes the encrypted
    string using ConvertFrom-SecureString. Note: Windows DPAPI binds the encrypted
    output to the current Windows user and machine.

.PARAMETER OutputPath
    Destination file path. Defaults to .\cred.txt.

.EXAMPLE
    .\New-EncryptedCredentialFile.ps1 -OutputPath .\cred.txt
#>
[CmdletBinding()]
param(
    [string]$OutputPath = '.\cred.txt'
)

$outDir = Split-Path -Path $OutputPath -Parent
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

$securePassword = Read-Host -Prompt 'Enter password to encrypt' -AsSecureString
$securePassword | ConvertFrom-SecureString | Out-File -LiteralPath $OutputPath -Encoding UTF8
Write-Host "Encrypted credential saved to '$OutputPath' (bound to current user/machine)." -ForegroundColor Green
