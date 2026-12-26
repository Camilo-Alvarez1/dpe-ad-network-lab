# Firewall (DPE-FW01)

> **Session:** S3 · **Date:** Dec 20 and 22, 2026 (early; planned Jan 7) · **Status:** Complete (on the interim host)

## Summary

DPE-FW01 is Desert Peak Engineering's firewall and router. It runs OPNsense in a Hyper-V VM and is the default gateway (`10.10.x.1`) for all five VLANs: management, servers, users, print/VoIP and guest. Every packet that moves between VLANs, or out to the internet, passes through it, which is what makes the [firewall rules](firewall-rules.md) enforceable.

Until MG1 it runs on **Desktop-76**, the interim Hyper-V host, with its WAN on the Hyper-V Default Switch ([ADR-004](../01-design/adr/adr-004-interim-host.md)). After MG1 the WAN moves to `vSwitch-WAN` on DPE-HV01's second NIC, cabled to the home router.

Related: [ADR-002: VLAN and IP design](../01-design/adr/adr-002-vlan-ip-design.md) · [IP Plan](../01-design/ip-plan.md) · [Virtual Switching](virtual-switching.md) · [Firewall Traffic Matrix](firewall-matrix.md)

## Design decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Platform | OPNsense 26.7 (updated to **26.7.11p3**) in a Gen 2 VM | Free, open source, full stateful firewall with VLANs, DHCP relay and a clean web GUI. Stays virtual so the lab needs no extra hardware. |
| Install media check | SHA-256 of the downloaded image against the published checksum file before booting it | A firewall built from a tampered or corrupted image can't be trusted. |
| File system | **ZFS** (single-disk stripe, pool `zroot`) | OPNsense's default; handles sudden power-offs better than UFS, and the host is shut down after sessions. |
| Interface layout | `hn0` = WAN; `hn1` = trunk parent with five VLAN interfaces (`hn1_vlan10` … `hn1_vlan99`); `hn1` itself unassigned | Matches the Hyper-V design: WAN adapter untagged, `LAN-TRUNK` carries tagged VLANs 10, 20, 30, 40, 99 ([Virtual Switching](virtual-switching.md)). |
| Interface names | MGMT, SERVERS, USERS, PRINTVOIP, GUEST | Names match the [IP Plan](../01-design/ip-plan.md), so the rules read in plain words instead of `opt1`–`opt4`. |
| Gateway addresses | `10.10.<VLAN>.1/24` on every VLAN | The `.1` gateway convention from ADR-002. |
| DHCP on the firewall | **Off** on every interface for now | From S7, DPE-DC01 serves VLANs 10, 30 and 40 and the firewall relays their requests to it. The firewall serves GUEST itself, so guests never reach the domain controller ([ADR-002](../01-design/adr/adr-002-vlan-ip-design.md)). |
| WAN addressing | DHCP | Interim: the Default Switch's NAT gives `172.18.x.x`. After MG1: the home router gives a `192.168.0.x` address. No change needed on the firewall. |
| Block RFC1918 on WAN | **Off** (bogons stay blocked) | Both upstream networks (Default Switch now, home LAN after MG1) are private ranges. Blocking them would cut the WAN off. |
| DNS | Unbound resolver on, WAN-provided DNS servers allowed, DNSSEC off for now | Gives the firewall working name resolution today. DPE-DC01 has run DNS since S5, and DNS setup is finished in S6; DNSSEC is revisited with the DNS design in S6. |
| Identity | Hostname `DPE-FW01`, domain `ad.desertpeakeng.com`, time zone America/Los_Angeles | Naming standard and [ADR-003](../01-design/adr/adr-003-ad-domain-name.md). FQDN `DPE-FW01.ad.desertpeakeng.com`. |
| Time | NTP with the default `0–3.opnsense.pool.ntp.org` servers | Firewall logs need correct timestamps. Since S5, DPE-DC01 uses the firewall as its time source ([DC01 Build](../03-identity/dc1-build.md)); the rules allow no other. |
| Admin access | Web GUI over HTTPS only, reached from MGMT (VLAN 10). Root password in Bitwarden. | Interfaces added after the wizard start with no pass rules, so only MGMT reaches the GUI. Since S4, a named admin account is used day to day and `root` is kept for emergencies. |
| Config backup | Full XML kept privately; a scrubbed copy is published | The full file holds the root password hash and the GUI's private key. The scrubbed copy shows the whole configuration with secrets replaced by `REDACTED`. |

!!! note "Rules were added in S4"
    S3 built interfaces, not policy. The rules are now in place and tested: see [Firewall Rules](firewall-rules.md). At the end of S3, MGMT still had OPNsense's default "allow LAN to any" rule, and the other four VLANs had no pass rules at all (everything from them was dropped).

### Interfaces

| Interface | Device | VLAN | Address | Role |
| --- | --- | --- | --- | --- |
| WAN | `hn0` | Untagged | DHCP (`172.18.161.85/20`, gateway `172.18.160.1`, interim) | Upstream, NAT to the internet |
| MGMT (lan) | `hn1_vlan10` | 10 | `10.10.10.1/24` | Infrastructure and admin |
| SERVERS (opt1) | `hn1_vlan20` | 20 | `10.10.20.1/24` | DC, file server, NAS, backup |
| USERS (opt2) | `hn1_vlan30` | 30 | `10.10.30.1/24` | Workstations |
| PRINTVOIP (opt3) | `hn1_vlan40` | 40 | `10.10.40.1/24` | Printers and phones |
| GUEST (opt4) | `hn1_vlan99` | 99 | `10.10.99.1/24` | Internet-only guests |

## Configuration

Steps 1 to 4 ran in PowerShell on Desktop-76; steps 5 and 6 at the VM console; steps 7 to 12 in the OPNsense web GUI, plus the PowerShell scrub in step 12.

1. Verified the OPNsense image against the published checksum before using it.

    ```powershell
    $expected = '95cafedda6d5b22ce832e249dc2309110fbee19f813ad78cf28bb3d387186bfb'
    $actual = (Get-FileHash C:\Lab\iso\opnsense\OPNsense-26.7-dvd-amd64.iso.bz2 -Algorithm SHA256).Hash.ToLower()
    if ($actual -eq $expected) { 'MATCH' } else { 'MISMATCH - do not use this file' }
    ```

    ![SHA-256 of the OPNsense 26.7 DVD image matches the published checksum](../assets/img/s3-iso-checksum-match.png)

2. Installed 7-Zip (free) to `C:\Program Files\7-Zip` and extracted the ISO next to the compressed image.

    ```powershell
    & 'C:\Program Files\7-Zip\7z.exe' e C:\Lab\iso\opnsense\OPNsense-26.7-dvd-amd64.iso.bz2 -oC:\Lab\iso\opnsense
    ```

    ![7-Zip reports Everything is Ok and the 2.1 GB ISO sits next to the image and checksum file](../assets/img/s3-iso-extracted.png)

3. Saved the root password in Bitwarden (`DPE-FW01 - OPNsense root`, folder `Rock 1 - DPE Lab`) before the installer asked for it.

4. Attached the ISO to the VM shell from S2, made the DVD the first boot device and started the VM.

    ```powershell
    Add-VMDvdDrive -VMName DPE-FW01 -Path C:\Lab\iso\opnsense\OPNsense-26.7-dvd-amd64.iso
    Set-VMFirmware -VMName DPE-FW01 -FirstBootDevice (Get-VMDvdDrive -VMName DPE-FW01)
    Start-VM -Name DPE-FW01
    ```

    ![The DVD with the OPNsense ISO is first in the boot order, Secure Boot is off and DPE-FW01 is running](../assets/img/s3-dvd-boot-order.png)

    ![OPNsense 26.7 live image booted on Hyper-V Gen 2, waiting at the login prompt](../assets/img/s3-live-image-boot.png)

5. Installed to the 20 GB disk: login `installer`, default keymap, **Install (ZFS)**, pool `zroot`, **stripe** on `da0`, root password, then ejected the DVD before rebooting.

    ```powershell
    Set-VMDvdDrive -VMName DPE-FW01 -Path $null
    ```

    ![Final Configuration screen: root password and Complete Install](../assets/img/s3-installer-final-config.png)

6. At the console, matched the adapters by MAC (`Get-VMNetworkAdapter -VMName DPE-FW01`: WAN = `hn0`, LAN-TRUNK = `hn1`), then used option 1 to create VLANs 10, 20, 30, 40 and 99 on `hn1` and assign WAN = `hn0`, LAN = `hn1_vlan10`, OPT1–OPT4 = `hn1_vlan20`/`30`/`40`/`99`. Option 2 set LAN to `10.10.10.1/24` with no DHCP server and the GUI on HTTPS.

    ![Console after assignment: LAN on hn1_vlan10 at 10.10.10.1/24, OPT1 to OPT4 on the other VLANs, WAN on hn0 with a DHCP address](../assets/img/s3-console-interfaces-assigned.png)

    ```powershell
    Test-Connection 10.10.10.1 -Count 4
    ```

    ![Desktop-76 gets four replies from 10.10.10.1 over VLAN 10 through trunk port 8](../assets/img/s3-host-ping-gateway.png)

7. Ran the setup wizard at `https://10.10.10.1` (**System → Wizard**): hostname, domain, time zone and DNS options.

    ![Wizard general information: hostname DPE-FW01, domain ad.desertpeakeng.com, time zone America/Los_Angeles, Unbound resolver on](../assets/img/s3-wizard-general.png)

    WAN: DHCP, **Block RFC1918 Private Networks off**, bogons blocked.

    ![Wizard WAN page: DHCP, RFC1918 blocking off, bogon blocking on](../assets/img/s3-wizard-wan.png)

    LAN: `10.10.10.1/24`, DHCP server off. Multi-WAN, DHCP/DNS registration and IPsec options off. Root password fields left empty to keep the one set at install.

    ![Wizard LAN page: 10.10.10.1/24 with the DHCP server off](../assets/img/s3-wizard-lan.png)

    ![Dashboard after the wizard: DPE-FW01.ad.desertpeakeng.com, OPNsense 26.7, WAN gateway active](../assets/img/s3-dashboard-after-wizard.png)

8. Under **Interfaces → [LAN]/[OPT1–4]**, enabled each interface, named it (MGMT, SERVERS, USERS, PRINTVOIP, GUEST), set **Static IPv4** with the `10.10.<VLAN>.1/24` address, IPv6 None, and left private/bogon blocking off on these internal interfaces.

    ![Interfaces overview: MGMT, SERVERS, USERS, PRINTVOIP and GUEST up on VLANs 10 to 99 with their gateway addresses; WAN on DHCP (IPv6 link-local hidden)](../assets/img/s3-interfaces-overview.png)

9. Tested internet access from the firewall itself (**Interfaces → Diagnostics → Ping**), by IP and by name.

    ![Ping jobs from DPE-FW01: 1.1.1.1 and opnsense.org both reply with 0% loss](../assets/img/s3-wan-ping-tests.png)

10. Updated the firmware (**System → Firmware → Status → Check for updates**, then **Updates → Update**): 135 packages, 26.7 → 26.7.11p3, one reboot. A second check found nothing new.

    ![135 updates available before the upgrade](../assets/img/s3-firmware-updates-available.png)

    ![Firmware status after the upgrade: version 26.7.11p3, checked again with no updates](../assets/img/s3-firmware-status-after.png)

11. Confirmed NTP (**Services → Network Time → Status**). It took a few minutes after boot to pick an active peer.

    ![NTP status: active peer 99.28.14.242, stratum 1, offset +1.3 ms](../assets/img/s3-ntp-synced.png)

12. Exported the configuration (**System → Configuration → Backups → Download configuration**, RRD data excluded, not encrypted) to the private `C:\Lab\exports`, then made the scrubbed copy published here.

    ![Backups page used for the export](../assets/img/s3-config-backup-page.png)

    ```powershell
    $src = 'C:\Lab\exports\dpe-fw01-config-2026-12-22.xml'
    $dst = 'C:\Lab\exports\dpe-fw01-config-2026-12-22.scrubbed.xml'
    [xml]$x = Get-Content $src -Raw
    foreach ($n in 'password','prv','authorizedkeys','apikeys','key','secret','privatekey','psk','otp_seed') {
      foreach ($node in $x.SelectNodes("//$n")) { if ($node.InnerText) { $node.InnerText = 'REDACTED' } }
    }
    $x.Save($dst)
    Select-String -Path $dst -Pattern '\$2[aby]\$','PRIVATE KEY','([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}'
    ```

    Scrubbed backup: [dpe-fw01-config-2026-12-22.scrubbed.xml](configs/dpe-fw01-config-2026-12-22.scrubbed.xml)

## Validation

| Test | Expected | Actual |
| --- | --- | --- |
| SHA-256 of `OPNsense-26.7-dvd-amd64.iso.bz2` | Matches the published checksum | ✅ MATCH |
| `Test-Connection 10.10.10.1` from Desktop-76 (VLAN 10, trunk port 8) | Replies | ✅ 4 of 4, 0 ms |
| Interfaces overview | Five VLAN interfaces up with `10.10.x.1/24` | ✅ MGMT, SERVERS, USERS, PRINTVOIP, GUEST all up |
| WAN address | DHCP lease from the Default Switch | ✅ `172.18.161.85/20`, gateway `172.18.160.1` |
| Ping `1.1.1.1` from DPE-FW01 | Replies | ✅ 0% loss, 28 ms |
| Ping `opnsense.org` from DPE-FW01 | Name resolves, replies | ✅ 21 of 21, 0% loss |
| Firmware check after update | No updates pending | ✅ 26.7.11p3, "There are no updates available" |
| NTP status | An active peer | ✅ 99.28.14.242, stratum 1, offset +1.3 ms |
| Scrubbed backup | No password hash, private key or MAC left | ✅ 2 fields `REDACTED`, pattern search empty |

VLAN 10 is proven end to end (host → switch trunk → firewall). VLANs 20, 30, 40 and 99 were tested in S4 from DPE-TEST01, a VM on the same virtual switch ([Firewall Rules](firewall-rules.md#validation)). Their first test over the real cable is an [open item](virtual-switching.md#open-items).

## Troubleshooting / lessons learned

- **Screenshot keys reach the VM.** While the console window had the keyboard, a screenshot key press (and later **Action → Ctrl+Alt+Delete**) restarted the VM mid-install. With the DVD still first in the boot order, it came back in the live image. Fix: no captures during the installer, and press **Ctrl+Alt+Left Arrow** to release the keyboard before **Alt+Print Screen** on a VM window.
- **"Pool name cannot be empty" / "zroot is already taken".** On the reinstall, the pool from the first attempt still existed and the name field got cleared. Fix: set the name back to `zroot` and confirm; the install overwrites the disk.

    ![ZFS Configuration on the reinstall: zroot is already taken, confirm the name to reuse it](../assets/img/s3-zfs-pool-name-taken.png)
- **Clipboard → Type clipboard text does nothing.** It doesn't work with OPNsense (FreeBSD) on a Gen 2 VM, even for plain test text, and it isn't a Windows permissions problem. Fix: type console passwords by hand once; everything after the install happens in the web GUI or SSH, where normal paste works.
- **Console keys stop responding.** A known FreeBSD issue on Gen 2 Hyper-V. Fix: close the VM window and reconnect from Hyper-V Manager (the VM keeps running).
- **Rebooting with the ISO attached boots the installer again.** Eject the DVD (`Set-VMDvdDrive -Path $null`) before choosing reboot.
- **The live image guesses interfaces.** It set LAN = `hn0` and WAN = `hn1`, the reverse of the Hyper-V layout. Match MAC addresses (`Get-VMNetworkAdapter`) against the console list before assigning.
- **The web GUI refused the root password while the console accepted it.** A private browser window logged in fine. Likely a cached session from the earlier attempt; not confirmed.
- **NTP needs a few minutes.** Right after boot every server shows "Not Considered". Wait and refresh before calling it broken.
- **The update replaces the kernel.** 135 packages and a reboot; the GUI stops responding for a few minutes.

## References

- [OPNsense documentation: Installation and setup](https://docs.opnsense.org/manual/install.html)
- [OPNsense documentation: Initial configuration (setup wizard)](https://docs.opnsense.org/manual/install.html#initial-configuration)
- [OPNsense documentation: Virtual LANs](https://docs.opnsense.org/manual/other-interfaces.html#vlan)
- [OPNsense documentation: Firmware updates](https://docs.opnsense.org/manual/firmware.html)
- [OPNsense documentation: Configuration backups](https://docs.opnsense.org/manual/backups.html)
- [Best practices for running FreeBSD on Hyper-V (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/best-practices-for-running-freebsd-on-hyper-v)
- [FreeBSD bug 238095: console input freezes in Hyper-V Gen 2 VMs](https://bugs.freebsd.org/bugzilla/show_bug.cgi?id=238095)
- [ADR-004: Interim Hyper-V host](../01-design/adr/adr-004-interim-host.md)
