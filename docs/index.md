---
title: Home
hide:
  - navigation
  - toc
---

<div class="dpe-hero" markdown>

![Desert Peak Engineering](assets/brand/dpe-wordmark.png#only-light){ .dpe-logo }
![Desert Peak Engineering](assets/brand/dpe-wordmark-dark.png#only-dark){ .dpe-logo }

# Network and Active Directory Build

A decommissioned work server is being rebuilt as a Hyper-V host for a complete network and Active Directory environment for [Desert Peak Engineering](01-design/company-brief.md), a fictional 25-person civil and structural engineering firm with three departments. Every step is documented and tested like a production deployment. Until the server is ready, the first VMs run on an interim host.

This project is my first **rock** for Q1 2027. My company runs on EOS (the Entrepreneurial Operating System), where a rock is a 90-day priority with one owner and a fixed due date: it is either done or not done by that date. The goal and its Definition of Done are on the [Project](00-project/index.md) page.

</div>

<div class="dpe-progress-card" markdown>

**Rock 1, Q1 2027** · Due Feb 1, 2027 · **12 of 27 sessions done**

<div class="dpe-progress" role="progressbar" aria-label="Sessions done" aria-valuemin="0" aria-valuemax="27" aria-valuenow="12"><span style="width: 44.4%"></span></div>

<div class="dpe-phases">
<span class="done">Setup P0–P3</span>
<span class="done">Design D1–D4</span>
<span>Server prep SV1–SV3</span>
<span>Build S1–S12 and migration MG1</span>
<span>Storage and backup W1–W3</span>
</div>

</div>

## What gets built

<div class="grid cards" markdown>

-   :material-lan:{ .lg } **Network**

    ---

    TP-Link Omada SG2008P switch (DPE-SW01), OPNsense firewall (DPE-FW01), VLANs 10, 20, 30, 40 and 99

-   :material-account-group:{ .lg } **Identity**

    ---

    Active Directory `ad.desertpeakeng.com` on DPE-DC01, with DNS and DHCP

-   :material-monitor:{ .lg } **Endpoints**

    ---

    Windows 11 workstations (DPE-WS01, DPE-WS02, DPE-ADM01), Group Policy, Windows LAPS, file server DPE-FS01 with department network drives

-   :material-backup-restore:{ .lg } **Storage and backup**

    ---

    Veeam DPE-BKP01 backing up to TrueNAS DPE-NAS01, with an offline USB copy on DPE-USB01

</div>

## How it fits together

Every VLAN routes through the DPE-FW01 firewall, which runs as a VM on the Hyper-V host. Colors follow the VLAN legend used on every diagram; the full physical and logical diagrams are on [Network Topology](01-design/topology.md).

<div class="dpe-legend-diagram" markdown>

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 320}}}%%
flowchart TB
    NET(("Internet")) --- R["Home router<br/>192.168.0.0/24 · outside the lab"]
    R ---|"WAN"| FW["DPE-FW01 · OPNsense firewall<br/>VM on DPE-HV01 · gateway .1 on every VLAN"]
    FW --- V10["VLAN 10 · MGMT<br/>DPE-HV01 · DPE-SW01<br/>DPE-ADM01"]
    FW --- V20["VLAN 20 · SERVERS<br/>DPE-DC01 · DPE-FS01<br/>DPE-NAS01 · DPE-BKP01"]
    FW --- V30["VLAN 30 · USERS<br/>DPE-WS01<br/>DPE-WS02"]
    FW --- V40["VLAN 40 · PRINT/VOIP<br/>plotter · copier<br/>desk phones"]
    FW --- V99["VLAN 99 · GUEST<br/>guest devices<br/>internet only"]
    V20 -.-|"copy job"| USB["DPE-USB01<br/>offline USB copy"]
    classDef mgmt fill:#EFE6F7,stroke:#6A3D9A,stroke-width:2px,color:#1E2B3C
    classDef srv fill:#E1ECF9,stroke:#1F5FA8,stroke-width:2px,color:#1E2B3C
    classDef usr fill:#E3F2E4,stroke:#2E7D32,stroke-width:2px,color:#1E2B3C
    classDef prt fill:#FCEBD8,stroke:#D9822B,stroke-width:2px,color:#1E2B3C
    classDef gst fill:#ECEEF0,stroke:#5F6670,stroke-width:2px,color:#1E2B3C
    classDef home fill:#F8E6DE,stroke:#A9502F,stroke-width:2px,color:#1E2B3C
    classDef fw fill:#FFFFFF,stroke:#1E2B3C,stroke-width:3px,color:#1E2B3C
    classDef net fill:#F4F4F4,stroke:#8A8F96,stroke-width:2px,color:#1E2B3C
    class V10 mgmt
    class V20 srv
    class V30 usr
    class V40 prt
    class V99 gst
    class R home
    class FW fw
    class NET,USB net
```

</div>

!!! note "Interim host until the server is ready"
    The server from work is here but not ready yet, so the lab VMs are built first on my own PC, **Desktop-76**, as an interim Hyper-V host. Session MG1 moves them to DPE-HV01 with a cold export and import, re-runs the tests and records the downtime. See [ADR-004](01-design/adr/adr-004-interim-host.md).

## Progress

| Session | What it delivers | Status | Record |
| --- | --- | --- | --- |
| P0 | Lab hardware ordered, domain registered, project accounts with 2FA, verified installer images | Done · Dec 9–10, 2026 | [Bill of Materials](00-project/bill-of-materials.md) · [Journal](06-journal/2026-12-10-p0.md) |
| P1 | Public repo, MkDocs Material site, tested `.gitignore`, automatic deploy to GitHub Pages | Done · Dec 10, 2026 | [Journal](06-journal/2026-12-10-p1.md) |
| P2 | Capture-review-approve workflow, guarded nightly auto-publish, draw.io | Done · Dec 11, 2026 | [Workflow](00-project/workflow.md) · [Journal](06-journal/2026-12-11-p2.md) |
| P3 | Client brief and requirements, ADR and page templates, asset inventory | Done · Dec 12, 2026 | [Company Brief](01-design/company-brief.md) · [Inventory](00-project/inventory.md) · [Journal](06-journal/2026-12-12-p3.md) |
| D1 | IP plan, physical and logical diagrams, ADR-002 | Done · Dec 12, 2026 | [IP Plan](01-design/ip-plan.md) · [Topology](01-design/topology.md) · [Journal](06-journal/2026-12-12-d1.md) |
| D2 | Managed switch configured: VLANs, trunk, access ports, secure management, scrubbed config backup | Done · Dec 13, 2026 | [Physical Switch](02-network/physical-switch.md) · [Journal](06-journal/2026-12-13-d2.md) |
| D3 | AD domain ADR, OU and AGDLP group design, user CSV and four PowerShell build scripts | Done · Dec 19, 2026 | [AD Design](03-identity/ad-design.md) · [Journal](06-journal/2026-12-19-d3.md) |
| D4 | Firewall traffic matrix, Group Policy design, validation test plan | Done · Dec 19, 2026 | [Firewall Matrix](02-network/firewall-matrix.md) · [GPO Design](04-endpoints/gpo-design.md) · [Test Plan](05-operations/test-plan.md) · [Journal](06-journal/2026-12-19-d4.md) |
| SV1–SV3 | Server inventory, cleaning, firmware, wipe and RAID | In progress | |
| S2 | Hyper-V virtual switching with VLAN trunking, on the interim host | Done · Dec 20, 2026 | [Virtual Switching](02-network/virtual-switching.md) · [Journal](06-journal/2026-12-20-s2.md) |
| S3 | OPNsense firewall with a gateway on all five VLANs, scrubbed config backup | Done · Dec 22, 2026 | [Firewall](02-network/firewall.md) · [Journal](06-journal/2026-12-22-s3.md) |
| S4 | 42 firewall rules from the traffic matrix, named admin account, 17 of 17 checks passed | Done · Dec 23, 2026 | [Firewall Rules](02-network/firewall-rules.md) · [Journal](06-journal/2026-12-23-s4.md) |
| S5 | First domain controller: new forest `ad.desertpeakeng.com`, one time source for the network, 21 of 21 firewall checks passed | Done · Dec 25, 2026 | [DC01 Build](03-identity/dc1-build.md) · [Journal](06-journal/2026-12-25-s5.md) |
| S6–S9 | DNS, DHCP, AD structure, workstations (first on the interim host) | Next | |

Every session and what it delivers: [Session Key](00-project/sessions.md).
