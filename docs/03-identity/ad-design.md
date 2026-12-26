# Active Directory Design

> **Session:** D3 · **Date:** Dec 19, 2026 (diagrams redrawn Dec 20; file share layout and admin account step updated Dec 24) · **Status:** Complete

## Summary

Desert Peak Engineering gets one Active Directory domain, `ad.desertpeakeng.com`, so every employee signs in with their own account and loses all access with one action when they leave (R-01, R-02). Every managed object lives under one `DPE` OU, file access is granted only through AGDLP groups, and the Office Manager can reset passwords and nothing more (R-15). The whole structure is built by four PowerShell scripts in the repo, written now and run in S8.

Related ADR: [ADR-003: Active Directory domain name](../01-design/adr/adr-003-ad-domain-name.md) · Requirements: [Company Brief](../01-design/company-brief.md)

## Design decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Domain name | `ad.desertpeakeng.com`, NetBIOS `DPE` | Subdomain of a domain the firm owns: unique, no split-brain DNS ([ADR-003](../01-design/adr/adr-003-ad-domain-name.md)) |
| Functional level | Windows Server 2025 (forest and domain) | Every DC runs Server 2025 |
| Sign-in name | UPN suffix `desertpeakeng.com`; users sign in as `first.last@desertpeakeng.com` | Same as their Microsoft 365 email |
| Username format | `first.last`, lowercase; letters, digits, dots and hyphens only; 20 characters max | Readable and matches email; `Liam O'Connor` becomes `liam.oconnor` |
| OU root | One `DPE` OU at the domain root | The default `Users` and `Computers` containers cannot take GPOs; one root keeps GPO links and delegation in one place |
| User OUs | One per department: Engineering, Admin, Accounting | OUs follow departments; access comes from groups |
| Leadership | Stays in its home department OU (Managing Partner in Admin, Principal Engineer in Engineering) | `GG-Leadership` groups them across departments without a fourth user OU. It has no permissions yet |
| Group model | AGDLP: Accounts → Global role groups (`GG-`) → Domain Local resource groups (`DL-`) → Permissions | Permissions are set once on `DL-` groups; staff changes only touch `GG-` membership |
| Managing Partner and Accounting | `GG-Partners` nested into `DL-FS-Accounting-RW` | Keeps AGDLP clean: no user is ever added directly to a `DL-` group |
| Admin accounts | Separate `adm-<username>` accounts in `DPE\Admin Accounts` | Daily accounts never hold admin rights (R-09) |
| Service accounts | `svc-<app>` in `DPE\Service Accounts` (for example `svc-veeam` in W2) | Easy to find and audit |
| Help Desk delegation | `DL-AD-UserPasswordReset` (holds `GG-HelpDesk`) gets Reset Password and unlock on `DPE\Users` only | R-15; cannot touch admin or service accounts |
| Departed staff | Disable and move to `DPE\Disabled`; delete after 30 days | One action removes access (R-02), with time to recover files |

## AD structure

### OU tree

<div class="dpe-legend-diagram" markdown>

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 320, "nodeSpacing": 18, "rankSpacing": 60}}}%%
flowchart LR
    D["ad.desertpeakeng.com<br/>NetBIOS: DPE"]
    D --> DC["Domain Controllers (default)<br/>DPE-DC01"]
    D --> DPE["OU: DPE"]
    DPE --> U["Users"]
    U --> UE["Engineering · 15"]
    U --> UA["Admin · 6"]
    U --> UC["Accounting · 4"]
    DPE --> C["Computers"]
    C --> CW["Workstations<br/>DPE-WS01, DPE-WS02"]
    C --> CA["Admin Workstations<br/>DPE-ADM01"]
    DPE --> S["Servers<br/>DPE-FS01, DPE-BKP01"]
    DPE --> G["Groups"]
    G --> GR["Role groups (GG-)"]
    G --> GS["Resource groups (DL-)"]
    DPE --> AA["Admin Accounts · adm-*"]
    DPE --> SA["Service Accounts · svc-*"]
    DPE --> X["Disabled"]
    classDef dom fill:#FFFFFF,stroke:#1E2B3C,stroke-width:3px,color:#1E2B3C
    classDef ou fill:#F7F3EE,stroke:#1E2B3C,stroke-width:2px,color:#1E2B3C
    classDef usr fill:#E3F2E4,stroke:#2E7D32,stroke-width:2px,color:#1E2B3C
    classDef mgmt fill:#EFE6F7,stroke:#6A3D9A,stroke-width:2px,color:#1E2B3C
    classDef srv fill:#E1ECF9,stroke:#1F5FA8,stroke-width:2px,color:#1E2B3C
    class D dom
    class DPE,U,C,G,GR,GS,X ou
    class UE,UA,UC,CW usr
    class CA,AA mgmt
    class DC,S,SA srv
```

</div>

The Office Manager's password-reset rights on the `Users` OU come through `DL-AD-UserPasswordReset` (diagram below).

### Groups and access (AGDLP)

Read left to right: accounts, the global role groups they belong to (`GG-`), the domain local groups those role groups are nested in (`DL-`), and the folder permission each domain local group holds. Users never get permissions directly.

<div class="dpe-legend-diagram" markdown>

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 320, "nodeSpacing": 14, "rankSpacing": 70}}}%%
flowchart LR
        EU["Engineering staff"]
        PE["Principal Engineer"]
        AU["Admin staff"]
        MP["Managing Partner"]
        CU["Accounting staff"]
        GE["GG-Engineering"]
        GA["GG-Admin"]
        GP["GG-Partners"]
        GC["GG-Accounting"]
        FE["DL-FS-Engineering-RW"]
        PRW["DL-FS-Projects-RW"]
        PRO["DL-FS-Projects-RO"]
        FA["DL-FS-Admin-RW"]
        FC["DL-FS-Accounting-RW"]
        SE["Engineering: Modify"]
        SP1["Projects: Modify"]
        SP2["Projects: Read"]
        SA["Admin: Modify"]
        SC["Accounting: Modify<br/>hidden from others by ABE"]
    EU --> GE
    PE --> GE
    GE --> FE
    GE --> PRW
    FE --> SE
    PRW --> SP1
    AU --> GA
    MP --> GA
    GA --> FA
    GA --> PRO
    FA --> SA
    PRO --> SP2
    MP --> GP
    GP --> FC
    CU --> GC
    GC --> PRO
    GC --> FC
    FC --> SC
    classDef acct fill:#E3F2E4,stroke:#2E7D32,stroke-width:2px,color:#1E2B3C
    classDef gg fill:#FFFFFF,stroke:#2E7D32,stroke-width:2px,color:#1E2B3C
    classDef dl fill:#FFFFFF,stroke:#1F5FA8,stroke-width:2px,color:#1E2B3C
    classDef perm fill:#E1ECF9,stroke:#1F5FA8,stroke-width:2px,color:#1E2B3C
    class EU,PE,AU,MP,CU acct
    class GE,GA,GP,GC gg
    class FE,PRW,PRO,FA,FC dl
    class SE,SP1,SP2,SA,SC perm
```

</div>

Help Desk delegation follows the same pattern:

<div class="dpe-legend-diagram" markdown>

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 320}}}%%
flowchart LR
    OM["Office Manager"] --> GH["GG-HelpDesk"] --> PW["DL-AD-UserPasswordReset"] --> RP["OU: DPE › Users<br/>reset password + unlock only"]
    classDef acct fill:#E3F2E4,stroke:#2E7D32,stroke-width:2px,color:#1E2B3C
    classDef gg fill:#FFFFFF,stroke:#2E7D32,stroke-width:2px,color:#1E2B3C
    classDef dl fill:#FFFFFF,stroke:#1F5FA8,stroke-width:2px,color:#1E2B3C
    classDef perm fill:#E1ECF9,stroke:#1F5FA8,stroke-width:2px,color:#1E2B3C
    class OM acct
    class GH gg
    class PW dl
    class RP perm
```

</div>

### File shares

DPE-FS01 has two shares. Access-based enumeration (ABE) hides folders inside a share, not the share itself, so the department folders sit together under one share.

| Share | Folders | Who sees what |
| --- | --- | --- |
| `\\DPE-FS01\Departments` | `Engineering`, `Admin`, `Accounting` | Each user sees only the folders their groups can open |
| `\\DPE-FS01\Projects` | Project folders | Everyone can read; only Engineering can change |

Staff can list the top of `Departments`, but have no rights there beyond that. The `DL-` groups carry Modify on each department folder. Built in W1.

`GG-Leadership` has no file permissions yet. It exists for leadership-only Group Policy or shares later, without creating a fourth user OU.

## Configuration

Nothing is applied to a domain controller in D3. The scripts below are written and checked, and they run in S8 ([AD Structure](index.md)) on DPE-DC01, which was [promoted in S5](dc1-build.md).

### Files

| File | Purpose |
| --- | --- |
| `scripts/data/dpe-users.csv` | 25 fictional staff: EmployeeID, FirstName, LastName, Username, Department, Title, Manager, ExtraGroups |
| `scripts/data/dpe-groups.csv` | 12 groups (S8 adds `GG-AdminAccounts` before the run): Name, Scope, OU, Description, MemberOf (the AGDLP nesting) |
| `scripts/ad/01-New-DpeOUs.ps1` | Creates the 15 OUs (protected from accidental deletion) and adds the `desertpeakeng.com` UPN suffix |
| `scripts/ad/02-New-DpeGroups.ps1` | Creates the groups, then nests each `GG-` group into its `DL-` groups |
| `scripts/ad/03-New-DpeUsers.ps1` | Creates the users in their department OU, adds `GG-<Department>` plus extras, then sets managers |
| `scripts/ad/04-Set-DpeHelpDeskDelegation.ps1` | Grants Reset Password, `pwdLastSet` and `lockoutTime` on user objects under `DPE\Users` to `DL-AD-UserPasswordReset` |

Every script supports `-WhatIf`, stops on the first error, and skips objects that already exist, so it is safe to run again after a fix.

### Staff accounts

| Department | Count | Roles | Extra groups |
| --- | --- | --- | --- |
| Engineering | 15 | Principal Engineer, 4 Project Engineers, 6 Design Engineers, 3 CAD Drafters, Field Inspector | Principal Engineer: `GG-Leadership` |
| Admin | 6 | Managing Partner, Office Manager, HR Generalist, Receptionist, Marketing Coordinator, Project Coordinator | Managing Partner: `GG-Leadership`, `GG-Partners` · Office Manager: `GG-HelpDesk` |
| Accounting | 4 | Controller, 2 AP/AR Specialists, Payroll and Billing Clerk | None |

!!! warning "Passwords"
    `03-New-DpeUsers.ps1` asks for the initial password at a prompt (`Read-Host -AsSecureString`). It is kept only in the lab's Bitwarden vault and is never written to the script, the CSV or this repo. Every user must change it at first sign-in.

### Run order (S8)

=== "PowerShell (S8)"

    ```powershell
    # On DPE-DC01 (or DPE-ADM01 with RSAT), as a Domain Admin, from the repo's scripts\ad folder
    .\01-New-DpeOUs.ps1 -WhatIf          # preview
    .\01-New-DpeOUs.ps1
    .\02-New-DpeGroups.ps1 -WhatIf
    .\02-New-DpeGroups.ps1
    .\03-New-DpeUsers.ps1 -WhatIf
    .\03-New-DpeUsers.ps1                # prompts for the initial password
    .\04-Set-DpeHelpDeskDelegation.ps1
    ```

=== "Admin account (S8)"

    The scripts create staff accounts only. S8 also creates what the admin tests need (AD-05, GP-04, GP-06):

    1. Add `GG-AdminAccounts` to `dpe-groups.csv` before running the scripts. The [admin password policy](../04-endpoints/gpo-design.md#settings) applies to it.
    2. Create the admin account `adm-camilo.alvarez` in `DPE\Admin Accounts`, with its password typed at a prompt and kept in Bitwarden.
    3. Add it to `GG-AdminAccounts` and `Domain Admins`.

=== "What each step checks first"

    1. OU exists? Skip. UPN suffix present? Skip.
    2. Group exists? Skip. Already nested? Skip. A `MemberOf` group missing from the CSV stops the run.
    3. Usernames over 20 characters or duplicated in the CSV stop the run before AD is touched. Existing users are skipped, but missing group memberships are still added.
    4. `dsacls` exit code is checked for each grant.

## Validation

| Check (D3) | Expected | Actual |
| --- | --- | --- |
| PowerShell parser on all four scripts | No syntax errors | 4 of 4 OK |
| CSV loads with `Import-Csv` | 25 rows: 15 Engineering, 6 Admin, 4 Accounting | 25 rows, 15/6/4 |
| Every username is `first.last` and 20 characters or fewer | Yes | Yes (longest is 16) |
| Every group named in `dpe-users.csv` and `MemberOf` exists in `dpe-groups.csv` | Yes | Yes |

![Import-Csv shows the 25 fictional staff with username, department, title, manager and extra groups](../assets/img/d3-user-csv.png)

![PowerShell parser check: all four AD scripts report OK](../assets/img/d3-scripts-parse-check.png)

S8 adds the real proof: the OU tree in ADUC, `Get-ADGroupMember` for each `DL-` group, a sign-in as a test user, and a password reset done as the Office Manager that fails on an admin account.

## Troubleshooting / lessons learned

- An apostrophe in a surname (`O'Connor`) would break an AD filter string or a username. The username function strips everything except letters, digits, dots and hyphens, and the display name keeps the apostrophe.
- The Managing Partner needs Accounting access but is not in Accounting. Adding the Managing Partner straight to `DL-FS-Accounting-RW` would break AGDLP, so a `GG-Partners` role group carries that access instead.
- With `-WhatIf`, nothing is created, so later steps cannot find their groups. The scripts print a "What if" line in that case instead of failing.

## References

- [Active Directory OU design (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/reviewing-ou-design-concepts)
- [Group scopes (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/manage/understand-security-groups)
- [Naming conventions in Active Directory (Microsoft Learn)](https://learn.microsoft.com/en-us/troubleshoot/windows-server/active-directory/naming-conventions-for-computer-domain-site-ou)
- [New-ADUser (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/activedirectory/new-aduser)
- [dsacls (Microsoft Learn)](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/cc771151(v=ws.11))
