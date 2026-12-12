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

A decommissioned server rebuilt as a Hyper-V host, running a complete network and Active Directory environment for a fictional 25-person engineering firm with three departments. Documented and proven like a production deployment.

</div>

<div class="dpe-progress-card" markdown>

**Rock 1, Q1 2027** · Due Feb 1, 2027 · **3 of 27 sessions done**

<div class="dpe-progress" role="progressbar" aria-label="Sessions done" aria-valuemin="0" aria-valuemax="27" aria-valuenow="3"><span style="width: 11.1%"></span></div>

<div class="dpe-phases">
<span class="done">Setup P0–P3</span>
<span>Design D1–D4</span>
<span>Server prep SV1–SV3</span>
<span>Build S1–S12</span>
<span>Storage and backup W1–W3</span>
</div>

</div>

## What gets built

<div class="grid cards" markdown>

-   :material-lan:{ .lg } **Network**

    ---

    TP-Link TL-SG2008P switch (DPE-SW01), OPNsense firewall (DPE-FW01), VLANs 10, 20, 30, 40 and 99

-   :material-account-group:{ .lg } **Identity**

    ---

    Active Directory `ad.desertpeakeng.com` on DPE-DC01, with DNS and DHCP

-   :material-monitor:{ .lg } **Endpoints**

    ---

    Windows 11 workstations (DPE-WS01, DPE-WS02, DPE-ADM01), Group Policy, Windows LAPS

-   :material-backup-restore:{ .lg } **Storage and backup**

    ---

    File server DPE-FS01, TrueNAS DPE-NAS01, Veeam DPE-BKP01, offline USB copy DPE-USB01

</div>

## How it fits together

Preliminary logical view. The final physical and logical diagrams are drawn in session D1.

```mermaid
flowchart LR
    NET(["Internet"]) --> R["Home router"]
    R --> FW["DPE-FW01<br/>OPNsense firewall"]
    FW --> V10["VLAN 10 · MGMT<br/>DPE-ADM01"]
    FW --> V20["VLAN 20 · SERVERS<br/>DPE-DC01 and lab servers"]
    FW --> V30["VLAN 30 · USERS<br/>DPE-WS01, DPE-WS02"]
    FW --> V40["VLAN 40 · PRINT/VOIP"]
    FW --> V99["VLAN 99 · GUEST<br/>internet only"]
```

## Progress

| Session | What it delivers | Status | Record |
| --- | --- | --- | --- |
| P0 | Lab hardware ordered, domain registered, project accounts with 2FA, verified installer images | Done · Dec 9–10, 2026 | [Bill of Materials](00-project/bill-of-materials.md) · [Journal](06-journal/2026-12-10-p0.md) |
| P1 | Public repo, MkDocs Material site, tested `.gitignore`, automatic deploy to GitHub Pages | Done · Dec 10, 2026 | [Journal](06-journal/2026-12-10-p1.md) |
| P2 | Capture-review-approve workflow, guarded nightly auto-publish, draw.io | Done · Dec 11, 2026 | [Workflow](00-project/workflow.md) · [Journal](06-journal/2026-12-11-p2.md) |
| P3 | Company brief, ADR and page templates, inventory page | Next | |

Every session and what it delivers: [Session Key](00-project/sessions.md).
