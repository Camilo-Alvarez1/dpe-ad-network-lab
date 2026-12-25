# Architecture Decision Records

An Architecture Decision Record (ADR) captures one significant design decision: the context, the options weighed, the choice and its trade-offs. Numbers are assigned when a decision is first planned, so the dates can be out of order (ADR-001 was reserved for the hypervisor and written after ADR-002). ADRs are never deleted; a changed decision gets a new ADR that supersedes the old one.

| ADR | Decision | Status | Session |
| --- | --- | --- | --- |
| [ADR-001](adr-001-hypervisor.md) | Hypervisor: Hyper-V on Windows Server 2025 instead of free ESXi | Proposed (accepted after the SV1 hardware check) | SV1 |
| [ADR-002](adr-002-vlan-ip-design.md) | VLAN and IP addressing design | Accepted | D1 |
| [ADR-003](adr-003-ad-domain-name.md) | AD domain name: `ad.desertpeakeng.com` | Accepted | D3 |
| [ADR-004](adr-004-interim-host.md) | Interim Hyper-V host (Desktop-76) and migration to DPE-HV01 in MG1 | Accepted | Dec 19 plan change |
| [ADR-005](adr-005-wifi-by-vlan.md) | Wi-Fi by VLAN: one access point, three Wi-Fi networks, none for MGMT | Accepted (stretch goal, not built yet) | Dec 23 design addition |

Statuses follow the template: **Proposed**, **Accepted** or **Superseded**. New ADRs start from the [ADR template](adr-template.md).
