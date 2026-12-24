# ADR-005: Wi-Fi by VLAN

> **Status:** Accepted (stretch goal, not built yet) · **Date:** Dec 23, 2026 · **Session:** Dec 23 design addition · **Owner:** Camilo Alvarez

## Context

The design covers wired devices only. VLANs 40 (PRINT/VOIP) and 99 (GUEST) have rules and tests but no real devices of their own, so requirements R-07 and R-08 in the [Company Brief](../company-brief.md) are proven only with a test VM or a cabled laptop. Facts:

- The printer available for the lab, DPE-PRN01, connects by Wi-Fi only. It can't use a switch port.
- Visitors bring phones and laptops, which expect Wi-Fi.
- DPE-SW01 has PoE+ on ports 1–4, and port 2 has nothing connected.
- The [IP Plan](../ip-plan.md) already keeps `.2–.9` for network gear, and [ADR-002](adr-002-vlan-ip-design.md) names VLAN 30 for staff Wi-Fi and VLAN 99 for guest Wi-Fi in production.

This is a stretch goal. The rock is done or not done without it.

## Options considered

| Option | Pros | Cons |
| --- | --- | --- |
| No Wi-Fi; test with VMs and cabled devices | Nothing to buy or configure | The printer can't join the lab; guest access is never shown on a real phone |
| Use the home router's Wi-Fi | No new hardware | Puts lab devices on the home network, which breaks the isolation rule |
| One access point per VLAN on access ports | No tagging to configure | Three devices and three ports for a job one device can do |
| **One access point on a trunk port, one Wi-Fi network per VLAN** | One cable, one device; each Wi-Fi network lands in its own VLAN and meets the existing firewall rules | Port 2 becomes a second trunk; a wrong VLAN ID puts devices on the wrong network |

## Decision

Desert Peak Engineering uses one TP-Link Omada EAP225 access point, **DPE-AP01**, on DPE-SW01 port 2. It broadcasts three Wi-Fi networks:

| Wi-Fi name | VLAN | What it allows |
| --- | --- | --- |
| `DPE-STAFF` | 30 USERS | The same access as a wired staff PC: domain controller, file server, printing, web |
| `DPE-PRINT` | 40 PRINT/VOIP | The printer on its own network |
| `DPE-GUEST` | 99 GUEST | The internet and nothing else |

| Setting | Choice | Why |
| --- | --- | --- |
| Management | `10.10.10.3`, static, VLAN 10 untagged on port 2 | Sits with the other network gear; the access point can be reached before any VLAN is set on it |
| Tagged VLANs on port 2 | 30, 40 and 99 only | VLAN 20 has no Wi-Fi network, so the port doesn't carry it |
| MGMT Wi-Fi | None | Anyone in radio range with the password would be on the admin network. Admin work stays on wired devices (R-09) |
| Security | WPA2-Personal, a different password for each network, kept in Bitwarden | The guest password can be shared without giving away the other two |
| Guest isolation | DPE-FW01 rules; the access point's *Guest Network* option stays off until tested | That option blocks every private address, which may include the guest DNS server at `10.10.99.1` |
| Management method | The access point's own web page (standalone mode) | One access point doesn't justify running a controller |
| Firewall | No new rules | The [traffic matrix](../../02-network/firewall-matrix.md#wi-fi-and-the-printer-stretch-goal) already covers every flow |

## Consequences

- **Positive:** VLANs 40 and 99 get real devices; one access point can show three levels of access; no firewall change is needed.
- **Negative / trade-offs:**
    - A Wi-Fi network left without a VLAN ID would land in VLAN 10 MGMT, because that is the untagged VLAN on port 2. Every Wi-Fi network must have an ID, and WF-04, WF-06 and WF-09 check it.
    - Everyone on `DPE-STAFF` shares one password, so a departing employee means changing it.
    - Guests on the same Wi-Fi network may be able to reach each other, because the firewall doesn't see traffic inside a VLAN.
    - Wi-Fi depends on DPE-FW01 and DPE-DC01 running.
- **Setup rule:** the access point ships with an open Wi-Fi network. It is configured over a direct cable, and connects to port 2 only after the factory networks are replaced.
- **Follow-up (after S7):** change port 2 on DPE-SW01 and publish a new scrubbed config, set up DPE-AP01, reserve `10.10.40.52` for the printer, run WF-01 to WF-09 in the [Test Plan](../../05-operations/test-plan.md#stretch-goal-wi-fi-and-printing-not-part-of-the-rock), and update the port map and SW-01's expected result.

## Production note

A real office would sign staff in to Wi-Fi with their own domain accounts (WPA2-Enterprise with 802.1X and RADIUS), so disabling an account also ends its Wi-Fi access. It would also place access points from a site survey and manage them from one controller. The lab uses shared passwords because 802.1X is a separate stretch goal.

## References

- [EAP225 datasheet (TP-Link)](https://static.tp-link.com/upload/product-overview/2026/202603/20260305/Datasheet_EAP225%204.20.pdf)
- [Omada Access Points user guide: wireless VLAN and management VLAN (TP-Link)](https://static.tp-link.com/2018/201812/20181229/1910012495-Omada%20Access%20Points_UG.pdf)
- [Set up an Omada access point in standalone mode](https://support.omadanetworks.com/ae/document/112424/)
- [Access control and the Guest Network option (Omada)](https://support.omadanetworks.com/uz/document/12928/)
