# IP Plan

> **Session:** D1 · **Date:** Dec 12, 2026 (updated Dec 19 for the interim host, Dec 23 for the Wi-Fi design and Dec 24 for the port plan) · **Status:** Complete (design; built in D2, S2–S7)

## Summary

Desert Peak Engineering's network is split into five VLANs so servers, staff PCs, phones and printers, admin tools and guests each sit in their own subnet behind DPE-FW01. Every subnet follows the same pattern (`10.10.<VLAN ID>.0/24`, gateway `.1`, the same address blocks), so any technician can read a device's VLAN and role from its IP address. The design meets requirements R-07, R-08 and R-09 in the [Company Brief](company-brief.md).

Related ADRs: [ADR-002: VLAN and IP addressing design](adr/adr-002-vlan-ip-design.md) · [ADR-005: Wi-Fi by VLAN](adr/adr-005-wifi-by-vlan.md)

## Design decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Address space | `10.10.0.0/16`, one `/24` per VLAN, third octet = VLAN ID | Readable at a glance; room for 254 hosts per VLAN against about 25 staff |
| Gateway | DPE-FW01 at `.1` on every VLAN | One router for all inter-VLAN traffic, so every flow passes the firewall rules |
| Address layout | Same blocks in every subnet (table below) | Role of a device is obvious from its last octet |
| DHCP | DPE-DC01 serves VLANs 10, 30 and 40 through the OPNsense relay; DPE-FW01 serves VLAN 99 itself | Guests never need to reach the domain controller |
| Static addresses | Servers and network gear only; workstations use DHCP or reservations | Fewer manual settings to drift |
| Home network | `192.168.0.0/24` (checked Dec 12, 2026); no overlap with `10.10.0.0/16` | Overlap would break routing and the isolation rule |
| Firewall WAN | Its own server NIC cabled to the home router; WAN address by DHCP from the home router | Home traffic never touches the lab switch |

## VLANs and subnets

| VLAN | Name | Subnet | Gateway | DHCP served by | Who lives here |
| --- | --- | --- | --- | --- | --- |
| 10 | MGMT | 10.10.10.0/24 | 10.10.10.1 | DPE-DC01 (relay) | DPE-HV01 host and BMC, DPE-SW01, DPE-ADM01, Desktop-76 (admin PC, interim host), DPE-AP01 (stretch) |
| 20 | SERVERS | 10.10.20.0/24 | 10.10.20.1 | None (all static) | DPE-DC01, DPE-FS01, DPE-NAS01, DPE-BKP01 (DPE-DC02 stretch) |
| 30 | USERS | 10.10.30.0/24 | 10.10.30.1 | DPE-DC01 (relay) | DPE-WS01, DPE-WS02, staff PCs (DPE-PC01 and Wi-Fi laptops stretch) |
| 40 | PRINT/VOIP | 10.10.40.0/24 | 10.10.40.1 | DPE-DC01 (relay) | Plotter, multifunction copier, PoE desk phones, DPE-PRN01 (stretch) |
| 99 | GUEST | 10.10.99.0/24 | 10.10.99.1 | DPE-FW01 | Visitor devices, internet only |

!!! note "VLAN 1"
    VLAN 1 (the switch default) carries no traffic. Its only member is port 7, which is shut down. Ports 1 to 6 are enabled in their own VLANs, even while nothing is plugged in, and the trunk carries only tagged VLANs 10, 20, 30, 40 and 99 (configured in D2).

## Address layout (every subnet)

| Range | Use | Example |
| --- | --- | --- |
| .1 | Gateway (DPE-FW01) | 10.10.30.1 |
| .2 – .9 | Network gear (switch, access points) | DPE-SW01 10.10.10.2 |
| .10 – .49 | Static servers and infrastructure | DPE-DC01 10.10.20.10 |
| .50 – .99 | DHCP reservations (fixed devices) | DPE-ADM01 10.10.10.50 |
| .100 – .199 | DHCP pool | DPE-WS01 |
| .200 – .254 | Spare (future growth, test devices) | DPE-TEST01 10.10.30.250 |

## Address assignments

| Device | VLAN | IP | Type | Notes |
| --- | --- | --- | --- | --- |
| DPE-FW01 | All | 10.10.x.1 | Static | One VLAN interface per subnet on the trunk |
| DPE-SW01 | 10 | 10.10.10.2 | Static | Switch management (D2) |
| DPE-AP01 | 10 | 10.10.10.3 | Static | Access point management (stretch goal) |
| DPE-HV01 | 10 | 10.10.10.10 | Static | Hyper-V host management (S1) |
| DPE-HV01-BMC | 10 | 10.10.10.11 | Static | Out-of-band console (SV1/SV3) |
| Desktop-76 | 10 | 10.10.10.49 | Static | Admin PC; interim Hyper-V host until MG1 (named exception below) |
| DPE-ADM01 | 10 | 10.10.10.50 | Reservation | Admin workstation (S9) |
| DPE-DC01 | 20 | 10.10.20.10 | Static | AD DS and DNS (S5), DHCP (S7) |
| DPE-DC02 | 20 | 10.10.20.11 | Static | Stretch goal |
| DPE-FS01 | 20 | 10.10.20.20 | Static | File server (W1) |
| DPE-NAS01 | 20 | 10.10.20.30 | Static | TrueNAS backup repository (W2) |
| DPE-BKP01 | 20 | 10.10.20.40 | Static | Veeam B&R Community Edition (W2) |
| DPE-WS01 | 30 | DHCP pool | Dynamic | User workstation (S9) |
| DPE-WS02 | 30 | DHCP pool | Dynamic | User workstation (S9) |
| Plotter | 40 | 10.10.40.50 | Reservation | Future physical device; address held |
| Copier | 40 | 10.10.40.51 | Reservation | Future physical device; address held |
| DPE-PRN01 | 40 | 10.10.40.52 | Reservation | HP printer, Wi-Fi only (stretch goal) |
| DPE-TEST01 | 10, 20, 30, 40 or 99 | 10.10.x.250 | Static | Temporary test VM; its VLAN is set by the test script (S4) |
| DPE-FW01 WAN | Home LAN after MG1 | DHCP from home router | Dynamic | Until MG1 it gets a 172.18.x.x address from the Hyper-V Default Switch on Desktop-76 |

## Named exception: Desktop-76

Desktop-76 is my own PC. It is the admin PC that configured DPE-SW01 in D2, and until MG1 it is also the interim Hyper-V host for the lab VMs ([ADR-004](adr/adr-004-interim-host.md)).

| Rule | Exception | Why it is acceptable |
| --- | --- | --- |
| Names follow `DPE-<ROLE><NN>` | Keeps its own name, Desktop-76 | It is not a Desert Peak Engineering asset and leaves the lab design after MG1; renaming a personal PC adds risk for no benefit |
| `.10–.49` is for static servers and infrastructure | `10.10.10.49` | While it hosts the lab VMs it is infrastructure. It uses the last address of the block, so nothing planned collides with it |

During the interim build its Ethernet moves from port 5 to trunk port 8, and its host adapter is tagged VLAN 10 on `vSwitch-LAB`. In MG1 it goes back to port 5 and DPE-HV01 takes port 8.

## DHCP scopes (built in S7)

| Scope | Pool | Lease | 003 Router | 006 DNS | 015 Domain |
| --- | --- | --- | --- | --- | --- |
| MGMT 10 | 10.10.10.100 – .199 | 8 days | 10.10.10.1 | 10.10.20.10 | ad.desertpeakeng.com |
| USERS 30 | 10.10.30.100 – .199 | 8 days | 10.10.30.1 | 10.10.20.10 | ad.desertpeakeng.com |
| PRINT/VOIP 40 | 10.10.40.100 – .199 | 8 days | 10.10.40.1 | 10.10.20.10 | ad.desertpeakeng.com |
| GUEST 99 (on DPE-FW01) | 10.10.99.100 – .199 | 4 hours | 10.10.99.1 | 10.10.99.1 (OPNsense Unbound) | None |

DNS option 006 adds 10.10.20.11 if the DPE-DC02 stretch goal is built. Guest DNS resolves public names only and never queries DPE-DC01.

## Wi-Fi networks (stretch goal, not built yet)

DPE-AP01 broadcasts three Wi-Fi networks and tags each one with its VLAN, so wireless devices use the same subnets, DHCP scopes and firewall rules as wired ones. There is no Wi-Fi network for MGMT or SERVERS. The reasons are in [ADR-005](adr/adr-005-wifi-by-vlan.md).

| Wi-Fi name | VLAN | Who uses it | Address |
| --- | --- | --- | --- |
| `DPE-STAFF` | 30 USERS | Staff laptops | DHCP pool, 10.10.30.100 – .199 |
| `DPE-PRINT` | 40 PRINT/VOIP | DPE-PRN01 | Reservation, 10.10.40.52 |
| `DPE-GUEST` | 99 GUEST | Visitor phones and laptops | DHCP pool, 10.10.99.100 – .199 |

Wi-Fi devices need the DHCP scopes, so this is built after S7.

## Switch port plan (DPE-SW01, TP-Link Omada SG2008P, configured in D2)

| Port | PoE+ | Mode | VLAN | Connected today |
| --- | --- | --- | --- | --- |
| 1 | Yes | Access | 40 | Nothing |
| 2 | Yes | Access | 40 | Nothing |
| 3 | Yes | Access | 30 | Nothing |
| 4 | Yes | Access | 99 | Nothing |
| 5 | No | Access | 10 | Nothing |
| 6 | No | Access | 10 | Nothing |
| 7 | No | Shut down | 1 | Nothing |
| 8 | No | Trunk (tagged) | 10, 20, 30, 40, 99 | Desktop-76 (interim host) |

What each port is for:

| Port | Planned | When |
| --- | --- | --- |
| 1 | Desk phone | Future |
| 2 | Trunk to DPE-AP01: VLAN 10 untagged (PVID 10), VLANs 30, 40 and 99 tagged | Stretch goal, after S7 |
| 3 | Test laptop or DPE-PC01 | S7 tests; DPE-PC01 is a stretch goal |
| 4 | Guest test device | S7 tests |
| 5 | Desktop-76 as the admin PC | MG1 |
| 6 | DPE-HV01 BMC | SV1 |
| 7 | Untagged member of a parking VLAN (999, no IP interface, not on the trunk), still shut down until a plotter or copier exists | S11 |
| 8 | DPE-HV01 NIC 1 | MG1 |

VLAN 20 is left off port 2 because no Wi-Fi network uses it.

DPE-HV01 NIC 2 connects directly to the home router for DPE-FW01's WAN and does not pass through DPE-SW01.

## Diagrams

See [Network Topology](topology.md) for the physical and logical diagrams.

## Open items

| Item | Closes in |
| --- | --- |
| Which server NICs become NIC 1 (trunk) and NIC 2 (WAN) | SV1 (hardware inventory) |
| DPE-FW01 WAN address on the home LAN | MG1 |

Closed: how the admin PC reaches VLAN 10 for management. It stays a member of VLAN 10 (access port 5, and port 8 during the interim build) with no WAN-to-LAN firewall rule; decided in D4 on the [Firewall Traffic Matrix](../02-network/firewall-matrix.md#design-decisions).

## References

- [IEEE 802.1Q VLAN tagging overview (Microsoft Learn: Hyper-V VLANs)](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/plan/plan-hyper-v-networking-in-windows-server)
- [RFC 1918: Address Allocation for Private Internets](https://www.rfc-editor.org/rfc/rfc1918)
- [OPNsense documentation: VLANs](https://docs.opnsense.org/manual/other-interfaces.html)
- [DHCP options (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/networking/technologies/dhcp/dhcp-top)
