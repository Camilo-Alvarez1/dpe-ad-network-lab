<#
.SYNOPSIS
    Creates the Desert Peak Engineering staff accounts from a CSV file.

.DESCRIPTION
    Reads ..\data\dpe-users.csv (fictional staff) and, for each row:
      - builds the username as first.last if the Username column is empty
        (lowercase, letters/digits/dots/hyphens only, max 20 characters),
      - creates the account in OU=<Department>,OU=Users,OU=DPE,
      - sets UPN and email to <username>@desertpeakeng.com,
      - adds it to GG-<Department> plus any ExtraGroups,
    then sets each user's Manager in a second pass (managers must exist first).

    The initial password is typed at a prompt (from the Bitwarden Lab folder) and is
    never stored in this script or the repo. Users must change it at first sign-in.
    Safe to run more than once: existing accounts are skipped, missing groups are added.
    Run 01-New-DpeOUs.ps1 and 02-New-DpeGroups.ps1 first.

.PARAMETER CsvPath
    Columns: EmployeeID, FirstName, LastName, Username, Department, Title, Manager, ExtraGroups (; separated).

.PARAMETER UpnSuffix
    Sign-in and email domain. Added to the forest by 01-New-DpeOUs.ps1.

.EXAMPLE
    .\03-New-DpeUsers.ps1 -WhatIf
    .\03-New-DpeUsers.ps1
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$CsvPath   = (Join-Path $PSScriptRoot '..\data\dpe-users.csv'),
    [string]$UpnSuffix = 'desertpeakeng.com'
)

$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

$domainDN = (Get-ADDomain).DistinguishedName
$rows     = Import-Csv -Path $CsvPath

function Get-DpeUsername {
    param([string]$First, [string]$Last)
    # "Liam O'Connor" -> "liam.oconnor"; trims to the 20-character sAMAccountName limit
    $name = ("$First.$Last").ToLower() -replace "[^a-z0-9.\-]", ''
    if ($name.Length -gt 20) { $name = $name.Substring(0, 20).TrimEnd('.', '-') }
    return $name
}

# Fill in and check usernames before touching AD
foreach ($r in $rows) {
    if (-not $r.Username) { $r.Username = Get-DpeUsername -First $r.FirstName -Last $r.LastName }
    if ($r.Username.Length -gt 20) { throw "Username $($r.Username) is longer than 20 characters." }
}
$dupes = $rows | Group-Object Username | Where-Object Count -gt 1
if ($dupes) { throw "Duplicate usernames in CSV: $($dupes.Name -join ', '). Edit the Username column." }

$pw = $null
if (-not $WhatIfPreference) {
    $pw = Read-Host -AsSecureString 'Initial password for new users (Bitwarden: DPE Lab - AD initial user password)'
}

$results = foreach ($r in $rows) {
    $sam  = $r.Username
    $path = "OU=$($r.Department),OU=Users,OU=DPE,$domainDN"
    $upn  = "$sam@$UpnSuffix"
    $status = 'Skipped (exists)'

    if (-not (Get-ADUser -Filter "SamAccountName -eq '$sam'" -ErrorAction SilentlyContinue)) {
        if ($PSCmdlet.ShouldProcess($sam, "Create user in $path")) {
            $params = @{
                Name                  = "$($r.FirstName) $($r.LastName)"
                GivenName             = $r.FirstName
                Surname               = $r.LastName
                DisplayName           = "$($r.FirstName) $($r.LastName)"
                SamAccountName        = $sam
                UserPrincipalName     = $upn
                EmailAddress          = $upn
                EmployeeID            = $r.EmployeeID
                Department            = $r.Department
                Title                 = $r.Title
                Description           = $r.Title
                Company               = 'Desert Peak Engineering'
                Office                = 'Henderson, NV'
                Path                  = $path
                AccountPassword       = $pw
                ChangePasswordAtLogon = $true
                Enabled               = $true
            }
            New-ADUser @params
            $status = 'Created'
        }
        else { $status = 'WhatIf' }
    }

    # Group membership: department role group plus extras
    $wanted = @("GG-$($r.Department)") + ($r.ExtraGroups -split ';' | ForEach-Object Trim | Where-Object { $_ })
    foreach ($grp in $wanted) {
        if ($status -eq 'WhatIf') { Write-Host "What if: Add $sam to $grp"; continue }
        $inGroup = Get-ADGroupMember -Identity $grp | Where-Object { $_.SamAccountName -eq $sam }
        if (-not $inGroup -and $PSCmdlet.ShouldProcess($grp, "Add member $sam")) {
            Add-ADGroupMember -Identity $grp -Members $sam
        }
    }

    [pscustomobject]@{ Username = $sam; Department = $r.Department; Title = $r.Title; Groups = $wanted -join ', '; Status = $status }
}

# Pass 2: managers (every manager is created in pass 1)
foreach ($r in $rows | Where-Object { $_.Manager }) {
    if ($WhatIfPreference) { Write-Host "What if: Set manager of $($r.Username) to $($r.Manager)"; continue }
    $user = Get-ADUser -Identity $r.Username -Properties Manager
    $mgr  = Get-ADUser -Identity $r.Manager
    if ($user.Manager -ne $mgr.DistinguishedName -and $PSCmdlet.ShouldProcess($r.Username, "Set manager $($r.Manager)")) {
        Set-ADUser -Identity $user -Manager $mgr
    }
}

$results | Format-Table -AutoSize
Write-Host ("{0} rows: {1} created, {2} skipped" -f $results.Count,
    ($results | Where-Object Status -eq 'Created').Count,
    ($results | Where-Object Status -like 'Skipped*').Count)
