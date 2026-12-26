# Test Plan

> **Session:** D4 · **Date:** Dec 19, 2026 (stretch Wi-Fi tests added Dec 23; test order corrected and FW-18 added Dec 24; S5 results added Dec 25) · **Status:** Complete (plan; run in S4–S11, W1–W3 and MG1)

## Summary

This is the validation checklist that proves Desert Peak Engineering's environment works and that every item in the rock's [Definition of Done](../00-project/index.md#definition-of-done) is true. Section headings name the Definition of Done items they prove (DoD 1–9). Each test has an ID, the exact command or action, the expected result and the session that first runs it. S11 runs the whole list again end to end and records the results on the Validation page (S11); any failure is fixed and re-tested before the rock is called done.

Related: [Firewall Traffic Matrix](../02-network/firewall-matrix.md) · [Group Policy Design](../04-endpoints/gpo-design.md) · [Company Brief: success criteria](../01-design/company-brief.md#success-criteria)

## Design decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Test IDs | `<AREA>-<NN>` (for example `FW-04`) | Runbooks, journal entries and screenshots can point to one exact test |
| Evidence | Every test produces command output or a screenshot named `<session>-test-<id>.png` | A pass without proof doesn't count |
| Test from real VLANs | Firewall, DNS and DHCP tests run from a device on the source VLAN, not from the firewall | Proves the path a user's traffic actually takes |
| Print and guest VLANs | VLANs 40 (PRINT/VOIP) and 99 (GUEST) have no real devices yet, so they are tested by a laptop on switch port 1 (VLAN 40) or port 4 (VLAN 99), or by DPE-TEST01, whose adapter is moved with `Set-VMNetworkAdapterVlan` | No real phones, printers or guest devices exist yet |
| Order | Bottom-up: platform, switch, firewall, DNS, DHCP, AD, endpoints, files, backups | Matches the troubleshooting order; a lower failure explains the ones above it |
| Re-test after migration | The FW, DNS and AD tests run again after MG1 | Proves the move from Desktop-76 to DPE-HV01 changed nothing |
| Pass rule | All tests pass, or a failure has a written fix and a passing re-test | The rock is done or not done; no "mostly works" |

## Test devices

| Device | VLAN | Used for |
| --- | --- | --- |
| DPE-ADM01 | 10 MGMT | Admin-side tests, RSAT, LAPS retrieval |
| DPE-WS01 | 30 USERS | Staff-side tests |
| DPE-TEST01 (temporary VM) | 10, 20, 30, 40 or 99, one at a time | Any VLAN whose own device isn't built yet |
| Test laptop | 40 on switch port 1, 30 on port 3, 99 on port 4 | The same VLANs over the real cable |
| DPE-BKP01 | 20 SERVERS | Backup path to the host |

## Platform and switch (DoD 1, 2)

| ID | Test | Command / action | Expected | First run |
| --- | --- | --- | --- | --- |
| PL-01 | Sanitization record exists | Open the Firmware, Wipe and RAID page (written in SV3) | Method, drives, date and verification recorded for every drive | SV3 |
| PL-02 | Hyper-V host is up | `Get-WindowsFeature Hyper-V` on DPE-HV01 | Installed | S1 |
| PL-03 | Virtual switches | `Get-VMSwitch \| Select Name, SwitchType, NetAdapterInterfaceDescription` | `vSwitch-LAB` (trunk NIC) and `vSwitch-WAN` (NIC 2), both External | S2 (`vSwitch-LAB`), S1 (both, on DPE-HV01) |
| PL-04 | VLAN IDs per VM adapter | `Get-VMNetworkAdapterVlan -VMName * ` | DC01/FS01/NAS01/BKP01 = 20, ADM01 = 10, WS01/WS02 = 30, FW01 LAN = Trunk 10,20,30,40,99 | S2 for FW01; the others when each VM is built |
| PL-05 | Every lab VM runs on DPE-HV01 | `Get-VM` on DPE-HV01, and on Desktop-76 | All VMs on HV01; none left on Desktop-76 | MG1 |
| SW-01 | VLAN table | `show vlan` over SSH to 10.10.10.2 | VLANs 10, 20, 30, 40, 99 with the D2 port members | D2 / S11 |
| SW-02 | Trunk carries tagged VLANs only | `show interface switchport gigabitEthernet 1/0/8` | Tagged 10, 20, 30, 40, 99; VLAN 1 not on the trunk | D2 / S11 |
| SW-03 | Unused port is shut | `show interface status` | Port 7 disabled | D2 / S11 |
| SW-04 | Only secure management | `curl.exe -s http://10.10.10.2`; `Test-NetConnection 10.10.10.2` on ports 23, 443 and 22 | HTTP returns only a redirect to HTTPS, with no login page; Telnet False; HTTPS and SSH True | D2 / S11 |

## Firewall matrix tests (DoD 2)

Run in S4, again after MG1, and again in S11. These tests cover the main allowed flows and every important block from the [Firewall Traffic Matrix](../02-network/firewall-matrix.md). Before WS01, ADM01 or a guest device exists, DPE-TEST01 takes its place on the same VLAN; a test that needs a server waits until that server is built.

| ID | From | Command | Expected |
| --- | --- | --- | --- |
| FW-01 | WS01 (30) | `Test-NetConnection 10.10.20.10 -Port 389` | True (AD to DC01) |
| FW-02 | WS01 (30) | `Resolve-DnsName dpe-dc01.ad.desertpeakeng.com -Server 10.10.20.10` | Answers 10.10.20.10 |
| FW-03 | WS01 (30) | `Test-NetConnection 10.10.20.20 -Port 445` | True (file server) |
| FW-04 | WS01 (30) | `Test-NetConnection www.microsoft.com -Port 443` | True (web) |
| FW-05 | WS01 (30) | `Resolve-DnsName example.com -Server 1.1.1.1 -DnsOnly` | Times out (no DNS bypass) |
| FW-06 | WS01 (30) | `Test-NetConnection 10.10.10.10 -Port 445` | False (USERS to MGMT blocked) |
| FW-07 | WS01 (30) | `Test-NetConnection 10.10.20.20 -Port 3389` | False (no RDP from staff PCs) |
| FW-08 | WS01 (30) | `Test-NetConnection 192.168.0.1 -Port 443` | False (home LAN blocked) |
| FW-09 | WS01 (30) | `Test-NetConnection 10.10.30.1 -Port 443` | False (no firewall UI from USERS) |
| FW-10 | ADM01 (10) | `Test-NetConnection 10.10.20.20 -Port 3389` | True (admin RDP) |
| FW-11 | ADM01 (10) | `Test-NetConnection 10.10.10.1 -Port 443` | True (firewall UI) |
| FW-12 | Guest (99) | `Test-NetConnection www.microsoft.com -Port 443` and `Resolve-DnsName example.com` | True; resolves through 10.10.99.1 |
| FW-13 | Guest (99) | `Test-NetConnection 10.10.20.10 -Port 389` | False (no lab access) |
| FW-14 | Guest (99) | `Test-NetConnection 192.168.0.1 -Port 443` | False (home LAN blocked) |
| FW-15 | Test VM on 40 | `Resolve-DnsName dpe-dc01.ad.desertpeakeng.com -Server 10.10.20.10`; `Test-NetConnection 10.10.20.20 -Port 445` | DNS answers; SMB False (only the copier may scan to FS01) |
| FW-16 | BKP01 (20) | `Test-NetConnection 10.10.10.10 -Port 445` | True (Veeam to host); same test from FS01 is False |
| FW-17 | OPNsense | Firewall › Log Files › Live View while repeating FW-06 | Block entry logged on the USERS interface |
| FW-18 | Test VM on 10, 20 and 40 | `Test-NetConnection 192.168.0.1 -Port 443` | False on all three (home LAN blocked; USERS and GUEST are FW-08 and FW-14) |

Allowed flows with no test of their own:

| Flow | Rule | Why |
| --- | --- | --- |
| Staff printing | USERS 5 | The printer isn't on the network yet; WF-08 covers it if the stretch goal is built |
| Phone calls and provisioning | PRINT 5, 6 and 7 | No phones in the lab |
| DPE-ADM01 to a printer or phone web page | MGMT 6 | No printer or phone on the network yet |
| Copier scanning to DPE-FS01 | PRINT 3 | No copier in the lab; FW-15 proves that other devices are blocked |
| DPE-DC01 time from the firewall | SERVERS 1 | Checked in S5: DC01 syncs from `10.10.20.1` ([DC01 Build](../03-identity/dc1-build.md#validation)) |
| DPE-DC01 DNS to the internet | SERVERS 5 | Covered by DN-02 and DN-05 |
| Web access from MGMT | MGMT 8 | Checked when DPE-ADM01 is built (S9) |

### Results so far

| Run | Date | Passed | Waiting |
| --- | --- | --- | --- |
| S4 (interim host) | Dec 23, 2026 | FW-04 (by IP), FW-05 to FW-09, FW-11 (from Desktop-76), FW-12 to FW-14, FW-17, and the block halves of FW-15 and FW-16 | FW-01, FW-02, FW-03, FW-10, the DNS half of FW-15 and the allowed half of FW-16: their servers didn't exist yet. FW-18 was added later: its SERVERS and PRINT/VOIP parts passed in this run as extra checks, and the MGMT part ran in S5 |
| S5 (interim host) | Dec 25, 2026 | FW-01, FW-02, both halves of FW-15 and all of FW-18, in a repeat of the whole script (21 of 21). FW-13 now runs against a live DC01 | FW-03, FW-10 and the allowed half of FW-16 |

Details and evidence: [Firewall Rules](../02-network/firewall-rules.md#validation). The tests ran from DPE-TEST01, a temporary VM, in place of WS01 and the guest device.

## DNS and DHCP (DoD 3)

| ID | Test | Command / action | Expected | First run |
| --- | --- | --- | --- | --- |
| DN-01 | DC health | `dcdiag /v /c /e` on DPE-DC01 | No failed tests | S5 |
| DN-02 | DNS health | `dcdiag /test:dns /v` | Passes; forwarders reachable | S6 |
| DN-03 | Forward lookup from every client VLAN except guest | `Resolve-DnsName dpe-dc01.ad.desertpeakeng.com` from VLANs 10, 30 and 40; repeat with `dpe-fs01` once it exists | 10.10.20.10; then 10.10.20.20 | S6 from DPE-TEST01; `dpe-fs01` in W1 |
| DN-04 | Reverse lookup | `Resolve-DnsName 10.10.20.10` | `dpe-dc01.ad.desertpeakeng.com` | S6 |
| DN-05 | Internet names through DC01 | `Resolve-DnsName www.microsoft.com` from VLAN 30 | Answers via 10.10.20.10 | S6 from DPE-TEST01; WS01 in S9 |
| DN-06 | Guests can't see AD names | `Resolve-DnsName dpe-dc01.ad.desertpeakeng.com` from VLAN 99 | Fails | S6 from DPE-TEST01 |
| DH-01 | Lease on USERS via relay | `ipconfig /all` on a device on VLAN 30 | 10.10.30.100–199, gateway 10.10.30.1, DNS 10.10.20.10, suffix `ad.desertpeakeng.com` | S7 from the test laptop on port 3; WS01 in S9 |
| DH-02 | Lease on MGMT and PRINT via relay | DPE-TEST01 on VLAN 10, test laptop on port 1 (VLAN 40): `ipconfig /all` | Address from the matching scope with options 003/006/015 | S7 |
| DH-03 | ADM01 reservation | `ipconfig` on ADM01 | 10.10.10.50 | S9 |
| DH-04 | Guest DHCP from the firewall | `ipconfig /all` on the test laptop on port 4 | 10.10.99.100–199, DNS 10.10.99.1 | S7 |

### DNS results so far

| Run | Date | Passed | Waiting |
| --- | --- | --- | --- |
| S5 (interim host) | Dec 25, 2026 | None complete yet | DN-01: 37 of 38 `dcdiag` tests pass. SystemLog fails only on an error that `dcdiag` logged itself, and is repeated in S6. Leave an hour between full runs ([why](../03-identity/dc1-build.md#dcdiag-from-two-failures-to-one-explained)) |

## Active Directory (DoD 3, 4)

| ID | Test | Command / action | Expected | First run |
| --- | --- | --- | --- | --- |
| AD-01 | Domain exists | `Get-ADDomain \| Select DNSRoot, NetBIOSName, DomainMode` | `ad.desertpeakeng.com`, `DPE`, Windows Server 2025 | S5 |
| AD-02 | OUs built from script | `Get-ADOrganizationalUnit -SearchBase "OU=DPE,DC=ad,DC=desertpeakeng,DC=com" -Filter * \| Measure-Object` | Matches the D3 OU tree (protected from deletion) | S8 |
| AD-03 | Users built from CSV | `Get-ADUser -SearchBase "OU=Users,OU=DPE,DC=ad,DC=desertpeakeng,DC=com" -Filter * \| Group-Object { $_.DistinguishedName.Split(',')[1] }` | 15 Engineering, 6 Admin, 4 Accounting | S8 |
| AD-04 | AGDLP nesting | `Get-ADGroupMember DL-FS-Accounting-RW` | `GG-Accounting`, `GG-Partners`; no user objects | S8 |
| AD-05 | Help Desk delegation | As the Office Manager: reset a staff password, then try an `adm-` account | Staff reset works; `adm-` reset is denied | S8 |
| AD-06 | Workstations in the right OUs | `Get-ADComputer -Filter * \| Select Name, DistinguishedName` | WS01/WS02 in `Workstations`, ADM01 in `Admin Workstations`, FS01/BKP01 in `Servers` | S9; FS01 in W1, BKP01 in W2 |

### Active Directory results so far

| Run | Date | Passed | Waiting |
| --- | --- | --- | --- |
| S5 (interim host) | Dec 25, 2026 | AD-01 | AD-02 to AD-06: S8 and later |

## Group Policy and LAPS (DoD 5)

Full commands are in [Group Policy Design](../04-endpoints/gpo-design.md#validation-s10).

| ID | Test | Expected | First run |
| --- | --- | --- | --- |
| GP-01 | `gpresult /r /scope computer` on WS01 | Baseline, Tiering and LAPS GPOs applied | S10 |
| GP-02 | Drive maps as an Engineering user, an Accounting user and the Managing Partner | `P:` + correct `S:`; Managing Partner also `K:` | S10 |
| GP-03 | `Get-ADDefaultDomainPasswordPolicy` | Minimum length 14, lockout 5 | S10 |
| GP-04 | `Get-ADUserResultantPasswordPolicy adm-<username>` | `PSO-Admins` | S10 |
| GP-05 | `Get-LapsADPassword DPE-WS01 -AsPlainText` as a Domain Admin, then as a staff user | Password returned; staff attempt denied | S10 |
| GP-06 | Sign in to WS01 with an `adm-` Domain Admin account | Refused (tiering) | S10 |
| GP-07 | RDP to DPE-FS01 from ADM01, then from WS01 | ADM01 connects; WS01 blocked | S10 |

## File server (DoD 6)

| ID | Test | Expected | First run |
| --- | --- | --- | --- |
| FS-01 | `Get-SmbShare` on FS01 | `Departments` and `Projects` shares; `FolderEnumerationMode` = AccessBased on both | W1 |
| FS-02 | Engineering user writes to `P:`; Admin user tries to write to `P:` | Engineering succeeds; Admin read-only | W1 |
| FS-03 | Engineering user browses `\\DPE-FS01\Departments` | Only the `Engineering` folder is listed; `Admin` and `Accounting` are hidden (ABE) | W1 |
| FS-04 | `vssadmin list shadows /for=D:` and Previous Versions on a test file | Shadow copies exist; the earlier version restores | W1 |

## Backup and restore (DoD 7)

| ID | Test | Expected | First run |
| --- | --- | --- | --- |
| BK-01 | Veeam job history for DC01, FS01, ADM01 | Last run Success, within 24 hours of the last time the lab was powered on ([lab limit](../01-design/company-brief.md#constraints-and-assumptions) on R-13) | W2 |
| BK-02 | Copy job to DPE-USB01 | Success; drive then unplugged and stored away (R-14) | W2 |
| BK-03 | Restore a deleted share folder | Folder back with permissions; time recorded | W3 |
| BK-04 | Restore a single file from shadow copies | File back; time recorded | W3 |
| BK-05 | Restore a whole VM from the USB copy | VM boots and passes FW-01 and DN-03; time recorded, under 4 hours (RTO, R-12) | W3 |

## Migration (DoD 1)

| ID | Test | Expected | First run |
| --- | --- | --- | --- |
| MG-01 | `Get-VMHostSupportedVersion -Default` on Desktop-76 and DPE-HV01 | HV01 supports every exported VM's configuration version | MG1 |
| MG-02 | Downtime timer from first shutdown to last post-move test | Recorded in the migration runbook | MG1 |
| MG-03 | Post-move re-test: FW-01 to FW-18 (except tests whose servers come later), DN-01, DN-03 | All pass on DPE-HV01 | MG1 |
| MG-04 | Old copies removed from Desktop-76 | `Get-VM` on Desktop-76 lists no lab VMs (no DC can run twice) | MG1 |

## Break/fix scenarios (DoD 8)

Each is broken on purpose in S11, diagnosed in order (physical, link, VLAN tag, IP, routing, DNS, service), fixed and written up as a runbook.

| ID | Fault injected | Symptom to diagnose | Proven fixed by |
| --- | --- | --- | --- |
| BF-01 | Delete the `dpe-fs01` A record in DNS | `P:` and `S:` fail to map | DN-03, GP-02 |
| BF-02 | Disable the DHCP relay on the USERS interface | WS01 gets a 169.254.x.x address | DH-01 |
| BF-03 | Remove VLAN 30 from trunk port 8 on DPE-SW01 | Everything on VLAN 30 loses its gateway | SW-02, FW-01 |

## Stretch goal: Wi-Fi and printing (not part of the rock)

These tests prove DPE-AP01 and DPE-PRN01 if that stretch goal is built. They are **not** part of the Definition of Done, so the validation checklist (DoD 8) passes or fails without them. They run after S7, because Wi-Fi devices need DHCP; WF-08 also needs DPE-WS01 (S9). The design is [ADR-005](../01-design/adr/adr-005-wifi-by-vlan.md).

The test laptop connects to one Wi-Fi network at a time, with no Ethernet cable.

| ID | From | Command / action | Expected |
| --- | --- | --- | --- |
| WF-01 | DPE-SW01 | `show interface switchport gigabitEthernet 1/0/2` | VLAN 10 untagged; 30, 40 and 99 tagged; PVID 10 |
| WF-02 | Admin PC (10) | `Test-NetConnection 10.10.10.3 -Port 443` | True (access point web page) |
| WF-03 | Test laptop | `netsh wlan show networks` | `DPE-STAFF`, `DPE-PRINT` and `DPE-GUEST`, all with a password; the access point's factory networks are gone |
| WF-04 | Laptop on `DPE-STAFF` | `ipconfig /all`; `Test-NetConnection 10.10.20.10 -Port 389` | 10.10.30.100–199 with DNS 10.10.20.10; True |
| WF-05 | Laptop on `DPE-STAFF`, then `DPE-GUEST` | `Test-NetConnection 10.10.10.3 -Port 443` | False on both (no access point management over Wi-Fi) |
| WF-06 | Laptop on `DPE-GUEST` | `ipconfig /all`; `Test-NetConnection www.microsoft.com -Port 443` | 10.10.99.100–199 with DNS 10.10.99.1; True |
| WF-07 | Laptop on `DPE-GUEST` | `Test-NetConnection` to `10.10.20.10 -Port 389`, `10.10.40.52 -Port 631` and `192.168.0.1 -Port 443` | False on all three |
| WF-08 | WS01 (30), then laptop on `DPE-STAFF` | `Test-NetConnection 10.10.40.52 -Port 631`, then print a test page | True; the page prints |
| WF-09 | Laptop on `DPE-PRINT` | `Test-NetConnection` to `10.10.20.20 -Port 445` and `192.168.0.1 -Port 443`; `ipconfig /all` | False on both; address in 10.10.40.100–199, which proves the VLAN |

## Documentation (DoD 9)

| ID | Check | Expected |
| --- | --- | --- |
| DOC-01 | Site has the executive summary, as-built page, final inventory, every diagram in the [diagram list](../00-project/index.md#diagrams), the ADRs and the session logs | All present and rendering |
| DOC-02 | Public repo scan | No passwords, keys, serials, MACs or real client data (`publish.ps1` checks plus a manual read) |
| DOC-03 | Release and video | v1.0 tag on GitHub; 5–8 minute walkthrough linked from the home page |
| DOC-04 | Link sent to my manager | Sent by Sat Jan 30, 2027 |

## References

- [dcdiag (Microsoft Learn)](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/cc731968(v=ws.11))
- [Test-NetConnection (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/nettcpip/test-netconnection)
- [Resolve-DnsName (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/dnsclient/resolve-dnsname)
- [Set-VMNetworkAdapterVlan (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/hyper-v/set-vmnetworkadaptervlan)
- [OPNsense: Live log view](https://docs.opnsense.org/manual/logging_firewall.html)
