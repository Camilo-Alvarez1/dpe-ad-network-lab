# ADR-001: Hypervisor Platform

> **Status:** Proposed · **Date:** Dec 19, 2026 · **Session:** SV1 (accepted after the hardware check) · **Owner:** Camilo Alvarez

!!! note "Why this ADR is still Proposed"
    The choice is made, but it depends on hardware that has not been checked yet. SV1 confirms the server's CPU supports hardware virtualization and that its NICs and RAID controller have Windows Server 2025 drivers. If they do, this ADR moves to **Accepted** with the hardware facts added; if not, a new ADR records what changes.

## Context

Desert Peak Engineering's servers, firewall and workstations all run as VMs on one host, DPE-HV01. The hypervisor has to:

- run on a decommissioned server with no budget for licenses;
- support VLAN tagging per VM adapter and a trunk to the firewall VM (R-07);
- let Veeam Backup & Replication Community Edition take VM-level backups (R-12, R-13);
- be scriptable with PowerShell, like the rest of the build.

## Options considered

| Option | Pros | Cons |
| --- | --- | --- |
| **Hyper-V on Windows Server 2025 (evaluation)** | Free for 180 days, which covers the project; PowerShell-native; Veeam CE backs it up fully; VLAN IDs and trunk mode per adapter | Evaluation license expires; the MSP's clients mostly run VMware ESXi |
| Free VMware ESXi 8 | Matches what the MSP's clients run | The free edition disables the vSphere Storage APIs Veeam needs, so VM-level backups would not work |
| Proxmox VE | Free, capable, good web UI | No Veeam CE parity for this project; further from the Windows-centric client base |

## Decision

Desert Peak Engineering's lab uses **Hyper-V on Windows Server 2025 (evaluation)** as the hypervisor on DPE-HV01, with external virtual switches `vSwitch-LAB` (trunk NIC) and `vSwitch-WAN` (firewall WAN NIC).

## Consequences

- **Positive:** Veeam can back up any VM at the host level (the design protects DC01, FS01 and ADM01); the whole host can be built and checked with PowerShell; the same switch names work on the interim host ([ADR-004](adr-004-interim-host.md)).
- **Negative / trade-offs:** the evaluation license expires after 180 days, so the lab is a project build, not a permanent one. Experience on ESXi, which the MSP's clients use, is not gained here; ESXi could be a future rock.
- **Follow-up:** confirm virtualization support and drivers in SV1; install the host in S1.

## Production note

A real client would license Windows Server Datacenter (or Standard for up to two VMs per license) or run vSphere with a paid edition that exposes the backup APIs, and would put the backup repository on separate hardware.

## References

- [Plan for Hyper-V networking in Windows Server (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/plan/plan-hyper-v-networking-in-windows-server)
- [Windows Server 2025 evaluation (Microsoft Evaluation Center)](https://www.microsoft.com/en-us/evalcenter/download-windows-server-2025)
- [Veeam Backup & Replication Community Edition](https://www.veeam.com/products/free/backup-recovery.html)
- [Veeam Backup & Replication: Hyper-V ports](https://helpcenter.veeam.com/docs/backup/hyperv/used_ports.html)
