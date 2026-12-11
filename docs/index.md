# Desert Peak Engineering Lab

> **Status:** In progress · P0 and P1 done · Rock 1, Q1 2027 · Due Mon Feb 1, 2027

A decommissioned server rebuilt as a Hyper-V host, running a complete network and Active Directory environment for **Desert Peak Engineering**, a fictional 25-person engineering firm with three departments.

!!! note "Fictional data only"
    Every company name, user, address and IP range on this site is invented for the lab.

## What gets built

| Area | Components |
| --- | --- |
| Network | TP-Link TL-SG2008P switch (DPE-SW01), OPNsense firewall (DPE-FW01), VLANs 10, 20, 30, 40, 99 |
| Identity | Active Directory `ad.desertpeakeng.com` on DPE-DC01 with DNS and DHCP |
| Endpoints | Windows 11 workstations (DPE-WS01, DPE-WS02, DPE-ADM01), Group Policy, Windows LAPS |
| Storage and backup | File server DPE-FS01, TrueNAS DPE-NAS01, Veeam DPE-BKP01, offline USB copy DPE-USB01 |

## Progress

| Session | What it delivers | Status | Record |
| --- | --- | --- | --- |
| P0 | Lab hardware ordered, domain registered, project accounts with 2FA, verified installer images | Done Dec 10, 2026 | [Bill of materials](00-project/bill-of-materials.md) · [Journal](06-journal/2026-12-10-p0.md) |
| P1 | Public repo, MkDocs Material site, tested `.gitignore`, automatic deploy to GitHub Pages | Done Dec 10, 2026 | [Journal](06-journal/2026-12-10-p1.md) |
| P2 | Publishing workflow and diagram tooling | Next | |
