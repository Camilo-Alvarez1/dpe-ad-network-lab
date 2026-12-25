# Group Policy Design

> **Session:** D4 · **Date:** Dec 19, 2026 (drive paths updated Dec 24) · **Status:** Complete (design; built and validated in S10)

## Summary

Group Policy enforces Desert Peak Engineering's rules on every domain-joined machine, so nobody has to set anything by hand: password and lockout rules for every account (R-11), department drives that map on sign-in (R-03), a unique rotating local admin password on every PC and server (R-10), and server RDP only from the admin workstation (R-09). This page lists each GPO, where it is linked and every setting it carries. S10 builds them from this list and proves them with `gpresult`.

Related: [AD Design](../03-identity/ad-design.md) (OU tree and groups) · [Firewall Traffic Matrix](../02-network/firewall-matrix.md) · [Company Brief](../01-design/company-brief.md)

## Design decisions

| Decision | Choice | Why |
| --- | --- | --- |
| GPO naming | `DPE-<Target>-<Purpose>`; targets `DOM`, `WKS`, `ADM`, `SRV`, `ALL`, `USR` | The name says what it hits and why; sorts cleanly in GPMC |
| One job per GPO | Each GPO does one thing (baseline, LAPS, drive maps, RDP) | A broken setting is found and rolled back without touching the rest |
| Default Domain Policy | Password, lockout and Kerberos settings only | Those must be set at the domain level; everything else stays out of it |
| Default GPOs | Default Domain Controllers Policy left unchanged | Keeps a known-good recovery point |
| Link location | All custom GPOs link under the `DPE` OU, never the domain root. One deliberate exception: `DPE-SRV-RDP-ADM01Only` is also linked to the Domain Controllers OU | Built-in containers are never hit by mistake; DPE-DC01 is a server too, so it gets the same "RDP only from DPE-ADM01" rule and nothing else |
| Computer vs user settings | Computer GPOs have user settings disabled, and user GPOs the reverse | Faster processing; obvious which half matters |
| Password rules | 14 characters minimum, complexity on, no forced expiry, lockout after 5 tries for 15 minutes | Length and no forced expiry follow NIST SP 800-63B and Microsoft guidance. Complexity is a deliberate deviation: NIST advises against composition rules and recommends a banned-password list instead, but AD has no built-in banned-password list without Entra ID Password Protection, so complexity stays on as the compensating control. Lockout stops guessing without locking staff out all day |
| Admin accounts | Fine-grained password policy: 20 characters minimum for `adm-*` accounts | Admin accounts are the biggest prize; FGPP applies without a second domain |
| Security baseline | Microsoft Security Baseline for Windows 11 (Security Compliance Toolkit, free), imported into one GPO | Vendor-tested settings instead of hand-picked ones; version recorded in S10 |
| Local admin | Windows LAPS, passwords stored in AD, readable only by Domain Admins | R-10; one stolen local password no longer opens every PC |
| Admin tiering | Domain Admins are denied sign-in on user workstations | A domain admin credential is never left on a staff PC; technicians use the LAPS account there |
| Drive maps | Group Policy Preferences with item-level targeting by `GG-` group | One GPO maps every department's drive; new staff get the right drive from group membership alone |
| Security filtering | Default (Authenticated Users) everywhere; targeting done inside GPP | Fewer moving parts; avoids the MS16-072 read-permission trap |

## GPO links

<div class="dpe-legend-diagram" markdown>

```mermaid
flowchart TB
    D["ad.desertpeakeng.com"]
    DDP["Default Domain Policy<br/>password · lockout · Kerberos"]
    D --- DDP
    D --> DCS["Domain Controllers"]
    DCS --- G5["DPE-SRV-RDP-ADM01Only"]
    D --> DPE["OU: DPE"]
    DPE --> U["Users<br/>Engineering · Admin · Accounting"]
    U --- G6["DPE-USR-DriveMaps"]
    DPE --> C["Computers"]
    C --> CW["Workstations<br/>DPE-WS01, DPE-WS02"]
    CW --- G1["DPE-WKS-Baseline"]
    CW --- G2["DPE-WKS-Tiering"]
    CW --- G4["DPE-ALL-LAPS"]
    C --> CA["Admin Workstations<br/>DPE-ADM01"]
    CA --- G1b["DPE-WKS-Baseline"]
    CA --- G3["DPE-ADM-Hardening"]
    CA --- G4b["DPE-ALL-LAPS"]
    DPE --> S["Servers<br/>DPE-FS01, DPE-BKP01"]
    S --- G5b["DPE-SRV-RDP-ADM01Only"]
    S --- G4c["DPE-ALL-LAPS"]

    classDef gpo fill:#FFFFFF,stroke:#A9502F,stroke-width:2px,color:#1E2B3C
    classDef ou fill:#F7F3EE,stroke:#1E2B3C,stroke-width:2px,color:#1E2B3C
    class DDP,G1,G1b,G2,G3,G4,G4b,G4c,G5,G5b,G6 gpo
    class D,DCS,DPE,U,C,CW,CA,S ou
```

</div>

| GPO | Linked to | Enforced | Settings half | Requirement |
| --- | --- | --- | --- | --- |
| Default Domain Policy | Domain root | No | Computer | R-11 |
| `DPE-WKS-Baseline` | `DPE\Computers\Workstations`, `DPE\Computers\Admin Workstations` | No | Computer | None directly (hardening baseline for every PC) |
| `DPE-WKS-Tiering` | `DPE\Computers\Workstations` | No | Computer | R-09 |
| `DPE-ADM-Hardening` | `DPE\Computers\Admin Workstations` | No | Computer | R-09 |
| `DPE-ALL-LAPS` | `Workstations`, `Admin Workstations`, `DPE\Servers` | No | Computer | R-10 |
| `DPE-SRV-RDP-ADM01Only` | `DPE\Servers`, `Domain Controllers` | No | Computer | R-09 |
| `DPE-USR-DriveMaps` | `DPE\Users` | No | User | R-03, R-04, R-05 |
| `PSO-Admins` (fine-grained password policy, not a GPO) | Applied to `adm-*` accounts through a group | n/a | n/a | R-11 |

## Settings

=== "Default Domain Policy"

    Computer Configuration › Policies › Windows Settings › Security Settings › Account Policies

    | Setting | Value |
    | --- | --- |
    | Minimum password length | 14 characters |
    | Password must meet complexity requirements | Enabled |
    | Enforce password history | 24 passwords |
    | Maximum password age | 0 (never expires) |
    | Minimum password age | 1 day |
    | Store passwords using reversible encryption | Disabled |
    | Account lockout threshold | 5 invalid attempts |
    | Account lockout duration | 15 minutes |
    | Reset account lockout counter after | 15 minutes |
    | Kerberos policy | Defaults (10-hour tickets, 5-minute clock skew) |

    !!! note "Why no expiry"
        Forced 90-day changes push people toward `Summer2027!`-style passwords. NIST SP 800-63B and Microsoft's baseline drop expiry and change a password only when it may be compromised.

    !!! note "Why complexity stays on"
        NIST SP 800-63B recommends against composition rules (forced upper case, digits, symbols) and asks for a check against known-breached passwords instead. On-premises AD can't do that check without Microsoft Entra ID Password Protection (a paid add-on here), so the 14-character minimum is kept together with complexity. With a banned-password list in production, complexity would be turned off.

=== "PSO-Admins"

    Fine-grained password policy (Active Directory Administrative Center › System › Password Settings Container), applied to `GG-AdminAccounts`, which holds every `adm-*` account.

    | Setting | Value |
    | --- | --- |
    | Precedence | 10 |
    | Minimum password length | 20 characters |
    | Complexity | Enabled |
    | Password history | 24 |
    | Maximum password age | 0 (never) |
    | Lockout threshold / duration / reset | 5 / 30 minutes / 30 minutes |
    | Protect from accidental deletion | Yes |

    `GG-AdminAccounts` is new; S8 adds it to `dpe-groups.csv` before the scripts run.

=== "DPE-WKS-Baseline"

    | Area | Setting | Value |
    | --- | --- | --- |
    | Baseline | Import "MSFT Windows 11 – Computer" and "Defender Antivirus" from the Microsoft Security Compliance Toolkit | Latest release at S10 |
    | Firewall | Windows Defender Firewall: Domain, Private and Public profiles | On; inbound blocked by default |
    | Remote Desktop | Allow users to connect remotely using Remote Desktop Services | Disabled on staff PCs |
    | Screen lock | Interactive logon: Machine inactivity limit | 900 seconds (15 minutes) |
    | Sign-in banner | Interactive logon: Message title / text | "Desert Peak Engineering" / "Authorized use only. Activity may be monitored." |
    | Last user | Interactive logon: Don't display last signed-in | Enabled |
    | Updates | Windows Update for Business: quality updates deferred | 3 days; feature updates 30 days |
    | Updates | Configure Automatic Updates | 4 – Auto download and schedule install, 3:00 AM daily |
    | Time | Windows Time | Domain hierarchy (NT5DS), the default |

=== "DPE-WKS-Tiering"

    User Rights Assignment on staff workstations.

    | Setting | Value |
    | --- | --- |
    | Deny log on locally | `Domain Admins`, `Enterprise Admins` |
    | Deny log on through Remote Desktop Services | `Domain Admins`, `Enterprise Admins` |
    | Deny access to this computer from the network | `Domain Admins`, `Enterprise Admins` |

    A technician at a staff PC signs in with the LAPS-managed local account, never a domain admin account.

=== "DPE-ADM-Hardening"

    | Setting | Value |
    | --- | --- |
    | Allow log on locally | `Administrators`, `GG-AdminAccounts` |
    | Deny log on locally | `GG-Engineering`, `GG-Admin`, `GG-Accounting` |
    | Removable storage: All removable storage classes, deny all access | Enabled |
    | Allow users to connect remotely using Remote Desktop Services | Disabled (ADM01 is a source of RDP, never a target) |

=== "DPE-ALL-LAPS"

    Computer Configuration › Policies › Administrative Templates › System › LAPS (Windows LAPS, built into Windows 11 and Server 2025).

    | Setting | Value |
    | --- | --- |
    | Configure password backup directory | Active Directory |
    | Password settings: complexity | Large + small letters + numbers + specials |
    | Password settings: length | 20 characters |
    | Password settings: age | 30 days |
    | Name of administrator account to manage | Built-in Administrator (default) |
    | Enable password encryption | Enabled (readable only by Domain Admins) |
    | Post-authentication actions | Reset the password and sign out the account, 8 hours after use |

    One-time AD setup in S10: `Update-LapsADSchema`, then `Set-LapsADComputerSelfPermission` on `DPE\Computers` and `DPE\Servers`. Domain controllers are excluded: LAPS on a DC manages the DSRM password, which stays in Bitwarden.

=== "DPE-SRV-RDP-ADM01Only"

    | Area | Setting | Value |
    | --- | --- | --- |
    | Remote Desktop | Allow users to connect remotely using Remote Desktop Services | Enabled |
    | Remote Desktop | Require user authentication for remote connections by using NLA | Enabled |
    | Firewall | Inbound rule "DPE - RDP from DPE-ADM01" | TCP 3389, remote address `10.10.10.50` only, Domain profile |
    | Firewall | Built-in "Remote Desktop" inbound rules | Not enabled |
    | User rights | Allow log on through Remote Desktop Services | `Administrators` |

    This is defense in depth: DPE-FW01 already blocks RDP from every VLAN except DPE-ADM01 ([Firewall Traffic Matrix](../02-network/firewall-matrix.md)), and the server's own firewall enforces the same rule if a VM is ever moved to the wrong VLAN.

=== "DPE-USR-DriveMaps"

    User Configuration › Preferences › Windows Settings › Drive Maps. Action **Update**, Reconnect on, label shown below. The two shares, `Departments` and `Projects`, are designed on [AD Design](../03-identity/ad-design.md#file-shares) and built in W1.

    | Drive | Path | Label | Item-level targeting |
    | --- | --- | --- | --- |
    | `P:` | `\\DPE-FS01\Projects` | Projects | `GG-Engineering` OR `GG-Admin` OR `GG-Accounting` |
    | `S:` | `\\DPE-FS01\Departments\Engineering` | Engineering | `GG-Engineering` |
    | `S:` | `\\DPE-FS01\Departments\Admin` | Admin | `GG-Admin` |
    | `S:` | `\\DPE-FS01\Departments\Accounting` | Accounting | `GG-Accounting` |
    | `K:` | `\\DPE-FS01\Departments\Accounting` | Accounting | `GG-Partners` |

    Every staff member sees `P:` (Projects) and `S:` (their department folder). The Managing Partner, who sits in Admin, also gets Accounting as `K:`. The drive only maps the path: what a user can open is still decided by the AGDLP permissions on DPE-FS01, and access-based enumeration hides the folders they can't open.

## Validation (S10)

| Test | Command / action | Expected |
| --- | --- | --- |
| GPOs apply to a staff PC | `gpresult /r /scope computer` on DPE-WS01 | `DPE-WKS-Baseline`, `DPE-WKS-Tiering`, `DPE-ALL-LAPS` listed under Applied |
| Drive maps per department | Sign in to DPE-WS01 as an Engineering user, then an Accounting user; `net use` | Engineering: `P:` + `S:`=Engineering · Accounting: `P:` + `S:`=Accounting |
| Managing Partner gets Accounting | Sign in as the Managing Partner; `net use` | `P:`, `S:`=Admin, `K:`=Accounting |
| Password policy | `Get-ADDefaultDomainPasswordPolicy` | MinPasswordLength 14, LockoutThreshold 5 |
| Admin PSO | `Get-ADUserResultantPasswordPolicy adm-<username>` | `PSO-Admins` |
| LAPS | `Get-LapsADPassword DPE-WS01 -AsPlainText` from DPE-ADM01 as a Domain Admin | Returns a password; the same command as a staff user fails |
| Tiering | Sign in to DPE-WS01 with an `adm-` Domain Admin account | Refused |
| RDP lockdown | `Test-NetConnection DPE-FS01 -Port 3389` from DPE-ADM01, then from DPE-WS01 | ADM01 True; WS01 False |
| Full report | `gpresult /h C:\Lab\exports\s10-gpresult-ws01.html` | Report saved as evidence (scrubbed before commit) |

These tests also appear in the [Test Plan](../05-operations/test-plan.md#group-policy-and-laps-dod-5).

## References

- [Group Policy overview (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/manage/group-policy/group-policy-overview)
- [Password policy recommendations (Microsoft Learn)](https://learn.microsoft.com/en-us/microsoft-365/admin/misc/password-policy-recommendations)
- [NIST SP 800-63B: Digital Identity Guidelines, Authentication](https://pages.nist.gov/800-63-4/sp800-63b.html)
- [Fine-grained password policies (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/get-started/adac/fine-grained-password-policies)
- [Windows LAPS overview (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-overview)
- [Microsoft Security Compliance Toolkit](https://learn.microsoft.com/en-us/windows/security/operating-system-security/device-management/windows-security-configuration-framework/security-compliance-toolkit-10)
- [Group Policy Preferences: Drive Maps (Microsoft Learn)](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/cc770902(v=ws.11))
