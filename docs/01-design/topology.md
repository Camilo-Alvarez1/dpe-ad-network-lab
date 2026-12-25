# Network Topology

> **Session:** D1 · **Date:** Dec 12, 2026 (updated Dec 19: switch label, port 1–2 cabling, interim host; updated Dec 23: Wi-Fi design; updated Dec 24: legend) · **Status:** Complete (design; built in D2, S1–S3)

## Summary

These two diagrams show how Desert Peak Engineering's network is wired and how it is divided. The physical diagram shows every cable and switch port; the logical diagram shows the five VLANs, their subnets and which system lives where. Both use the same VLAN colors, which every diagram on this site follows.

Related ADR: [ADR-002: VLAN and IP addressing design](adr/adr-002-vlan-ip-design.md) · [ADR-005: Wi-Fi by VLAN](adr/adr-005-wifi-by-vlan.md) · Addressing detail: [IP Plan](ip-plan.md)

## VLAN color legend

| VLAN | Name | Color |
| --- | --- | --- |
| 10 | MGMT | Purple |
| 20 | SERVERS | Blue |
| 30 | USERS | Green |
| 40 | PRINT/VOIP | Orange |
| 99 | GUEST | Gray |
| Trunk | Tagged VLANs 10, 20, 30, 40, 99 | Navy (thick line) |
| WAN | Home LAN, untrusted | Terracotta |
| Wi-Fi | Wireless link, in its VLAN color | Dotted line |

Solid shapes are part of the final design, whether or not they are built yet; the [Inventory](../00-project/inventory.md) shows what is built today. Dashed shapes are future, stretch or interim devices, and equipment that is only plugged in when needed. Select a diagram to open it full size in a new tab.

!!! note "Interim host"
    These diagrams show the final design on DPE-HV01. Until MG1, the lab VMs run on Desktop-76 instead: its Ethernet moves to trunk port 8, it hosts `vSwitch-LAB`, and DPE-FW01's WAN uses the Hyper-V Default Switch. See [ADR-004](adr/adr-004-interim-host.md). The interim layout is drawn on [Virtual Switching](../02-network/virtual-switching.md).

!!! note "Wi-Fi is designed, not built"
    DPE-AP01, DPE-PRN01 and the three Wi-Fi networks are a stretch goal, outside the rock. The diagrams show them dashed. Until they are set up, switch port 2 stays an access port on VLAN 40, as built in D2.

## Physical topology

[![Physical topology: home router to DPE-HV01 NIC 2 for the firewall WAN; DPE-HV01 NIC 1 trunked to DPE-SW01 port 8; BMC on port 6; access ports for a phone, test laptop, guest device and the admin PC; planned access point DPE-AP01 on port 2 with a printer, staff laptop and guest phone on Wi-Fi](../assets/diagrams/physical-topology.drawio.svg)](../assets/diagrams/physical-topology.drawio.svg){ target="_blank" }

| Link | From | To | Carries |
| --- | --- | --- | --- |
| WAN | Home router | DPE-HV01 NIC 2 | DPE-FW01 WAN only (own Hyper-V switch) |
| Trunk | DPE-HV01 NIC 1 | DPE-SW01 port 8 | VLANs 10, 20, 30, 40, 99, all tagged |
| BMC | DPE-HV01 BMC | DPE-SW01 port 6 | VLAN 10 |
| Access | DPE-SW01 ports 1, 3, 4 and 5 | Endpoints | One VLAN each (port plan on the [IP Plan](ip-plan.md)) |
| Access point (stretch) | DPE-SW01 port 2 | DPE-AP01 | VLAN 10 untagged for management; VLANs 30, 40 and 99 tagged, one per Wi-Fi network; PoE power |
| Wi-Fi (stretch) | DPE-AP01 | Printer, staff laptops, guest phones | `DPE-PRINT` (VLAN 40), `DPE-STAFF` (VLAN 30), `DPE-GUEST` (VLAN 99) |
| USB | DPE-HV01 USB 3.0 | DPE-USB01 | Backup copy jobs only; unplugged between jobs |

## Logical network

[![Logical network: DPE-FW01 routes between five VLANs (10 MGMT, 20 SERVERS, 30 USERS, 40 PRINT/VOIP, 99 GUEST), each 10.10.VLAN.0/24 with gateway .1, showing each system and its address, plus Desktop-76 as the interim host and the planned access point, printer and Wi-Fi networks](../assets/diagrams/logical-network.drawio.svg)](../assets/diagrams/logical-network.drawio.svg){ target="_blank" }

## Design decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Diagram tool | draw.io, saved as `.drawio.svg` | Renders on the site and stays editable: the file carries its own diagram source |
| One legend | Same VLAN colors in every diagram | A reader learns the colors once |
| Wi-Fi (stretch) | One access point on a trunk port, one Wi-Fi network per VLAN | Wireless devices meet the same firewall rules as wired ones ([ADR-005](adr/adr-005-wifi-by-vlan.md)) |
| WAN path | Separate server NIC, not through the switch | Home traffic never touches lab hardware |

## Configuration

1. Built both diagrams in draw.io desktop (32.8.0) from the approved IP plan. The screenshot is from Dec 12, before the interim host and the Wi-Fi design were added; the diagrams above are current.

    ![Logical network diagram in draw.io on Dec 12, 2026](../assets/img/d1-logical-network-drawio.png)

2. Exported each with **File → Export as → SVG**, zoom 100%, border 10, *Include a copy of my diagram* on, transparent background off, into `docs/assets/diagrams/`.

## Validation

| Test | Method | Expected | Actual |
| --- | --- | --- | --- |
| Home LAN does not overlap the lab | `Get-NetIPConfiguration` and `Get-NetRoute` on the admin PC | Home subnet outside `10.10.0.0/16`, no `10.x` routes | `192.168.0.0/24`, no `10.x` routes |
| Diagrams render on the site | Open this page on GitHub Pages | Both diagrams visible | Checked after publish |
| Diagrams stay editable | Open the `.drawio.svg` in draw.io | Opens as an editable diagram | Checked after export |

![Home subnet check: 192.168.0.0/24 with gateway 192.168.0.1 and no routes into 10.x.x.x](../assets/img/d1-home-subnet-check.png)

*Taken on Dec 12, before the cleanup below: the default route still ran through the old `vEthernet (LabSwitch)` adapter bridged to Wi-Fi. The subnet and the absence of `10.x` routes are what this check proves; the old switch was removed right after.*

## Troubleshooting / lessons learned

- The admin PC still had an external Hyper-V switch from an earlier lab, bridged onto its Wi-Fi adapter, plus three old VMs. They were removed before the design so nothing from an old lab could collide with the new one.
- The first diagram draft routed cables through ports and labels. Lining each host NIC up directly above its switch port gives straight, readable cable runs.
- A site review found the port 1 and port 2 cables sharing one horizontal run, so it was unclear which device used which port. Each now turns at its own height (Dec 19).

## References

- [draw.io: export diagrams as editable SVG](https://www.drawio.com/doc/faq/export-to-svg)
- [Plan for Hyper-V networking in Windows Server (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/plan/plan-hyper-v-networking-in-windows-server)
