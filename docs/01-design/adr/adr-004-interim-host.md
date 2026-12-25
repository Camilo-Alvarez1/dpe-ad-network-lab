# ADR-004: Interim Hyper-V Host While the Server Is Late

> **Status:** Accepted · **Date:** Dec 19, 2026 · **Session:** Dec 19 plan change (built from S2, moved in MG1) · **Owner:** Camilo Alvarez

## Context

The decommissioned server that becomes DPE-HV01 had not arrived by Dec 19, 2026. Server prep (SV1–SV3) must be done by Jan 3, and the heaviest build week (Jan 18–24) leaves no slack if every January session waits for the server. Facts:

- My own desktop PC, **Desktop-76**, already runs Hyper-V on Windows 11 and has 32 GB of RAM: enough for DPE-FW01, DPE-DC01 and the workstation VMs.
- It is already cabled to DPE-SW01 and has a static address on VLAN 10 (`10.10.10.49`) from the switch build in D2.
- Switch port 8 is already configured as the trunk (tagged 10, 20, 30, 40, 99).

## Options considered

| Option | Pros | Cons |
| --- | --- | --- |
| Wait for the server | Builds once, on the final host | Every January session slips with the server; the rock is at risk |
| **Build on Desktop-76 now, move the VMs in a migration session (MG1)** | S2–S9 can start in December; tests the real trunk early; adds a real host migration with a runbook | An extra session; a domain controller must be moved carefully |
| Rebuild everything on DPE-HV01 later | No migration risk | Builds twice; nothing reusable |

## Decision

Desert Peak Engineering's lab VMs are built first on **Desktop-76** as an interim Hyper-V host, using the final names, VLAN IDs and addresses, and moved to DPE-HV01 in a new session, **MG1**, by **cold export and import**.

| Item | Interim (Desktop-76) | Final (DPE-HV01) |
| --- | --- | --- |
| Uplink | Desktop-76 Ethernet moves from port 5 to trunk port 8 | HV01 NIC 1 on port 8; Desktop-76 back to port 5 |
| Lab switch | External `vSwitch-LAB`, host adapter tagged VLAN 10 at `10.10.10.49` | `vSwitch-LAB` on NIC 1, host at `10.10.10.10` |
| Firewall WAN | Hyper-V Default Switch (NAT through Desktop-76's Wi-Fi) | `vSwitch-WAN` on NIC 2, cabled to the home router |
| VMs built here | FW01, DC01, WS01, WS02, ADM01 (S2–S9) | All VMs; FS01, NAS01 and BKP01 are built only on HV01 |

Why a cold move: Windows 11 Hyper-V does not support Live Migration, and moving a shut-down domain controller avoids any chance of two copies running at once (USN rollback). The same `vSwitch-LAB` name on both hosts means imported VMs reconnect on their own; only DPE-FW01's WAN has to be remapped.

Desktop-76 keeps its own name and address as a documented exception to the naming and addressing rules: see the [IP Plan](../ip-plan.md#named-exception-desktop-76).

## Consequences

- **Positive:** the build starts weeks earlier; the trunk and VLAN tagging are tested before the server arrives; the portfolio gains a realistic host migration with timed downtime.
- **Negative / trade-offs:** one extra session; while interim, Desktop-76 is dual-homed (home Wi-Fi and lab VLAN 10) and the firewall WAN is double-NATed. Windows does not route between its adapters, and the firewall rules still block the home subnet.
- **Follow-up:** MG1 checks VM configuration versions on both hosts (`Get-VMHostSupportedVersion`), exports, imports with `Import-VM -Copy`, remaps FW01's WAN to `vSwitch-WAN`, re-runs the firewall, DNS and AD tests (MG-01 to MG-04 in the [Test Plan](../../05-operations/test-plan.md#migration-dod-1)), deletes the old copies and records the downtime in a runbook.

## Production note

An MSP replacing a client's host would do the same cold move inside a maintenance window, or use Live Migration or Veeam replication between two servers when both run Windows Server.

## References

- [Export and import virtual machines (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/deploy/export-and-import-virtual-machines)
- [Virtualizing domain controllers with Hyper-V (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/get-started/virtual-dc/virtualized-domain-controllers-hyper-v)
- [Upgrade virtual machine version in Hyper-V (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/deploy/upgrade-virtual-machine-version-in-hyper-v-on-windows-or-windows-server)
