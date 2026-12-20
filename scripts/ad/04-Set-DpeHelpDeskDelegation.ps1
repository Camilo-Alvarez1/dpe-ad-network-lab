<#
.SYNOPSIS
    Delegates password reset and account unlock on the DPE Users OU to DL-AD-UserPasswordReset.

.DESCRIPTION
    Requirement R-15: the Office Manager (member of GG-HelpDesk, nested into
    DL-AD-UserPasswordReset) can reset passwords and unlock staff accounts, nothing more.
    Grants on user objects below OU=Users,OU=DPE only:
      - Reset Password (extended right)
      - Read/write pwdLastSet  (so "must change password at next logon" can be set)
      - Read/write lockoutTime (unlock)
    Admin Accounts and Service Accounts are outside this OU, so the Help Desk cannot
    reset an admin's password. Uses dsacls, built into Windows Server.

.EXAMPLE
    .\04-Set-DpeHelpDeskDelegation.ps1 -WhatIf
    .\04-Set-DpeHelpDeskDelegation.ps1
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$GroupName = 'DL-AD-UserPasswordReset'
)

$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

$domain  = Get-ADDomain
$ouDN    = "OU=Users,OU=DPE,$($domain.DistinguishedName)"
$trustee = "$($domain.NetBIOSName)\$GroupName"

# /I:S = inherit to sub-objects only; the last field limits each right to user objects
$grants = @(
    "${trustee}:CA;Reset Password;user"
    "${trustee}:RPWP;pwdLastSet;user"
    "${trustee}:RPWP;lockoutTime;user"
)

if ($PSCmdlet.ShouldProcess($ouDN, "Grant password reset and unlock to $trustee")) {
    foreach ($g in $grants) {
        & dsacls.exe $ouDN /I:S /G $g | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "dsacls failed for: $g" }
        Write-Host "GRANT   $g" -ForegroundColor Green
    }
    # Show the result for the S8 evidence screenshot
    & dsacls.exe $ouDN | Select-String $GroupName
}
