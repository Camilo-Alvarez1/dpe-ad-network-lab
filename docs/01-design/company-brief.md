# Company Brief: Desert Peak Engineering

> **Session:** P3 · **Date:** Dec 12, 2026 (corrected Dec 24) · **Status:** Complete

!!! note "Fictional client"
    Desert Peak Engineering, its staff and its data are fictional. The company exists to give the lab real business requirements to design against, the same way an MSP scopes a new client.

## Summary

Desert Peak Engineering (DPE) is a 25-person civil and structural engineering firm in Henderson, Nevada. It has outgrown the informal IT setup it started with and has hired an MSP to deliver a managed, documented network, Active Directory, file services and tested backups. This brief records who the client is, what it needs and how the delivery is judged.

## Company at a glance

| Item | Detail |
| --- | --- |
| Legal name | Desert Peak Engineering (company code **DPE**) |
| Industry | Civil and structural engineering: site design, grading and drainage, structural design |
| Clients | Homebuilders, commercial developers and Clark County cities |
| Founded | 2014 |
| Staff | 25 in three departments: Engineering 15, Admin 6, Accounting 4 |
| Location | One office in Henderson, NV |
| Business hours | Monday to Friday, 7:00 AM to 5:00 PM |
| Maintenance window | Weeknights after 7:00 PM and weekends |
| Public domain | `desertpeakeng.com` |
| Active Directory domain | `ad.desertpeakeng.com` (ADR-003, D3) |
| Key software | AutoCAD Civil 3D, Revit, Bluebeam Revu, QuickBooks Desktop Enterprise, Microsoft 365 email |

## Departments and roles

```mermaid
flowchart TB
    DPE["Desert Peak Engineering<br/>25 staff"]
    DPE --> ENG["Engineering · 15"]
    DPE --> ADM["Admin · 6"]
    DPE --> ACC["Accounting · 4"]
    LEAD{{"Leadership group<br/>Managing Partner, Principal Engineer"}}
    ADM -.-> LEAD
    ENG -.-> LEAD
```

| Department | Count | Roles |
| --- | --- | --- |
| Engineering | 15 | 1 Principal Engineer (Leadership), 4 Project Engineers (PE), 6 Design Engineers (EIT), 3 CAD Drafters, 1 Field Inspector |
| Admin | 6 | 1 Managing Partner (Leadership), 1 Office Manager (on-site IT contact), 1 HR Generalist, 1 Receptionist, 1 Marketing Coordinator, 1 Project Coordinator |
| Accounting | 4 | 1 Controller, 2 AP/AR Specialists, 1 Payroll and Billing Clerk |

Leadership sits inside its home department. A cross-department **Leadership** group holds the Managing Partner and Principal Engineer without a fourth department. It has no permissions yet; the Managing Partner's access to Accounting files comes from a separate partners group ([AD Design](../03-identity/ad-design.md)). Staff names are fictional and are generated in the user CSV (D3).

## Current state

DPE's IT was run part-time by one of its engineers, who has left the firm. The MSP's discovery found:

| Finding | Business risk |
| --- | --- |
| PCs in a peer-to-peer workgroup, no central logins | No way to disable a departing employee's access in one place |
| Shared and reused passwords, local admin rights for everyone | One stolen password opens every PC |
| Project files on a consumer NAS under a desk | One drive failure or theft loses years of drawings |
| No backups, and none ever tested | A ransomware hit or deleted folder cannot be recovered |
| Flat network: staff, guests, phones and printers on one subnet | A visitor's infected laptop can reach the accounting PCs |
| No documentation | Every fix starts from zero; the firm depends on one person's memory |

The firm is growing past 20 staff, and its larger clients are starting to ask how project data is protected.

## Requirements

| ID | Requirement | How the lab meets it | Session |
| --- | --- | --- | --- |
| R-01 | Every user signs in with their own account, managed in one place | Active Directory on DPE-DC01, users built from scripts | S5, S8 |
| R-02 | Departing staff lose all access with one action | Disable the AD account. Staff have no local accounts; the only one on each PC is the administrator account managed by LAPS (R-10) | S8 |
| R-03 | Each department has a network drive that maps automatically | Department folders on DPE-FS01, drives mapped by Group Policy | W1, S10 |
| R-04 | A Projects drive every employee can read; only Engineering can change it | Projects share with AGDLP read and modify groups | W1 |
| R-05 | Accounting files are visible only to Accounting and the Managing Partner | NTFS permissions on the Accounting folder, hidden from everyone else by access-based enumeration on the `Departments` share | W1 |
| R-06 | Staff can restore their own deleted or overwritten files from earlier in the day | Shadow copies on DPE-FS01 | W1 |
| R-07 | Servers, PCs, phones and printers are separated, and guests get internet only | VLANs 10, 20, 30, 40 and 99 behind DPE-FW01 with least-privilege rules | D1, S3, S4 |
| R-08 | The plotter, copier and VoIP desk phones work on their own network | VLAN 40 PRINT/VOIP, PoE+ ports on DPE-SW01 | D2 |
| R-09 | Admin work happens only from one locked-down machine | DPE-ADM01 on VLAN 10 is the only PC allowed to RDP to servers | S9, S10 |
| R-10 | Every PC has a unique, rotating local admin password | Windows LAPS | S10 |
| R-11 | Password and lockout rules apply to every account | Domain password and lockout policy by GPO | S10 |
| R-12 | File server and logins are back within **4 hours** of a failure (RTO 4 h) | Veeam restores, timed in the restore test | W2, W3 |
| R-13 | No more than **24 hours** of files are ever lost (RPO 24 h) | Nightly Veeam jobs to DPE-NAS01, copy job to DPE-USB01 (see the lab limit under [Constraints](#constraints-and-assumptions)) | W2 |
| R-14 | One backup copy is offline and away from the server | DPE-USB01, unplugged and stored separately between copy jobs | W2 |
| R-15 | The Office Manager can reset passwords and unlock accounts, nothing more | Help Desk delegation on the user OUs | S8 |
| R-16 | Everything is documented so any technician can support it | This docs site: design, ADRs, runbooks, as-built | All |

## Success criteria

The delivery is accepted when every item below is proven on this site.

| Criterion | Proof | Requirements |
| --- | --- | --- |
| Every staff member can sign in to a domain-joined PC and sees only their own drives | gpresult and test sign-ins as users from each department | R-01, R-03, R-04, R-05 |
| A guest device reaches the internet and nothing else | Firewall matrix tests from VLAN 99 | R-07 |
| No user VLAN can reach the lab host, the admin VLAN or the home network | Firewall matrix tests | R-07, R-09 |
| A deleted folder, a single file and a whole VM are restored inside 4 hours | Timed restore test runbook | R-06, R-12, R-13 |
| Backups ran within 24 hours of the last time the lab was powered on, with a copy on the offline drive | Veeam job history | R-13, R-14 |
| LAPS passwords rotate and only admins can read them | LAPS retrieval from DPE-ADM01 | R-10 |
| dcdiag is clean and DNS on DPE-DC01 resolves from every VLAN except guest, which is blocked on purpose | dcdiag and nslookup output | R-01 |
| Three break/fix scenarios are written up as runbooks | Runbooks section | R-16 |

## Scope

| In scope | Out of scope (future work) |
| --- | --- |
| One office network: switch, firewall, five VLANs | Second office or site-to-site VPN |
| Active Directory, DNS, DHCP on one domain controller | Second domain controller (stretch goal) |
| Three domain-joined Windows 11 workstations: two staff PCs and one admin workstation | Rolling out all 25 physical PCs |
| Department and Projects file shares | Microsoft 365 tenant, email and Teams setup |
| Veeam backups to a NAS VM plus an offline USB copy | Cloud or offsite backup copy |
| Group Policy baseline and Windows LAPS | Formal CIS benchmark hardening |
| Wired connections for PCs, phones and printers | Office Wi-Fi for staff, printing and guests (stretch goal: [ADR-005](adr/adr-005-wifi-by-vlan.md)) |
| Office-based staff | Remote access VPN for staff (stretch goal: WireGuard) |
| Documentation, validation and runbooks | 802.1X network access control (stretch) |

## Constraints and assumptions

- **One host:** every server runs as a VM on a single decommissioned server (DPE-HV01). Production would use at least two hosts.
- **Backup repository on the same host:** DPE-NAS01 shares hardware with what it protects. Production would use separate NAS hardware and an offsite or cloud copy. This risk is accepted and documented in the backup design.
- **Backups run only when the lab is on:** the client design is a backup every night (R-13). The lab server is powered on for work sessions only, so its backups run on those days. Production would leave the server on and meet the 24-hour target every day.
- **Evaluation licensing:** Windows Server 2025 (180 days) and Windows 11 Enterprise (90 days) evaluations cover the delivery period.
- **Budget:** free software throughout; the hardware is listed in the [Bill of Materials](../00-project/bill-of-materials.md), and costs are kept in a private tracker.
- **Deadline:** delivered by Monday, Feb 1, 2027.

## References

- [Inventory](../00-project/inventory.md): every asset, its role and network location
- [Architecture Decision Records](adr/index.md)
- [Session Key](../00-project/sessions.md)
