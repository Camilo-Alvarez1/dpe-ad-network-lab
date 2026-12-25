# Firewall Traffic Matrix

> **Session:** D4 · **Date:** Dec 19, 2026 (diagrams redrawn Dec 20; Wi-Fi and printer design added Dec 23; SSH removed from the design Dec 24) · **Status:** Complete (design D4; rules built in S4, Dec 23: [Firewall Rules](firewall-rules.md))

## Summary

This page defines every flow DPE-FW01 allows between Desert Peak Engineering's five VLANs, the internet and the home network. Anything not listed here is blocked and logged. Staff PCs reach only the domain controller, the file server and the printers; guests reach the internet and nothing else; only the admin workstation can manage servers; and no lab VLAN can reach the home network. It meets requirements R-07 and R-09 in the [Company Brief](../01-design/company-brief.md), and the OPNsense rules were built in S4 straight from the tables below.

Related: [IP Plan](../01-design/ip-plan.md) · [ADR-002: VLAN and IP design](../01-design/adr/adr-002-vlan-ip-design.md) · [ADR-005: Wi-Fi by VLAN](../01-design/adr/adr-005-wifi-by-vlan.md) · [Test Plan](../05-operations/test-plan.md)

## Design decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Default policy | Deny everything between VLANs; each allowed flow is an explicit rule with a source, destination and port | Least privilege: a new device gets nothing until a rule says so |
| Block logging | Every block rule logs | Blocked traffic is the first clue in a break/fix (S11) |
| Rule placement | Rules on the **source** VLAN's interface, first match wins | OPNsense filters traffic as it enters an interface; one place to read what a VLAN can do |
| Home network | Every VLAN blocks `RFC1918_ALL` before its internet rule; internet rules use destination "not RFC1918" | The lab can never reach `192.168.0.0/24`, even by mistake in a later rule |
| Staff internet | Web only: TCP 80, 443 and UDP 443 (QUIC) | Covers browsing, Microsoft 365 and updates; blocks direct DNS, SMB and other protocols to the internet |
| DNS | Domain clients may use **only** DPE-DC01 for DNS; guests use DPE-FW01 (Unbound) | Stops DNS bypass, keeps AD name resolution working, and keeps guests away from the DC |
| Time | Clients sync from DPE-DC01 (domain hierarchy); DPE-DC01 syncs from DPE-FW01 | One outbound time source, set in S3 |
| Server management | RDP, WinRM and admin tools to servers only from DPE-ADM01 (`10.10.10.50`) | R-09: one locked-down admin machine |
| Admin PC (Desktop-76) | Lives on VLAN 10 (`10.10.10.49`, a [named exception](../01-design/ip-plan.md#named-exception-desktop-76) to the naming and address rules), reaches DPE-SW01 and the DPE-FW01 web UI; manages VMs through the Hyper-V console, not RDP | Closes the D1 open item: VLAN 10 membership, no WAN-to-LAN rule; RDP stays limited to DPE-ADM01 |
| Firewall management | Web UI (HTTPS) on `10.10.10.1` only, from VLAN 10; no SSH | The firewall can't be managed from user, guest or print VLANs, and the SSH service is off |
| Printers and phones | Staff print to VLAN 40 (TCP 9100, 631); the copier scans to DPE-FS01 (SMB); phones use a cloud phone service (SIP, RTP, HTTPS) | VLAN 40 holds devices that are rarely patched, so they get only what they need |
| Backups | DPE-BKP01 reaches the Hyper-V host on Veeam's ports | Veeam backs up VMs at the host level (W2) |
| Same-VLAN traffic | Not filtered by the firewall (stays on the switch or vSwitch) | Servers on VLAN 20 talk directly: BKP01 to NAS01, FS01 to DC01 |
| WAN inbound | Default deny, no port forwards; "Block private networks" off on WAN | WAN sits on a private home subnet, so that option would block the home router itself; inbound stays denied |

## Traffic matrix (diagrams)

Colors follow the VLAN legend used on every diagram. The first five diagrams show the allowed flows with their ports, one source VLAN at a time; the last diagram shows the blocks that protect the home network and the lab. To keep the diagrams readable, some allowed pings (to each gateway, and from USERS to DC01 and FS01) appear only in the rule tables. Anything in neither the diagrams nor the tables is blocked and logged.

### Allowed flows

One small diagram per source VLAN, so every arrow and port label stands on its own. The host DPE-HV01 lives in VLAN 10 MGMT.

#### From MGMT (10)

<div class="dpe-legend-diagram" markdown>

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 320}}}%%
flowchart LR
    MG["VLAN 10 MGMT<br/>ADM01 · HV01 · SW01<br/>AP01 (stretch)"]
    SV["VLAN 20 SERVERS<br/>DC01 · FS01 · NAS01 · BKP01"]
    US["VLAN 30 USERS<br/>WS01 · WS02<br/>Wi-Fi laptops (stretch)"]
    PR["VLAN 40 PRINT/VOIP<br/>copier · plotter · phones<br/>PRN01 (stretch)"]
    FW(["DPE-FW01<br/>firewall itself"])
    NET(("Internet"))
    MG -->|"ADM01: any<br/>other hosts: AD, DNS, NTP to DC01"| SV
    MG -->|"ADM01: ping"| US
    MG -->|"ADM01: HTTPS, ping"| PR
    MG -->|"HTTPS to 10.10.10.1"| FW
    MG -->|"web"| NET
    classDef mgmt fill:#EFE6F7,stroke:#6A3D9A,stroke-width:2px,color:#1E2B3C
    classDef srv fill:#E1ECF9,stroke:#1F5FA8,stroke-width:2px,color:#1E2B3C
    classDef usr fill:#E3F2E4,stroke:#2E7D32,stroke-width:2px,color:#1E2B3C
    classDef prt fill:#FCEBD8,stroke:#D9822B,stroke-width:2px,color:#1E2B3C
    classDef gst fill:#ECEEF0,stroke:#5F6670,stroke-width:2px,color:#1E2B3C
    classDef home fill:#F8E6DE,stroke:#A9502F,stroke-width:2px,color:#1E2B3C
    classDef fw fill:#FFFFFF,stroke:#1E2B3C,stroke-width:3px,color:#1E2B3C
    classDef net fill:#F4F4F4,stroke:#8A8F96,stroke-width:2px,color:#1E2B3C
    class MG mgmt
    class SV srv
    class US usr
    class PR prt
    class FW fw
    class NET net
```

</div>

#### From SERVERS (20)

<div class="dpe-legend-diagram" markdown>

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 320}}}%%
flowchart LR
    SV["VLAN 20 SERVERS<br/>DC01 · FS01 · NAS01 · BKP01"]
    MG["VLAN 10 MGMT<br/>ADM01 · HV01 · SW01<br/>AP01 (stretch)"]
    FW(["DPE-FW01<br/>firewall itself"])
    NET(("Internet"))
    SV -->|"BKP01 to HV01: Veeam ports"| MG
    SV -->|"DC01: NTP"| FW
    SV -->|"web · DC01: DNS"| NET
    classDef mgmt fill:#EFE6F7,stroke:#6A3D9A,stroke-width:2px,color:#1E2B3C
    classDef srv fill:#E1ECF9,stroke:#1F5FA8,stroke-width:2px,color:#1E2B3C
    classDef usr fill:#E3F2E4,stroke:#2E7D32,stroke-width:2px,color:#1E2B3C
    classDef prt fill:#FCEBD8,stroke:#D9822B,stroke-width:2px,color:#1E2B3C
    classDef gst fill:#ECEEF0,stroke:#5F6670,stroke-width:2px,color:#1E2B3C
    classDef home fill:#F8E6DE,stroke:#A9502F,stroke-width:2px,color:#1E2B3C
    classDef fw fill:#FFFFFF,stroke:#1E2B3C,stroke-width:3px,color:#1E2B3C
    classDef net fill:#F4F4F4,stroke:#8A8F96,stroke-width:2px,color:#1E2B3C
    class SV srv
    class MG mgmt
    class FW fw
    class NET net
```

</div>

#### From USERS (30)

<div class="dpe-legend-diagram" markdown>

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 320}}}%%
flowchart LR
    US["VLAN 30 USERS<br/>WS01 · WS02<br/>Wi-Fi laptops (stretch)"]
    SV["VLAN 20 SERVERS<br/>DC01 · FS01 · NAS01 · BKP01"]
    PR["VLAN 40 PRINT/VOIP<br/>copier · plotter · phones<br/>PRN01 (stretch)"]
    NET(("Internet"))
    US -->|"DC01: AD, DNS, NTP<br/>FS01: SMB 445"| SV
    US -->|"print 9100, 631"| PR
    US -->|"web"| NET
    classDef mgmt fill:#EFE6F7,stroke:#6A3D9A,stroke-width:2px,color:#1E2B3C
    classDef srv fill:#E1ECF9,stroke:#1F5FA8,stroke-width:2px,color:#1E2B3C
    classDef usr fill:#E3F2E4,stroke:#2E7D32,stroke-width:2px,color:#1E2B3C
    classDef prt fill:#FCEBD8,stroke:#D9822B,stroke-width:2px,color:#1E2B3C
    classDef gst fill:#ECEEF0,stroke:#5F6670,stroke-width:2px,color:#1E2B3C
    classDef home fill:#F8E6DE,stroke:#A9502F,stroke-width:2px,color:#1E2B3C
    classDef fw fill:#FFFFFF,stroke:#1E2B3C,stroke-width:3px,color:#1E2B3C
    classDef net fill:#F4F4F4,stroke:#8A8F96,stroke-width:2px,color:#1E2B3C
    class US usr
    class SV srv
    class PR prt
    class NET net
```

</div>

#### From PRINT/VOIP (40)

<div class="dpe-legend-diagram" markdown>

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 320}}}%%
flowchart LR
    PR["VLAN 40 PRINT/VOIP<br/>copier · plotter · phones<br/>PRN01 (stretch)"]
    SV["VLAN 20 SERVERS<br/>DC01 · FS01 · NAS01 · BKP01"]
    NET(("Internet"))
    PR -->|"DC01: DNS, NTP<br/>copier to FS01: SMB 445"| SV
    PR -->|"phones: SIP, RTP, HTTPS"| NET
    classDef mgmt fill:#EFE6F7,stroke:#6A3D9A,stroke-width:2px,color:#1E2B3C
    classDef srv fill:#E1ECF9,stroke:#1F5FA8,stroke-width:2px,color:#1E2B3C
    classDef usr fill:#E3F2E4,stroke:#2E7D32,stroke-width:2px,color:#1E2B3C
    classDef prt fill:#FCEBD8,stroke:#D9822B,stroke-width:2px,color:#1E2B3C
    classDef gst fill:#ECEEF0,stroke:#5F6670,stroke-width:2px,color:#1E2B3C
    classDef home fill:#F8E6DE,stroke:#A9502F,stroke-width:2px,color:#1E2B3C
    classDef fw fill:#FFFFFF,stroke:#1E2B3C,stroke-width:3px,color:#1E2B3C
    classDef net fill:#F4F4F4,stroke:#8A8F96,stroke-width:2px,color:#1E2B3C
    class PR prt
    class SV srv
    class NET net
```

</div>

#### From GUEST (99)

<div class="dpe-legend-diagram" markdown>

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 320}}}%%
flowchart LR
    GU["VLAN 99 GUEST<br/>guest devices"]
    FW(["DPE-FW01<br/>firewall itself"])
    NET(("Internet"))
    GU -->|"DNS 53 to 10.10.99.1"| FW
    GU -->|"any, not private"| NET
    classDef mgmt fill:#EFE6F7,stroke:#6A3D9A,stroke-width:2px,color:#1E2B3C
    classDef srv fill:#E1ECF9,stroke:#1F5FA8,stroke-width:2px,color:#1E2B3C
    classDef usr fill:#E3F2E4,stroke:#2E7D32,stroke-width:2px,color:#1E2B3C
    classDef prt fill:#FCEBD8,stroke:#D9822B,stroke-width:2px,color:#1E2B3C
    classDef gst fill:#ECEEF0,stroke:#5F6670,stroke-width:2px,color:#1E2B3C
    classDef home fill:#F8E6DE,stroke:#A9502F,stroke-width:2px,color:#1E2B3C
    classDef fw fill:#FFFFFF,stroke:#1E2B3C,stroke-width:3px,color:#1E2B3C
    classDef net fill:#F4F4F4,stroke:#8A8F96,stroke-width:2px,color:#1E2B3C
    class GU gst
    class FW fw
    class NET net
```

</div>

### Blocked flows

<div class="dpe-legend-diagram" markdown>

```mermaid
flowchart LR
    MG["VLAN 10 MGMT"]
    SV["VLAN 20 SERVERS"]
    US["VLAN 30 USERS"]
    PR["VLAN 40 PRINT/VOIP"]
    GU["VLAN 99 GUEST"]
    HOME["Home LAN<br/>192.168.0.0/24"]
    LAB["Every lab VLAN<br/>10, 20, 30, 40"]

    US -.-x HOME
    PR -.-x HOME
    SV -.-x HOME
    MG -.-x HOME
    GU -.-x HOME
    GU -.-x LAB

    classDef mgmt fill:#EFE6F7,stroke:#6A3D9A,stroke-width:2px,color:#1E2B3C
    classDef srv fill:#E1ECF9,stroke:#1F5FA8,stroke-width:2px,color:#1E2B3C
    classDef usr fill:#E3F2E4,stroke:#2E7D32,stroke-width:2px,color:#1E2B3C
    classDef prt fill:#FCEBD8,stroke:#D9822B,stroke-width:2px,color:#1E2B3C
    classDef gst fill:#ECEEF0,stroke:#5F6670,stroke-width:2px,color:#1E2B3C
    classDef home fill:#F8E6DE,stroke:#A9502F,stroke-width:2px,color:#1E2B3C
    classDef fw fill:#FFFFFF,stroke:#1E2B3C,stroke-width:3px,color:#1E2B3C
    classDef net fill:#F4F4F4,stroke:#8A8F96,stroke-width:2px,color:#1E2B3C
    class MG mgmt
    class SV srv
    class US usr
    class PR prt
    class GU gst
    class HOME home
    class LAB fw
    linkStyle 0,1,2,3,4,5 stroke:#C0392B,stroke-width:2px
```

</div>

USERS and PRINT/VOIP are also blocked from VLAN 10 MGMT and from the firewall's web UI; see the table below.

## Traffic matrix (table)

Rows are the source, columns the destination. **Allow** cells name the ports; **—** means blocked and logged.

| From ↓ / To → | MGMT (10) | SERVERS (20) | USERS (30) | PRINT/VOIP (40) | GUEST (99) | Internet | Home LAN |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **MGMT (10)** | Same VLAN | ADM01: any · Others: AD + DNS + NTP to DC01 | ADM01: ICMP | ADM01: HTTPS 443 (device web UIs), ICMP | — | Web | — |
| **SERVERS (20)** | BKP01 → HV01: Veeam ports | Same VLAN | — | — | — | Web; DC01: DNS 53 | — |
| **USERS (30)** | — | DC01: AD + DNS + NTP, ICMP · FS01: SMB 445, ICMP | Same VLAN | Print 9100, 631 | — | Web | — |
| **PRINT/VOIP (40)** | — | DC01: DNS + NTP · Copier → FS01: SMB 445 | — | Same VLAN | — | Phones: SIP 5060–5061, RTP 10000–20000, HTTPS 443 | — |
| **GUEST (99)** | — | — | — | — | Same VLAN | Any (not RFC1918) | — |

DHCP for VLANs 10, 30 and 40 is relayed by DPE-FW01 itself to DPE-DC01 (UDP 67), so no client-side rule is needed. Guests get DHCP and DNS from DPE-FW01.

## Aliases (built in S4)

Aliases keep rules readable and mean an IP changes in one place. `HOME_LAN` is for reference only: no rule uses it, because `RFC1918_ALL` already covers the home network.

| Alias | Type | Contents |
| --- | --- | --- |
| `DPE_DC01` | Host | 10.10.20.10 |
| `DPE_FS01` | Host | 10.10.20.20 |
| `DPE_BKP01` | Host | 10.10.20.40 |
| `DPE_ADM01` | Host | 10.10.10.50 |
| `DPE_HV01` | Host | 10.10.10.10 |
| `DPE_COPIER` | Host | 10.10.40.51 |
| `HOME_LAN` | Network | 192.168.0.0/24 |
| `RFC1918_ALL` | Network | 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 |
| `PORTS_AD_TCP` | Port | 53, 88, 135, 389, 445, 464, 636, 3268, 3269, 49152:65535 |
| `PORTS_AD_UDP` | Port | 53, 88, 123, 389, 464 |
| `PORTS_WEB` | Port | 80, 443 |
| `PORTS_PRINT` | Port | 631, 9100 |
| `PORTS_VEEAM_HV` | Port | 135, 445, 2500:3300, 6160, 6162, 6163, 49152:65535 |
| `PORTS_SIP` | Port | 5060, 5061 |
| `PORTS_RTP` | Port | 10000:20000 |

## Rules by interface (built in S4)

In OPNsense, MGMT 1, MGMT 4, USERS 2 and PRINT 2 were each split into two rules (`a` and `b`), so these 38 rules became 42.

!!! note "Planned change: remove the SSH rule"
    S4 also built `MGMT-01b`, which allows SSH (TCP 22) from MGMT. SSH is switched off on the firewall, so the rule does nothing and has been dropped from this design. It is still on the firewall today; removing it takes the count from 42 to 41.

First match wins, top to bottom. The last rule on every interface is an explicit **block any, log**.

=== "MGMT (10)"

    | # | Action | Proto | Source | Destination | Port | Purpose |
    | --- | --- | --- | --- | --- | --- | --- |
    | 1 | Pass | TCP | MGMT net | This firewall (10.10.10.1) | 443 | Firewall web UI |
    | 2 | Pass | ICMP | MGMT net | MGMT address | echo | Ping the gateway |
    | 3 | Pass | Any | `DPE_ADM01` | SERVERS net | Any | Admin workstation manages servers (R-09) |
    | 4 | Pass | TCP/UDP | MGMT net | `DPE_DC01` | `PORTS_AD_TCP` / `PORTS_AD_UDP` | Domain join, DNS, time for HV01 |
    | 5 | Pass | ICMP | `DPE_ADM01` | USERS net, PRINT net | echo | Troubleshooting |
    | 6 | Pass | TCP | `DPE_ADM01` | PRINT net | 443 | Printer and phone web UIs |
    | 7 | Block, log | Any | MGMT net | `RFC1918_ALL` | Any | No other lab VLANs, no home LAN |
    | 8 | Pass | TCP/UDP | MGMT net | not `RFC1918_ALL` | `PORTS_WEB` | Updates and downloads |
    | 9 | Block, log | Any | Any | Any | Any | Default deny |

=== "SERVERS (20)"

    | # | Action | Proto | Source | Destination | Port | Purpose |
    | --- | --- | --- | --- | --- | --- | --- |
    | 1 | Pass | UDP | `DPE_DC01` | This firewall (10.10.20.1) | 123 | DC01 time source |
    | 2 | Pass | ICMP | SERVERS net | SERVERS address | echo | Ping the gateway |
    | 3 | Pass | TCP | `DPE_BKP01` | `DPE_HV01` | `PORTS_VEEAM_HV` | Veeam host-level VM backups (W2) |
    | 4 | Block, log | Any | SERVERS net | `RFC1918_ALL` | Any | No other lab VLANs, no home LAN |
    | 5 | Pass | TCP/UDP | `DPE_DC01` | not `RFC1918_ALL` | 53 | DNS forwarders (S6) |
    | 6 | Pass | TCP/UDP | SERVERS net | not `RFC1918_ALL` | `PORTS_WEB` | Windows Update, Veeam, TrueNAS updates |
    | 7 | Block, log | Any | Any | Any | Any | Default deny |

=== "USERS (30)"

    | # | Action | Proto | Source | Destination | Port | Purpose |
    | --- | --- | --- | --- | --- | --- | --- |
    | 1 | Pass | ICMP | USERS net | USERS address | echo | Ping the gateway |
    | 2 | Pass | TCP/UDP | USERS net | `DPE_DC01` | `PORTS_AD_TCP` / `PORTS_AD_UDP` | Sign-in, DNS, Group Policy, time |
    | 3 | Pass | TCP | USERS net | `DPE_FS01` | 445 | Network drives (R-03) |
    | 4 | Pass | ICMP | USERS net | `DPE_DC01`, `DPE_FS01` | echo | Troubleshooting |
    | 5 | Pass | TCP | USERS net | PRINT net | `PORTS_PRINT` | Printing |
    | 6 | Block, log | Any | USERS net | `RFC1918_ALL` | Any | No MGMT, no guests, no home LAN |
    | 7 | Pass | TCP/UDP | USERS net | not `RFC1918_ALL` | `PORTS_WEB` | Web and Microsoft 365 (UDP 443 = QUIC) |
    | 8 | Block, log | Any | Any | Any | Any | Default deny (includes direct DNS to the internet) |

=== "PRINT/VOIP (40)"

    | # | Action | Proto | Source | Destination | Port | Purpose |
    | --- | --- | --- | --- | --- | --- | --- |
    | 1 | Pass | ICMP | PRINT net | PRINT address | echo | Ping the gateway |
    | 2 | Pass | TCP/UDP | PRINT net | `DPE_DC01` | 53, 123 | DNS and time |
    | 3 | Pass | TCP | `DPE_COPIER` | `DPE_FS01` | 445 | Scan to folder |
    | 4 | Block, log | Any | PRINT net | `RFC1918_ALL` | Any | No other lab VLANs, no home LAN |
    | 5 | Pass | TCP/UDP | PRINT net | not `RFC1918_ALL` | `PORTS_SIP` | Phones register with the cloud phone service |
    | 6 | Pass | UDP | PRINT net | not `RFC1918_ALL` | `PORTS_RTP` | Call audio |
    | 7 | Pass | TCP | PRINT net | not `RFC1918_ALL` | 443 | Phone provisioning and firmware |
    | 8 | Block, log | Any | Any | Any | Any | Default deny |

=== "GUEST (99)"

    | # | Action | Proto | Source | Destination | Port | Purpose |
    | --- | --- | --- | --- | --- | --- | --- |
    | 1 | Pass | TCP/UDP | GUEST net | This firewall (10.10.99.1) | 53 | DNS from Unbound |
    | 2 | Block, log | Any | GUEST net | This firewall (any address) | Any | No firewall UI from guests |
    | 3 | Block, log | Any | GUEST net | `RFC1918_ALL` | Any | No lab, no home LAN |
    | 4 | Pass | Any | GUEST net | not `RFC1918_ALL` | Any | Internet only |
    | 5 | Block, log | Any | Any | Any | Any | Default deny |

=== "WAN"

    | # | Action | Proto | Source | Destination | Port | Purpose |
    | --- | --- | --- | --- | --- | --- | --- |
    | 1 | Block, log | Any | Any | Any | Any | Default deny; no port forwards |

!!! warning "Anti-lockout rule"
    OPNsense adds an automatic anti-lockout rule on its first LAN interface. MGMT rule 1 above replaced it in S4. DPE-ADM01 didn't exist yet, so rule 1 was tested from Desktop-76, with the VM console open as the way back in. The test is repeated from DPE-ADM01 in S9.

## Wi-Fi and the printer (stretch goal)

DPE-AP01 and DPE-PRN01 need **no new rules or aliases**. The access point tags each Wi-Fi network with its VLAN, so DPE-FW01 treats a wireless device exactly like a wired one on that VLAN.

| Flow | Covered by | Result |
| --- | --- | --- |
| Laptop on `DPE-STAFF` signs in, opens network drives, browses the web | USERS 2, 3 and 7 | Allowed |
| Staff PC or laptop prints to DPE-PRN01 (`10.10.40.52`) | USERS 5 (TCP 631 and 9100) | Allowed |
| DPE-ADM01 opens the printer's web page | MGMT 6 (TCP 443) | Allowed |
| DPE-PRN01 gets DNS and time, and reaches HP on 443 | PRINT 2 and 7 | Allowed |
| DPE-PRN01 scans to DPE-FS01 | PRINT 3 allows only the copier (`10.10.40.51`) | Blocked by PRINT 4 |
| Phone on `DPE-GUEST` browses the internet | GUEST 1 and 4 | Allowed |
| Phone on `DPE-GUEST` tries the printer or any lab address | GUEST 3 | Blocked, logged |
| DPE-AP01 gets DNS and time, and checks for firmware | MGMT 4 and 8 | Allowed |
| Any Wi-Fi device tries the DPE-AP01 web page (`10.10.10.3`) | USERS 6, PRINT 4, GUEST 3 | Blocked, logged |

!!! note "Add the printer by address"
    Automatic printer discovery uses multicast, which doesn't cross VLANs. Staff PCs add DPE-PRN01 by its address, `10.10.40.52`, so no discovery traffic has to be allowed.

## Interim host note

Until MG1 the firewall runs on Desktop-76 with its WAN on the Hyper-V Default Switch (ADR-004). The VLAN rules above are identical on both hosts. Only the WAN network changes, so the matrix tests are run again after the move in MG1.

## Validation (S4)

The matrix is proven by the tests **FW-01 to FW-18** in the [Test Plan](../05-operations/test-plan.md#firewall-matrix-tests-dod-2), which cover the main allowed flows and every important block, run from a device on the source VLAN. The plan also lists the allowed flows that have no test yet. Expected and actual results are on the [Firewall Rules](firewall-rules.md#validation) page.

## References

- [OPNsense: Firewall rules](https://docs.opnsense.org/manual/firewall.html)
- [OPNsense: Aliases](https://docs.opnsense.org/manual/aliases.html)
- [Active Directory and AD DS port requirements (Microsoft Learn)](https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/service-overview-and-network-port-requirements)
- [Veeam Backup & Replication: Hyper-V ports](https://helpcenter.veeam.com/docs/backup/hyperv/used_ports.html)
- [RFC 1918: Address Allocation for Private Internets](https://www.rfc-editor.org/rfc/rfc1918)
