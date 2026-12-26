# Session Key

Each work session has a code. Pages, journal entries, tables and image names use these codes (for example `p2-task-scheduler-fixed.png`).

| Prefix | Phase | When |
| --- | --- | --- |
| P | Project setup | December 2026 |
| D | Design | December 2026, no server needed |
| SV | Server prep | December 2026, by Jan 3, 2027 |
| S | Build | January 2027 (S2–S9 can run early on the interim host) |
| MG | Migration | Right after S1: lab VMs move from the interim host to DPE-HV01 |
| W | Storage and backup | January 2027, mostly weekends |
| B | Buffer | Only if needed, before Feb 1, 2027 |

## Sessions

| Code | Session | Status |
| --- | --- | --- |
| P0 | Order gear, buy domain, set up accounts | Done · [Bill of Materials](bill-of-materials.md) |
| P1 | Repo and docs site live | Done · [Journal](../06-journal/2026-12-10-p1.md) |
| P2 | Capture and publish workflow | Done · [Workflow](workflow.md) |
| P3 | Company brief and templates | Done · [Company Brief](../01-design/company-brief.md) |
| D1 | Network design and diagrams | Done · [IP Plan](../01-design/ip-plan.md) |
| D2 | Switch configuration | Done · [Physical Switch](../02-network/physical-switch.md) |
| D3 | AD design and scripts | Done · [AD Design](../03-identity/ad-design.md) |
| D4 | Test plan, firewall matrix, GPO design | Done · [Firewall Traffic Matrix](../02-network/firewall-matrix.md) · [GPO Design](../04-endpoints/gpo-design.md) · [Test Plan](../05-operations/test-plan.md) |
| SV1 | Receive and inventory the server | Planned |
| SV2 | Physical cleaning | In progress |
| SV3 | Firmware, wipe and RAID | Planned |
| S1 | Hyper-V host install | Planned |
| MG1 | Migrate lab VMs from Desktop-76 (interim host) to DPE-HV01: cold export/import, post-move tests, timed downtime, runbook ([ADR-004](../01-design/adr/adr-004-interim-host.md)) | Planned |
| S2 | Virtual switching (on the interim host) | Done · [Virtual Switching](../02-network/virtual-switching.md) |
| S3 | Firewall VM (on the interim host) | Done · [Firewall](../02-network/firewall.md) |
| S4 | Firewall rules and testing (on the interim host) | Done · [Firewall Rules](../02-network/firewall-rules.md) |
| S5 | Build DPE-DC01 (on the interim host) | Done · [DC01 Build](../03-identity/dc1-build.md) |
| S6 | DNS | Planned |
| S7 | DHCP | Planned |
| S8 | Build AD structure from the scripts, plus the `adm-` admin account and `GG-AdminAccounts` | Planned |
| S9 | Workstation VMs | Planned |
| W1 | File server and network drives | Planned |
| W2 | NAS and Veeam backups | Planned |
| S10 | Group Policy and LAPS | Planned |
| S11 | Validate and break/fix | Planned |
| W3 | Restore test | Planned |
| S12 | As-built and demo | Planned |
| B1 | Buffer | Only if needed |

Each session's page is linked here once it is written. That makes 27 planned sessions (P0–P3, D1–D4, SV1–SV3, S1–S12, MG1 and W1–W3) plus the B1 buffer, which is used only if needed and isn't counted.

!!! note "Stretch goal: Wi-Fi by VLAN"
    Setting up the access point and printer ([ADR-005](../01-design/adr/adr-005-wifi-by-vlan.md)) happens after S7 if time allows. It is not one of the planned sessions and no milestone depends on it.

## Weekly milestones

The rock is checked at the first session of each week as **On Track** or **Off Track** against the previous week's milestone. Off Track gets fixed the same night with IDS (Identify the real issue, Discuss options, Solve with one action, an owner and a date).

| # | Week | Sessions | On Track if |
| --- | --- | --- | --- |
| M0 | Dec 7–13 | P0, P1 | Gear ordered, domain registered, project accounts with two-step login, installer images downloaded, repo and site live |
| M1 | Dec 14–20 | P2, P3, D1 | Nightly publish works; company brief, templates and inventory live; IP plan, ADR-002 and both network diagrams published |
| M2 | Dec 21–27 | D2, D3 | Switch configured with a scrubbed config backup; AD design, scripts and AD diagram published; written OK from work to wipe the server |
| M3 | Dec 28–Jan 3 | D4, SV1–SV3 | Test plan, firewall matrix and GPO design published; server inventoried, cleaned, wiped and RAID configured (S2 and S3 done on the interim host if the server isn't installed yet) |
| M4 | Jan 4–10 | S1, MG1 | DPE-HV01 runs Hyper-V; firewall gateways on all five VLANs; VMs moved from the interim host and re-tested; migration runbook published |
| M5 | Jan 11–17 | S4, S5, S6 | Firewall rules match the matrix and pass every test whose servers exist; DC01 promoted, `dcdiag` clean; DNS works from every VLAN except guest, which is blocked from DPE-DC01 on purpose |
| M6 | Jan 18–24 | S7, S8, S9, W1, W2 | DHCP on every client VLAN (guest from DPE-FW01); AD built from scripts; workstations joined; department shares; Veeam backups and USB copy succeed; the remaining firewall tests (FW-03, FW-10, FW-16) pass |
| M7 | Jan 25–31 | S10, S11, W3, S12 (B1 buffer) | GPOs and LAPS validated; validation checklist and break/fix runbooks done; restores timed; as-built, v1.0 and video done |

