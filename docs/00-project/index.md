# Project

The project section holds everything about how the lab is planned, bought, tracked and documented: the goal and how it is judged, the bill of materials, the publishing workflow, the inventory and the session plan.

## The goal

This project is **rock 1 of 3** for Q1 2027. My company runs on EOS (the Entrepreneurial Operating System): a rock is a 90-day priority with one owner, reviewed every week as On Track or Off Track, and it is either **done or not done** on its due date. There is no "mostly done".

> **Rock statement:** By Monday, Feb 1, 2027, I will rebuild a decommissioned work server as a Hyper-V host and deliver a complete, documented and validated network and Active Directory environment for the fictional client Desert Peak Engineering: five VLANs behind an OPNsense firewall and a managed switch, a domain controller running AD DS, DNS and DHCP, domain-joined workstations under Group Policy and Windows LAPS, department file shares, and Veeam backups with a timed restore test. All of it is published on a public GitHub docs site with a v1.0 release and a 5–8 minute walkthrough video, and the link is sent to my manager.

### Definition of Done

All nine must be true on Feb 1, 2027. The [Test Plan](../05-operations/test-plan.md) maps its tests to these items (DoD 1–9). The Wi-Fi tests (WF) prove a stretch goal and map to none.

| # | Done when |
| --- | --- |
| 1 | DPE-HV01 is wiped with a sanitization record and runs Windows Server 2025 with Hyper-V, and every lab VM runs on it; any VM built early on the interim host (Desktop-76) is moved with a tested, timed migration runbook. |
| 2 | DPE-SW01 and DPE-FW01 carry VLANs 10, 20, 30, 40 and 99; firewall rules match the [Firewall Traffic Matrix](../02-network/firewall-matrix.md), and the lab cannot reach the home network. |
| 3 | DPE-DC01 runs AD DS for `ad.desertpeakeng.com`, plus DNS and DHCP for every client VLAN except guest, which DPE-FW01 serves; `dcdiag` is clean. |
| 4 | OUs, users and groups are built from the PowerShell scripts in the repo. |
| 5 | DPE-WS01, DPE-WS02 and DPE-ADM01 are domain-joined, with Group Policy (including drive maps) and Windows LAPS proven by `gpresult`. |
| 6 | DPE-FS01 serves department shares with AGDLP permissions, access-based enumeration and shadow copies. |
| 7 | Veeam backs up DC01, FS01 and ADM01 to DPE-NAS01 with a copy to DPE-USB01; a folder, a single file and a whole VM are restored and timed. |
| 8 | The validation checklist passes and three break/fix runbooks are written. |
| 9 | This site has the executive summary, as-built page, final inventory, every diagram in the [diagram list](#diagrams), the ADRs and session logs; v1.0 is released, the walkthrough video is recorded, and the link is sent to my manager. |

Weekly milestones (M0–M7) and the session plan are on the [Session Key](sessions.md).

## Pages

| Page | What it covers | Session |
| --- | --- | --- |
| [Bill of Materials](bill-of-materials.md) | Lab hardware, project accounts, verified installer images | P0 |
| [Capture and Publish Workflow](workflow.md) | How screenshots are reviewed, approved and published every night | P2 |
| [Inventory](inventory.md) | Every physical and virtual asset: role, size, VLAN, IP, status | P3 |
| [Page Template](page-template.md) | The layout every component page follows | P3 |
| [Session Key](sessions.md) | Every session code, what it delivers, and the weekly milestones | All |

## Diagrams

| Diagram | Shows | Tool | Session | Status |
| --- | --- | --- | --- | --- |
| [Physical topology](../01-design/topology.md#physical-topology) | Server, switch, home router, every cable and port | draw.io | D1 | Published |
| [Logical network](../01-design/topology.md#logical-network) | VLANs, subnets, gateways, where each device lives | draw.io | D1 | Published |
| [Firewall traffic matrix](../02-network/firewall-matrix.md#traffic-matrix-diagrams) | What each VLAN can reach and on which ports | Mermaid | D4 | Published |
| [AD structure](../03-identity/ad-design.md#ad-structure) | Domain, OUs, groups, delegation | Mermaid | D3 | Published |
| [Virtual switching](../02-network/virtual-switching.md) | Hyper-V switches, VLAN IDs, which VM adapter goes where | draw.io | S2 | Published |
| DHCP and DNS flow | DORA through the relay, then name resolution | Mermaid | S7 | Planned |
| Server hardware | Annotated front and back photos | Photo + labels | SV1 | Planned |
| Backup and storage (3-2-1) | What is backed up and where each copy lives | draw.io | W2 | Planned |
| Interim host and migration | Desktop-76 to DPE-HV01 move, switch names, port swap | Mermaid | MG1 | Planned |
| Project timeline | Planned vs actual sessions | Mermaid | S12 | Planned |

## What each section still needs

Every section except server prep now has its design pages. The build pages below are still to come.

| Section | Published | Still to come | Sessions |
| --- | --- | --- | --- |
| Server prep | None yet | Server hardware inventory, cleaning, sanitization record and RAID, Hyper-V host install | SV1–SV3, S1 |
| [Design](../01-design/index.md) | Company brief, IP plan, topology, ADR-002 to ADR-005 | ADR-001 accepted after the hardware check | SV1 |
| [Network](../02-network/index.md) | Physical switch, firewall traffic matrix, virtual switching, firewall, firewall rules and test results | Post-move checks on DPE-HV01; Wi-Fi page if that stretch goal is built | MG1 |
| [Identity](../03-identity/index.md) | AD design and build scripts, DC01 build | DNS, DHCP, AD structure built from the scripts | S6–S8 |
| [Endpoints](../04-endpoints/index.md) | Group Policy design | Workstations, file server and network drives, Group Policy and LAPS build | S9, W1, S10 |
| [Operations](../05-operations/index.md) | Test plan | Host migration runbook, backups, restore test, validation and break/fix runbooks, as-built | MG1, W2, W3, S11, S12 |

The [Journal](../06-journal/index.md) has a short log for every session.
