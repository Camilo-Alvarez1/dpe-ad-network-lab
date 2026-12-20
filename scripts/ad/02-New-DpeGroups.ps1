<#
.SYNOPSIS
    Creates the Desert Peak Engineering security groups and nests them (AGDLP).

.DESCRIPTION
    AGDLP: user Accounts go into Global role groups (GG-), which are nested into
    Domain Local resource groups (DL-), which are the only groups ever granted
    Permissions (NTFS in W1, AD delegation in 04-Set-DpeHelpDeskDelegation.ps1).

    Reads ..\data\dpe-groups.csv. Pass 1 creates missing groups; pass 2 adds each
    GG- group to the DL- groups listed in its MemberOf column. Safe to run more than
    once. Run 01-New-DpeOUs.ps1 first.

.PARAMETER CsvPath
    Group list. Columns: Name, Scope (Global|DomainLocal), OU (Role|Resource), Description, MemberOf (; separated).

.EXAMPLE
    .\02-New-DpeGroups.ps1 -WhatIf
    .\02-New-DpeGroups.ps1
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$CsvPath = (Join-Path $PSScriptRoot '..\data\dpe-groups.csv')
)

$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

$domainDN = (Get-ADDomain).DistinguishedName
$groups   = Import-Csv -Path $CsvPath

# Pass 1: create groups
foreach ($g in $groups) {
    $path = "OU=$($g.OU),OU=Groups,OU=DPE,$domainDN"

    if (Get-ADGroup -Filter "Name -eq '$($g.Name)'" -ErrorAction SilentlyContinue) {
        Write-Host "SKIP    $($g.Name) (already exists)" -ForegroundColor DarkGray
        continue
    }

    if ($PSCmdlet.ShouldProcess($g.Name, "Create $($g.Scope) security group in $path")) {
        New-ADGroup -Name $g.Name -SamAccountName $g.Name -GroupScope $g.Scope `
            -GroupCategory Security -Path $path -Description $g.Description
        Write-Host "CREATE  $($g.Name) ($($g.Scope))" -ForegroundColor Green
    }
}

# Pass 2: nest role groups into resource groups
foreach ($g in $groups | Where-Object { $_.MemberOf }) {
    foreach ($parent in $g.MemberOf.Split(';').Trim() | Where-Object { $_ }) {

        $parentGroup = Get-ADGroup -Filter "Name -eq '$parent'" -ErrorAction SilentlyContinue
        if (-not $parentGroup) {
            # Normal during -WhatIf (pass 1 created nothing); an error in a real run.
            if ($WhatIfPreference) { Write-Host "What if: Add $($g.Name) to $parent" ; continue }
            throw "Group $parent is listed in MemberOf for $($g.Name) but does not exist. Add it to the CSV."
        }

        $isMember = Get-ADGroupMember -Identity $parentGroup |
            Where-Object { $_.SamAccountName -eq $g.Name }
        if ($isMember) {
            Write-Host "SKIP    $($g.Name) -> $parent (already nested)" -ForegroundColor DarkGray
            continue
        }

        if ($PSCmdlet.ShouldProcess($parent, "Add member $($g.Name)")) {
            Add-ADGroupMember -Identity $parentGroup -Members $g.Name
            Write-Host "NEST    $($g.Name) -> $parent" -ForegroundColor Green
        }
    }
}
