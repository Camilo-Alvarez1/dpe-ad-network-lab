<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/brand/dpe-wordmark-dark.png">
    <img src="docs/assets/brand/dpe-wordmark.png" alt="Desert Peak Engineering" width="480">
  </picture>
</p>

# Desert Peak Engineering Lab

**Live docs:** https://camilo-alvarez1.github.io/dpe-ad-network-lab/

A decommissioned server rebuilt as a Hyper-V host, running a complete network and Active Directory environment for **Desert Peak Engineering**, a fictional 25-person engineering firm. Designed, built, documented and validated the way an MSP would deliver it to a client.

> All company names, users, domains and IP ranges here are fictional. No real client data, passwords, keys or serial numbers are ever committed.

## Scope

| Area | Components |
| --- | --- |
| Host | DPE-HV01: Windows Server 2025 with Hyper-V |
| Network | DPE-SW01 (TP-Link Omada SG2008P), DPE-FW01 (OPNsense), VLANs 10 MGMT, 20 SERVERS, 30 USERS, 40 PRINT/VOIP, 99 GUEST |
| Identity | DPE-DC01: AD DS for `ad.desertpeakeng.com`, DNS, DHCP |
| Endpoints | DPE-WS01, DPE-WS02, DPE-ADM01 (Windows 11 Enterprise), Group Policy, Windows LAPS |
| Storage and backup | DPE-FS01 file server, DPE-NAS01 (TrueNAS), DPE-BKP01 (Veeam B&R Community Edition), DPE-USB01 offline copy |

## Repository layout

```
docs/          MkDocs Material site (published to GitHub Pages on every push to main)
  00-project/  Scope, budget, inventory, server prep, workflow
  01-design/   Company brief, IP plan, topology, ADRs
  02-network/  Switch, virtual switching, firewall
  03-identity/ AD, DNS, DHCP
  04-endpoints/ Workstations, file server, Group Policy, LAPS
  05-operations/ Backups, restore tests, validation, runbooks
  06-journal/  Session logs
scripts/       PowerShell, commented
```

## Build locally (optional)

```powershell
python -m pip install -r requirements.txt
mkdocs serve
```

## Author

Camilo Alvarez · [GitHub](https://github.com/Camilo-Alvarez1)
