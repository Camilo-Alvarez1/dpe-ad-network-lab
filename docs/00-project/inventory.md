# Inventory

> **Session:** P3 · **Date:** Dec 12, 2026 (IP plan applied in D1; DPE-SW01 built in D2, Dec 13; interim host added Dec 19; vSwitch-LAB and the DPE-FW01 shell built in S2, Dec 20; DPE-FW01 built in S3, Dec 22; firewall rules and DPE-TEST01 added in S4, Dec 23; DPE-AP01 and DPE-PRN01 added as stretch assets, Dec 23; memory total corrected Dec 24; DPE-HV01 received and DPE-DC01 built in S5, Dec 25) · **Status:** In progress (updated as each asset is built)

Every physical and virtual asset in the Desert Peak Engineering lab, with its role, size, network location and status. Names follow the Company-Role-Number standard (`DPE-<ROLE><NN>`). Planned IP addresses follow the [IP Plan](../01-design/ip-plan.md) (D1).

| Status | Meaning |
| --- | --- |
| Planned | In the design, not built yet |
| Received | Hardware on hand, not configured yet |
| Built | Installed and configured |
| Verified | Built and proven by the validation checklist |
| Stretch | Optional, not part of the rock |

## Physical assets

| Asset | Role | Make / model | Specs | VLAN | IP (planned) | OS / firmware | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| DPE-HV01 | Hypervisor host | Decommissioned server (recorded in SV1) | Recorded in SV1. The planned VMs need 40 GB RAM (44 GB with DPE-DC02), plus memory for the host itself | 10 MGMT | 10.10.10.10 | Windows Server 2025 eval + Hyper-V (planned) | Received |
| DPE-HV01-BMC | Out-of-band management | Built into DPE-HV01 | None | 10 MGMT | 10.10.10.11 | Recorded in SV1 | Planned |
| DPE-SW01 | Managed switch | TP-Link Omada SG2008P, HW v3.36 | 8x 1 GbE (4 PoE+, 62 W), 802.1Q, HTTPS + SSH | 10 MGMT | 10.10.10.2 | Firmware 3.30.6 Build 20260509 | Built (D2) |
| DPE-AP01 | Wi-Fi access point | TP-Link Omada EAP225 | AC1350 dual band, PoE powered (802.3af), one Wi-Fi network each for VLANs 30, 40 and 99 | 10 MGMT | 10.10.10.3 | Recorded when installed | Stretch |
| DPE-PRN01 | Staff printer | My own HP printer, model recorded when added | Wi-Fi only (`DPE-PRINT`) | 40 PRINT/VOIP | 10.10.40.52 (DHCP reservation) | Recorded when installed | Stretch |
| DPE-USB01 | Offline backup copy | WD Elements 2 TB portable | 2 TB, USB 3.0 | None | None | None | Received |
| Desktop-76 | Admin PC and interim Hyper-V host until MG1 (named exception, see below) | My own desktop PC | 32 GB RAM | 10 MGMT | 10.10.10.49 | Windows 11 + Hyper-V (`vSwitch-LAB` on switch port 8 since S2) | Built |
| DPE-PC01 | Spare physical workstation | Recorded when added | Recorded when added | 30 USERS | DHCP | Windows 11 | Stretch |

## Virtual machines (on DPE-HV01)

Until MG1, the VMs built early (S2–S9) run on Desktop-76 with the same names, VLAN IDs and addresses, then move to DPE-HV01 ([ADR-004](../01-design/adr/adr-004-interim-host.md)). FS01, NAS01 and BKP01 are built directly on DPE-HV01.

| Asset | Role | vCPU / RAM / disk | VLAN | IP (planned) | OS | Status |
| --- | --- | --- | --- | --- | --- | --- |
| DPE-FW01 | Firewall and router (OPNsense), DHCP relay | 2 / 4 GB / 20 GB | Trunk | 10.10.x.1 on each VLAN | OPNsense 26.7.11p3 (built in S3 on Desktop-76, 42 rules added in S4) | Built (S3, S4) |
| DPE-DC01 | Domain controller, DNS (DHCP added in S7) | 2 / 4 GB / 60 GB | 20 SERVERS | 10.10.20.10 | Windows Server 2025 Standard eval, build 26100.34034 (on Desktop-76) | Built (S5) |
| DPE-DC02 | Second domain controller | 2 / 4 GB / 60 GB | 20 SERVERS | 10.10.20.11 | Windows Server 2025 eval | Stretch |
| DPE-FS01 | File server (department network drives) | 2 / 4 GB / 60 GB OS + 100 GB data | 20 SERVERS | 10.10.20.20 | Windows Server 2025 eval | Planned |
| DPE-NAS01 | Backup repository (TrueNAS) | 2 / 8 GB / 32 GB boot + 200 GB data | 20 SERVERS | 10.10.20.30 | TrueNAS | Planned |
| DPE-BKP01 | Backup server (Veeam B&R Community Edition) | 2 / 8 GB / 80 GB | 20 SERVERS | 10.10.20.40 | Windows Server 2025 eval | Planned |
| DPE-ADM01 | Admin workstation, the only machine allowed to RDP to servers | 2 / 4 GB / 64 GB | 10 MGMT | 10.10.10.50 (DHCP reservation) | Windows 11 Enterprise eval | Planned |
| DPE-WS01 | User workstation | 2 / 4 GB / 64 GB | 30 USERS | DHCP (.100–.199) | Windows 11 Enterprise eval | Planned |
| DPE-WS02 | User workstation | 2 / 4 GB / 64 GB | 30 USERS | DHCP (.100–.199) | Windows 11 Enterprise eval | Planned |
| DPE-TEST01 | Temporary firewall test VM, powered off between tests (S4, S5, MG1, S11) | 2 / 4 GB / 40 GB | 10, 20, 30, 40 or 99, set by the test script | 10.10.x.250 on the VLAN being tested | Windows Server 2025 eval (Core) | Built (S4) |

!!! note "Named exception: Desktop-76"
    Desktop-76 is my own PC, not a Desert Peak Engineering asset, so it keeps its own name instead of a `DPE-<ROLE><NN>` name. It sits on VLAN 10 at `10.10.10.49`, the last address of the `.10–.49` infrastructure block, because during the interim build it *is* infrastructure: it hosts the lab VMs. After MG1 it stays only as the admin PC on switch port 5. See the [IP Plan](../01-design/ip-plan.md#named-exception-desktop-76).

!!! warning "Known risk: backup repository on the same host"
    DPE-NAS01 runs on the same physical host it protects. If DPE-HV01 fails, the primary backups go with it; only the DPE-USB01 copy survives. A production deployment puts the repository on separate NAS hardware and adds an offsite or cloud copy. See the backup design (W2).

## Not recorded here

Serial numbers, service tags, asset tags and MAC addresses are never published. They live in private records only.
