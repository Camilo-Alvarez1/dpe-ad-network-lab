<#
.SYNOPSIS
    Creates the Desert Peak Engineering OU tree and adds the desertpeakeng.com UPN suffix.

.DESCRIPTION
    Builds every OU under one root OU named DPE, parents before children, so Group Policy
    and Help Desk delegation can be linked in one place (the default Users and Computers
    containers cannot take GPOs). Safe to run more than once: OUs that already exist are
    skipped. Every OU is protected from accidental deletion.

    Run on DPE-DC01 or on DPE-ADM01 with RSAT, as a member of Domain Admins.
    Design: docs/03-identity/ad-design.md. Domain name: ADR-003.

.PARAMETER UpnSuffix
    Extra UPN suffix so users sign in as first.last@desertpeakeng.com (same as their email).

.EXAMPLE
    .\01-New-DpeOUs.ps1 -WhatIf     # show what would be created, change nothing
    .\01-New-DpeOUs.ps1             # create the OUs and the UPN suffix
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$UpnSuffix = 'desertpeakeng.com'
)

$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

$domainDN = (Get-ADDomain).DistinguishedName

# Each OU: Name, Path relative to the domain root ('' = domain root), Description.
# Order matters: a parent must come before its children.
$ous = @(
    @{ Name = 'DPE';                 Path = '';                          Description = 'Desert Peak Engineering: every managed object lives under this OU' }
    @{ Name = 'Users';               Path = 'OU=DPE';                    Description = 'Staff user accounts, one sub-OU per department' }
    @{ Name = 'Engineering';         Path = 'OU=Users,OU=DPE';           Description = 'Engineering staff (15)' }
    @{ Name = 'Admin';               Path = 'OU=Users,OU=DPE';           Description = 'Admin staff (6), including the Managing Partner and Office Manager' }
    @{ Name = 'Accounting';          Path = 'OU=Users,OU=DPE';           Description = 'Accounting staff (4)' }
    @{ Name = 'Computers';           Path = 'OU=DPE';                    Description = 'Domain-joined workstations' }
    @{ Name = 'Workstations';        Path = 'OU=Computers,OU=DPE';       Description = 'Staff PCs on VLAN 30 (DPE-WS01, DPE-WS02)' }
    @{ Name = 'Admin Workstations';  Path = 'OU=Computers,OU=DPE';       Description = 'Admin-only PCs on VLAN 10 (DPE-ADM01); the only PCs allowed to RDP to servers' }
    @{ Name = 'Servers';             Path = 'OU=DPE';                    Description = 'Member servers (DPE-FS01, DPE-BKP01). DCs stay in Domain Controllers' }
    @{ Name = 'Groups';              Path = 'OU=DPE';                    Description = 'Security groups (AGDLP)' }
    @{ Name = 'Role';                Path = 'OU=Groups,OU=DPE';          Description = 'Global role groups (GG-): who people are' }
    @{ Name = 'Resource';            Path = 'OU=Groups,OU=DPE';          Description = 'Domain local resource groups (DL-): what access is granted' }
    @{ Name = 'Admin Accounts';      Path = 'OU=DPE';                    Description = 'Separate admin accounts (adm-<username>); never used for email or browsing' }
    @{ Name = 'Service Accounts';    Path = 'OU=DPE';                    Description = 'Application service accounts (svc-<app>)' }
    @{ Name = 'Disabled';            Path = 'OU=DPE';                    Description = 'Disabled accounts of departed staff, kept for 30 days before deletion' }
)

foreach ($ou in $ous) {
    $parentDN = if ($ou.Path) { "$($ou.Path),$domainDN" } else { $domainDN }
    $ouDN     = "OU=$($ou.Name),$parentDN"

    $existing = Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$ouDN'" -ErrorAction SilentlyContinue
    if ($existing) {
        Write-Host "SKIP    $ouDN (already exists)" -ForegroundColor DarkGray
        continue
    }

    if ($PSCmdlet.ShouldProcess($ouDN, 'Create OU')) {
        New-ADOrganizationalUnit -Name $ou.Name -Path $parentDN -Description $ou.Description `
            -ProtectedFromAccidentalDeletion $true
        Write-Host "CREATE  $ouDN" -ForegroundColor Green
    }
}

# UPN suffix: lets users sign in as first.last@desertpeakeng.com instead of @ad.desertpeakeng.com
$forest = Get-ADForest
if ($forest.UPNSuffixes -contains $UpnSuffix) {
    Write-Host "SKIP    UPN suffix $UpnSuffix (already added)" -ForegroundColor DarkGray
}
elseif ($PSCmdlet.ShouldProcess($forest.Name, "Add UPN suffix $UpnSuffix")) {
    Set-ADForest -Identity $forest -UPNSuffixes @{ Add = $UpnSuffix }
    Write-Host "CREATE  UPN suffix $UpnSuffix" -ForegroundColor Green
}
