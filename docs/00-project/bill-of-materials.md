# Bill of Materials and Project Accounts

> **Session:** P0 · **Date:** Dec 9–10, 2026 (access point added Dec 23; corrected Dec 24; display cable added Dec 25) · **Status:** Complete

## Summary

P0 puts everything in place that the build depends on before the server arrives: lab hardware on order, the lab domain registered, a separate identity for every project account, and verified installer images for each operating system. The DPE lab never touches a work system. Every account uses a dedicated project mailbox except GitHub, whose existing sign-in email stays private. Every installer can be traced back to its publisher by its SHA-256 hash.

## Design decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Project identity | A dedicated Outlook.com mailbox for every new lab account; GitHub is the one exception (below) | Keeps personal accounts out of a public portfolio project. Any account can be handed over or closed without touching personal mail |
| Secrets | Bitwarden (free plan), folder `Rock 1 - DPE Lab`, two-step login with an authenticator app | Zero-knowledge, independently audited, free. Secrets never go in the repo, in chat or in a text file |
| Domain | `desertpeakeng.com` at Cloudflare Registrar; AD domain will be `ad.desertpeakeng.com` | At-cost pricing, WHOIS redaction by default. An AD domain under an owned public domain can never collide with someone else's DNS |
| Lab switch | TP-Link Omada SG2008P (DPE-SW01; listed as TL-SG2008P when ordered) | 802.1Q VLANs, web and CLI management, fanless. The PoE+ model adds four powered ports for a future access point or phone (VLAN 40) |
| Off-server backup copy | WD Elements 2 TB portable drive (DPE-USB01), owned by the lab | A dedicated drive can be wiped, labelled and stored away from the server between copy jobs |
| Firewall image | OPNsense 26.7 (dvd, amd64) | Current Community Edition release at download time |
| NAS image | TrueNAS Community Edition 25.10.8 "Goldeye" | Latest stable point release. TrueNAS 26 was still in beta, and a backup repository should not run beta software |
| Windows images | Windows Server 2025 evaluation (build 26100) and Windows 11 Enterprise evaluation 26H2 (build 26300) | Free; the 180-day and 90-day evaluation periods start at install and cover the project |
| GitHub | The existing portfolio account, with the email kept private and commits through the GitHub noreply address | GitHub paused new sign-ups from Outlook.com addresses in late 2026. Using the existing portfolio keeps this work next to earlier work |
| Local file layout | Everything under `C:\Lab` on the admin PC: `iso\{windows,opnsense,truenas}`, `installers`, `firmware`, `screenshots`, `photos`, `notes`, `exports`, `records`, `logs`, `vms`, `vm-exports`, `repo` | One predictable place for evidence, images and the repo clone |

## Hardware

DPE-HV01 is a decommissioned server; its full spec table is recorded in session SV1 when it arrives. P0 adds the lab's own hardware.

| Item | Model | Qty | Used for | Session |
| --- | --- | --- | --- | --- |
| Managed switch (DPE-SW01) | TP-Link Omada SG2008P, 8x 1 GbE, 4 PoE+ (62 W) | 1 | VLAN trunk to the host, access ports for physical devices | D2 |
| Patch cables | Cable Matters Cat6, 3 ft | 5 | Host, BMC and test laptop to the switch. The run from DPE-HV01 NIC 2 to the home router needs a longer cable, sorted before MG1 | D2, S2, SV1 |
| Portable USB drive (DPE-USB01) | WD Elements 2 TB (WDBU6Y0020BBK) | 1 | Veeam copy job target, stored offline | W2, W3 |
| Compressed gas duster | Dust-Off 10 oz | 2 | Server cleaning | SV2 |
| Foam swabs | AAwipes swab kit | 100 | Server cleaning | SV2 |
| Electronics wipes | SPINGO screen wipes | 200 | Server cleaning | SV2 |
| Thermal paste | Arctic MX-4, 4 g | 1 | CPU repaste, if needed | SV2 |
| Anti-static wrist strap | Arctic Eagle | 1 | ESD protection while working inside the server | SV2 |
| 99% isopropyl alcohol, soft brushes | Already on hand | – | Server cleaning | SV2 |
| USB flash drive, 32 GB | Already on hand | 1 | Windows Server 2025 installer for the host | S1 |
| Display cable | UANTIN VGA to DisplayPort, 6 ft, 1080p, USB powered | 1 | Shows the server's BIOS and Windows installer screens. DPE-HV01 has VGA output only | SV1, S1 |
| Access point (DPE-AP01) | TP-Link Omada EAP225 | 1 | Wi-Fi for VLANs 30, 40 and 99 ([ADR-005](../01-design/adr/adr-005-wifi-by-vlan.md)) | Stretch goal |
| Printer (DPE-PRN01) | HP, Wi-Fi only, already on hand | 1 | Printing from USERS to VLAN 40 | Stretch goal |

Session codes: **D** = design, **SV** = server prep, **S** = build, **W** = storage and backup. The [session key](sessions.md) lists every session and what it delivers.

=== "Switch"
    ![TP-Link Omada SG2008P managed switch](../assets/img/p0-gear-switch.png)
=== "Cables"
    ![Cable Matters Cat6 patch cables](../assets/img/p0-gear-cat6-cables.png)
=== "USB drive"
    ![WD Elements 2 TB portable drive](../assets/img/p0-gear-usb-drive.png)
=== "Cleaning"
    ![Dust-Off compressed gas duster](../assets/img/p0-gear-air-duster.png)
    ![AAwipes foam swab kit](../assets/img/p0-gear-cleaning-swabs.png)
    ![SPINGO electronics wipes](../assets/img/p0-gear-screen-wipes.png)
=== "Repair"
    ![Arctic MX-4 thermal paste](../assets/img/p0-gear-thermal-paste.png)
    ![Anti-static wrist strap](../assets/img/p0-gear-wrist-strap.png)

!!! note
    Product photos are cropped from the retailer listings to show the product only. Costs are tracked in the private project tracker. Order confirmations stay off the public site because they show names, addresses and payment details.

## Accounts

| Service | Purpose | Sign-in identity | Protection |
| --- | --- | --- | --- |
| Outlook.com | Project mailbox for every lab account except GitHub | Dedicated project address | Password in Bitwarden |
| Bitwarden | Password vault, folder `Rock 1 - DPE Lab` | Project mailbox | Master passphrase (memorized), authenticator-app two-step login, recovery code kept offline |
| Cloudflare | Registrar and DNS for `desertpeakeng.com` | Project mailbox | Authenticator-app 2FA, backup codes in Bitwarden |
| Veeam | Download Backup & Replication Community Edition (free, up to 10 workloads) | Project mailbox | Authenticator-app 2FA, password in Bitwarden |
| GitHub | Public repo and GitHub Pages site | [Camilo-Alvarez1](https://github.com/Camilo-Alvarez1) | 2FA, private email, noreply commit address |

!!! warning "Unavoidable personal details"
    ICANN requires accurate registrant contact details for the domain, and the registrar needs a payment card. Cloudflare redacts the contact details from public WHOIS. The GitHub portfolio account predates this project, so it uses its existing sign-in email, which is kept private. None of these details appear in the repo.

## Configuration

1. Create the local working folders and install ShareX (screen capture, uploads disabled).

    ```powershell
    New-Item -ItemType Directory -Path C:\Lab\screenshots, C:\Lab\notes -Force
    ```

    ShareX settings: *After capture* = save to file and copy to clipboard only; *After upload* = none; *Application settings → Advanced → DisableUpload* = True; save folder `C:\Lab\screenshots`, no subfolder; file name pattern `%y-%mo-%d_%h-%mi-%s` for both region and window captures.

    ![ShareX hotkeys: region, window and full-screen capture](../assets/img/p0-sharex-hotkeys.png)

    ![C:\Lab folder tree](../assets/img/p0-lab-folder-tree.png)

2. Create the project mailbox, then the Bitwarden vault with its `Rock 1 - DPE Lab` folder and two-step login.

    ![Project mailbox created (address hidden)](../assets/img/p0-outlook-mailbox.png)

    ![Bitwarden two-step login enabled with an authenticator app](../assets/img/p0-bitwarden-2fa.png)

    ![Lab entries in the Rock 1 - DPE Lab folder (usernames and one unused account name hidden)](../assets/img/p0-bitwarden-lab-folder.png)

3. Create the Cloudflare account, enable 2FA, and register `desertpeakeng.com` for one year with auto-renew on.

    ![Cloudflare two-factor authentication active](../assets/img/p0-cloudflare-2fa.png)

    ![desertpeakeng.com registration complete](../assets/img/p0-cloudflare-domain-registered.png)

    ![Public WHOIS lookup showing the registrant contact redacted](../assets/img/p0-cloudflare-domain-whois.png)

4. Download OPNsense and verify it against the published checksum file.

    ```powershell
    $rel  = '26.7'
    $base = "https://pkg.opnsense.org/releases/$rel"
    Set-Location C:\Lab\iso\opnsense
    curl.exe -L -O "$base/OPNsense-$rel-dvd-amd64.iso.bz2"
    curl.exe -L -O "$base/OPNsense-$rel-checksums-amd64.sha256"
    ```

5. Download TrueNAS and verify it against its `.sha256` file.

    ```powershell
    $ver  = '25.10.8'
    $base = "https://download.truenas.com/TrueNAS-SCALE-Goldeye/$ver"
    Set-Location C:\Lab\iso\truenas
    curl.exe -L -O "$base/TrueNAS-SCALE-$ver.iso"
    curl.exe -L -O "$base/TrueNAS-SCALE-$ver.iso.sha256"
    ```

6. Download both Windows evaluation ISOs from the Microsoft Evaluation Center to `C:\Lab\iso\windows`. Microsoft publishes no hash for evaluation ISOs, so the hash taken at download is kept as a baseline for later integrity checks.

    ![Windows Server 2025 evaluation download page](../assets/img/p0-server-2025-eval-page.png)

    ![Windows 11 Enterprise evaluation download page](../assets/img/p0-win11-enterprise-eval-page.png)

7. Hash every image and append the result to the evidence log.

    ```powershell
    $actual = (Get-FileHash $file -Algorithm SHA256).Hash
    "$(Get-Date -Format s),$file,$actual,$published" | Add-Content C:\Lab\records\iso-hashes.csv
    ```

8. Activate the Veeam account, enable two-factor authentication, and order the lab hardware listed above.

    ![Veeam account with authenticator-app 2FA](../assets/img/p0-veeam-2fa-signed-in.png)

## Validation

| Image | SHA-256 (computed) | Published | Result |
| --- | --- | --- | --- |
| `OPNsense-26.7-dvd-amd64.iso.bz2` | `95CAFEDDA6D5B22CE832E249DC2309110FBEE19F813AD78CF28BB3D387186BFB` | Same | MATCH |
| `TrueNAS-SCALE-25.10.8.iso` | `AF5C8CEA73D6258429AA0CAD4B1A30732BD85DB36B1CE9CE14A55BE8F419D7BC` | Same | MATCH |
| `26100.32230.260111-0550.lt_release_svc_refresh_SERVER_EVAL_x64FRE_en-us.iso` | `7B052573BA7894C9924E3E87BA732CCD354D18CB75A883EFA9B900EA125BFD51` | None published | Baseline |
| `26300.9457.260913-1737.26h2_ge_release_svc_refresh_CLIENTENTERPRISEEVAL_OEMRET_x64FRE_en-us.iso` | `BC3F24086EBADC94489066B5AD78089E2CF5C3491E90E790BB81A2B199C10E38` | None published | Baseline |

![OPNsense hash check showing MATCH](../assets/img/p0-opnsense-hash-match.png)
![TrueNAS hash check showing MATCH](../assets/img/p0-truenas-hash-match.png)
![Windows ISO baseline hashes](../assets/img/p0-windows-iso-hashes.png)

## Troubleshooting / lessons learned

| Problem | Cause | Fix |
| --- | --- | --- |
| `winget install` failed with `0x8a15000f` (data required by the source is missing), even after `winget source reset --force` | Damaged winget source data on the admin PC | Installed ShareX from the vendor installer. Repairing winget is left as a follow-up |
| ShareX behaved oddly and the notes file couldn't be written | The installer's location field had been set to the notes file path | Uninstalled from an admin prompt and reinstalled to `C:\Program Files\ShareX`. Now each installer's path is confirmed before clicking Install |
| Window captures saved with random names, and some were lost | ShareX has separate name patterns for region and window captures; only one had been changed | Set both patterns. A test capture and a folder listing now confirm the capture tool before a session relies on it |
| Captures went to the personal OneDrive Pictures folder | Windows Snipping Tool owned the Print Screen key | Turned off "Use the Print Screen key to open screen capture". Captures use ShareX hotkeys only |
| Lab passwords visible in full-screen captures | Passwords were briefly typed into a Notepad tab | Changed both affected passwords, deleted the captures and emptied the OneDrive recycle bin. Rule: passwords go straight into Bitwarden, and every screen is checked before capture |
| Outlook.com web sign-up was blocked ("unusual activity") | Microsoft's fraud filter | Created the mailbox from the Outlook mobile app instead |
| GitHub sign-up failed ("Email domain could not be verified") | GitHub paused new accounts using Outlook.com addresses | Used the existing portfolio account with its email kept private |

## References

- [OPNsense download](https://opnsense.org/download/) and [OPNsense 26.7 release notes](https://docs.opnsense.org/releases/CE_26.7.html)
- [TrueNAS 25.10.8 release files](https://download.truenas.com/TrueNAS-SCALE-Goldeye/25.10.8/)
- [Windows Server 2025 evaluation](https://www.microsoft.com/en-us/evalcenter/download-windows-server-2025) and [Windows 11 Enterprise evaluation](https://www.microsoft.com/en-us/evalcenter/download-windows-11-enterprise)
- [Get-FileHash (Microsoft Learn)](https://learn.microsoft.com/powershell/module/microsoft.powershell.utility/get-filehash)
- [Bitwarden two-step login](https://bitwarden.com/help/setup-two-step-login/)
- [Cloudflare Registrar](https://developers.cloudflare.com/registrar/)
- [Veeam Backup & Replication Community Edition](https://www.veeam.com/products/free/backup-recovery.html)
