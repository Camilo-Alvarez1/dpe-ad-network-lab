# ADR-002: VLAN and IP Addressing Design

> **Status:** Accepted · **Date:** Dec 12, 2026 · **Session:** D1 · **Owner:** Camilo Alvarez

## Context

Desert Peak Engineering runs servers, staff PCs, PoE desk phones, a plotter and copier, admin tools and visitor devices on one flat workgroup network today. The [Company Brief](../company-brief.md) requires these to be separated, with guests limited to the internet (R-07), print and voice on their own network (R-08), and admin work limited to one locked-down machine (R-09). The lab also sits inside a home network (`192.168.0.0/24`) that it must never overlap or reach.

Constraints: one office, about 25 staff, one hypervisor host, one 8-port managed switch (DPE-SW01), and one virtual firewall (DPE-FW01).

## Options considered

| Option | Pros | Cons |
| --- | --- | --- |
| Flat network, one subnet | Simplest; no routing or tagging | Meets none of R-07 to R-09; any infected PC can reach servers, phones and admin tools |
| Three VLANs (servers, users, guest) | Fewer interfaces and rules | Phones and printers share the user VLAN; admin tools share the server VLAN, weakening R-09 |
| **Five VLANs: MGMT, SERVERS, USERS, PRINT/VOIP, GUEST** | Each trust level isolated; matches common MSP small-office design; every flow between groups crosses the firewall | More VLAN interfaces, DHCP scopes and rules to maintain |
| Per-department VLANs (Engineering, Admin, Accounting) | Department isolation at the network layer | Departments share servers anyway; file access is already controlled by AD groups (AGDLP), so this adds rules without adding protection |

Addressing options:

| Option | Pros | Cons |
| --- | --- | --- |
| **`10.10.<VLAN>.0/24`, gateway `.1`** | Third octet matches the VLAN ID; easy to read and troubleshoot; no overlap with the home `192.168.0.0/24` | Wastes address space (irrelevant at this size) |
| `192.168.<n>.0/24` | Familiar | Collides with the most common home and consumer router ranges |
| `172.16.0.0/12` subnets | Rarely used at home | VLAN ID does not map cleanly to the address |

## Decision

Desert Peak Engineering uses five VLANs, each with one `/24` subnet numbered after its VLAN ID:

| VLAN | Name | Subnet |
| --- | --- | --- |
| 10 | MGMT | 10.10.10.0/24 |
| 20 | SERVERS | 10.10.20.0/24 |
| 30 | USERS | 10.10.30.0/24 |
| 40 | PRINT/VOIP | 10.10.40.0/24 |
| 99 | GUEST | 10.10.99.0/24 |

DPE-FW01 is the gateway (`.1`) on every VLAN and routes all traffic between them. Every subnet uses the same address blocks: `.2–.9` network gear, `.10–.49` static servers, `.50–.99` DHCP reservations, `.100–.199` DHCP pool, `.200–.254` spare. DPE-DC01 serves DHCP for VLANs 10, 30 and 40 through the OPNsense relay; DPE-FW01 serves VLAN 99 itself so guests never reach the domain controller. VLAN 1 carries no traffic. DPE-FW01's WAN uses its own server NIC cabled directly to the home router. The full plan is on the [IP Plan](../ip-plan.md) page.

## Consequences

- **Positive:** every flow between trust levels passes a firewall rule; a device's VLAN and role are readable from its IP; guest isolation needs no exception for DHCP or DNS; home traffic never touches the lab switch.
- **Negative / trade-offs:** five VLAN interfaces, four DHCP scopes and a rule set to maintain; DHCP for three VLANs depends on the relay working (a deliberate break/fix scenario in S11); the WAN design needs a second server NIC (confirmed in SV1).
- **Follow-up:** switch VLANs and ports (D2), firewall traffic matrix (D4), virtual switching (S2), firewall VLAN interfaces (S3), rules (S4), DHCP scopes and relay (S7).

## Production note

A production office of this size would usually run the firewall on its own appliance, not as a VM on the server it protects, and would add a separate voice VLAN with LLDP-MED so phones tag themselves. Wireless access points would put staff Wi-Fi on VLAN 30 and guest Wi-Fi on VLAN 99. The lab keeps the firewall virtual to fit one host and the budget.

## References

- [Plan for Hyper-V networking in Windows Server (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/plan/plan-hyper-v-networking-in-windows-server)
- [RFC 1918: Address Allocation for Private Internets](https://www.rfc-editor.org/rfc/rfc1918)
- [OPNsense documentation: VLAN and other interfaces](https://docs.opnsense.org/manual/other-interfaces.html)
- [OPNsense documentation: DHCP relay](https://docs.opnsense.org/manual/dhcp.html)
