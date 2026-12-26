# Physical Switch (DPE-SW01)

> **Session:** D2 · **Date:** Dec 13, 2026 (clock and SSH screenshots retaken Dec 20; port map updated Dec 24; network time added in S5, Dec 25) · **Status:** Complete

## Summary

DPE-SW01 is the managed switch that joins physical devices to Desert Peak Engineering's VLANs. One trunk port carries all five VLANs, tagged, to the Hyper-V host. Access ports put a phone, a user laptop, a guest device, the admin PC and the server's BMC each on the right VLAN. The switch is managed only from VLAN 10 over HTTPS and SSH. It does no routing: every packet between VLANs goes through the DPE-FW01 firewall.

Related ADR: [ADR-002: VLAN and IP addressing design](../01-design/adr/adr-002-vlan-ip-design.md) · Port plan: [IP Plan](../01-design/ip-plan.md) · Wiring: [Network Topology](../01-design/topology.md)

## Device

| Item | Value |
| --- | --- |
| Name | DPE-SW01 |
| Model | TP-Link Omada SG2008P, hardware v3.36 (shown by the switch as "SG2008P 3.30"; sold as TL-SG2008P on the order) |
| Ports | 8x 1 GbE copper; PoE+ on ports 1–4 (62 W total) |
| Firmware | 3.30.6 Build 20260509 Rel.23533 (upgraded from 3.30.0) |
| Management | 10.10.10.2/24 on VLAN 10 (interface `MGMT`), default route to 10.10.10.1 |
| Access | HTTPS (443) and SSH v2 (22) only; HTTP and Telnet disabled |
| Admin account | `dpe-netadmin` (factory `admin` replaced at first login; password in Bitwarden) |

### Unboxing and placement

![Sealed Omada SG2008P retail box: 8-port Gigabit, 4 PoE+ ports, 62 W PoE budget](../assets/img/d2-photo-box-sealed.jpg)

![Box opened: switch, power adapter and power cord in the tray (box label with serial, MAC and device key blurred)](../assets/img/d2-photo-unboxed.jpg)

![DPE-SW01 powered on for the first time, power LED green](../assets/img/d2-photo-switch-powered.jpg)

![DPE-SW01 on its shelf in the home office with power and the admin PC's Ethernet connected](../assets/img/d2-photo-installed.jpg)

The trunk cable on port 8 went in during S2. The BMC cable on port 6 goes in during SV1.

## Design decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Inter-VLAN routing | **Off** on the switch (`no ip routing`) | DPE-FW01 is the only router, so every VLAN-to-VLAN flow passes the firewall rules. The switch has a single IP interface. |
| Management VLAN | VLAN 10 only; VLAN 1 has no IP interface | Management sits on the admin network, not on the default VLAN that every port starts in. |
| VLAN 1 | Holds only port 7, which is shut down | The switch requires every port to belong to at least one VLAN. A disabled port passes nothing, so VLAN 1 carries no traffic. |
| Trunk (port 8) | Tagged 10, 20, 30, 40, 99; not a member of VLAN 1 | Hyper-V tags every VM adapter. An untagged frame arriving on the trunk has no VLAN to land in and is dropped. |
| Management protocols | HTTPS + SSH v2; HTTP and Telnet off | HTTP and Telnet send credentials in clear text. |
| Factory reset | Skipped | New unit: the "Set Administrator" screen only appears at factory defaults, which proves the starting state. |
| Time | NTP from DPE-DC01 (`10.10.20.10`), checked every 12 hours, USA daylight saving on | Logs need the right time, and the switch forgets it without a source: it first booted in 2006. The [firewall rules](firewall-matrix.md) let VLAN 10 get time only from DPE-DC01. Set in S5; until then the clock came from the admin PC. |

## Port map

The table shows the switch as it is configured today. Planned changes are listed below it.

| Port | VLAN | Mode | PoE | Description on the switch | Connected today |
| --- | --- | --- | --- | --- | --- |
| 1 | 40 PRINT/VOIP | Access, PVID 40 | Yes | `V40 PRINT-VOIP access (PoE)` | Nothing |
| 2 | 40 PRINT/VOIP | Access, PVID 40 | Yes | `V40 PRINT-VOIP access (PoE)` | Nothing |
| 3 | 30 USERS | Access, PVID 30 | Yes | `V30 USERS access (PoE)` | Nothing |
| 4 | 99 GUEST | Access, PVID 99 | Yes | `V99 GUEST access (PoE)` | Nothing |
| 5 | 10 MGMT | Access, PVID 10 | No | `V10 MGMT admin PC` | Nothing |
| 6 | 10 MGMT | Access, PVID 10 | No | `V10 MGMT HV01 BMC` | Nothing |
| 7 | 1 (default) | **Shut down** | No | `UNUSED - shut down` | Nothing |
| 8 | 10, 20, 30, 40, 99 | Trunk, all tagged | No | `TRUNK to DPE-HV01 NIC1 (10,20,30,40,99)` | Desktop-76 (interim host) |

The port 8 trunk was tested in [S2](virtual-switching.md#validation). Its description already names DPE-HV01, which takes the port in MG1.

### Planned changes

| Port | Planned | When |
| --- | --- | --- |
| 1 | Desk phone | Future |
| 2 | Trunk to DPE-AP01: VLAN 10 untagged (PVID 10), VLANs 30, 40 and 99 tagged ([ADR-005](../01-design/adr/adr-005-wifi-by-vlan.md)) | Stretch goal, after S7 |
| 3 | Test laptop or DPE-PC01 | S7 tests; DPE-PC01 is a stretch goal |
| 4 | Guest test device | S7 tests |
| 5 | Desktop-76 as the admin PC | MG1 |
| 6 | DPE-HV01 BMC | SV1 |
| 7 | Untagged member of a parking VLAN (999, no IP interface, not on the trunk), still shut down until a plotter or copier exists | S11 |
| 8 | DPE-HV01 NIC 1 | MG1 |

## Configuration

All steps were done in D2, in the web UI, from the admin PC (then on port 5). The CLI equivalents come from the exported running config.

### 1. First connection without touching the home network

The switch's fallback address, 192.168.0.1, is also the home router's address. The switch was never connected to the home network. The admin PC reached it over a direct cable with Wi-Fi turned off:

```powershell
Disable-NetAdapter -Name "Wi-Fi" -Confirm:$false
New-NetIPAddress -InterfaceAlias Ethernet -IPAddress 192.168.0.250 -PrefixLength 24
ping 192.168.0.1
```

At first login the switch forces a new administrator account; `dpe-netadmin` replaced `admin`.

![System Info at first login: firmware 3.30.0, factory name SG2008P (MAC and serial redacted)](../assets/img/d2-system-info-before.png)

### 2. Name and lab address

Device Name `DPE-SW01`, location `DPE lab - home office desk`, contact `DPE IT (lab admin)`. The admin PC got a second address, 10.10.10.49, *before* the switch moved, so the browser could follow it to 10.10.10.2.

```powershell
New-NetIPAddress -InterfaceAlias Ethernet -IPAddress 10.10.10.49 -PrefixLength 24
```

![Device Description set to DPE-SW01](../assets/img/d2-device-description.png)

![VLAN 1 interface changed to static 10.10.10.2/24 before Apply](../assets/img/d2-mgmt-ip-static.png)

Once the switch answered at 10.10.10.2, the temporary 192.168.0.250 address was removed and Wi-Fi turned back on.

### 3. Firmware 3.30.0 → 3.30.6

Downloaded from the Omada support site to `C:\Lab\firmware\sg2008p\`. The image file is `SG2008Pv3_en_3.30.6_[20260509-rel23533]_up.bin`, SHA256 `A01034C5409BD14C9066DB857D192807BDFE85788472ED12BB5778159C7A4E0D`.

![SG2008P(UN) V3.36 firmware list on the Omada download page](../assets/img/d2-firmware-download.png)

![Firmware Upgrade page with the .bin selected; the "Reboot using the backup image" box was left unticked](../assets/img/d2-firmware-upgrade-page.png)

!!! warning "Dual-image switch"
    The upgrade writes the new firmware to the **backup** image. With "Reboot the switch using the backup image after upgrading is completed" unticked, the switch keeps running the old image. Fix: **SYSTEM → System Tools → Boot Config**, set Next Startup Image = `image2.bin` and Backup = `image1.bin`, then reboot with "Save the current configuration before reboot" ticked. Image 1 stays as a rollback.

![Boot Config: next startup image2.bin (3.30.6), backup image1.bin (3.30.0)](../assets/img/d2-boot-config.png)

![System Info after the reboot: firmware 3.30.6 Build 20260509 (MAC and serial redacted)](../assets/img/d2-system-info-after.png)

### 4. VLANs and trunk

```text
vlan 10
 name "MGMT"
vlan 20
 name "SERVERS"
vlan 30
 name "USERS"
vlan 40
 name "PRINT-VOIP"
vlan 99
 name "GUEST"
interface gigabitEthernet 1/0/8
  description "TRUNK to DPE-HV01 NIC1 (10,20,30,40,99)"
  switchport general allowed vlan 10,20,30,40,99 tagged
  no switchport general allowed vlan 1
```

![VLAN table after creation: 1, 10, 20, 30, 40 and 99, port 8 tagged in all five lab VLANs](../assets/img/d2-vlan-list.png)

### 5. Access ports

Each access port is an untagged member of its VLAN, with a matching PVID, and is removed from VLAN 1. Example:

```text
interface gigabitEthernet 1/0/1
  description "V40 PRINT-VOIP access (PoE)"
  switchport general allowed vlan 40 untagged
  switchport pvid 40
  no switchport general allowed vlan 1
```

![PVIDs: ports 1-2 = 40, 3 = 30, 4 = 99, 5-6 = 10, 7-8 = 1](../assets/img/d2-port-pvid.png)

![Port descriptions on all eight ports, port 7 disabled](../assets/img/d2-port-descriptions.png)

### 6. Moving management to VLAN 10 without a lockout

10.10.10.2 can't sit on two VLAN interfaces at once, and the admin PC was connected through VLAN 1. The order used:

1. Park the VLAN 1 interface on a throwaway transit address, 172.31.255.2/24. The admin PC adds 172.31.255.49 first.
2. Create the VLAN 10 interface `MGMT` at 10.10.10.2/24.
3. Move the cable to port 6 (already VLAN 10) and prove 10.10.10.2 answers there.
4. From port 6: make port 5 untagged VLAN 10 with PVID 10, remove it from VLAN 1, delete the VLAN 1 interface, and move the cable back to port 5.
5. Remove the PC's transit address.

![Interface table mid-move: VLAN10 MGMT 10.10.10.2 next to VLAN1 on the transit address](../assets/img/d2-interface-transit.png)

![Final interface table: only VLAN10 MGMT 10.10.10.2; IPv4 routing disabled](../assets/img/d2-interface-mgmt-vlan10.png)

```text
no ip routing
ip route 0.0.0.0 0.0.0.0 10.10.10.1
interface vlan 10
  ip address 10.10.10.2 255.255.255.0
  description "MGMT"
```

![Static default route 0.0.0.0/0 via 10.10.10.1 on VLAN10](../assets/img/d2-default-route.png)

### 7. Lock down VLAN 1 and unused ports

Port 7 is disabled. Removing it from VLAN 1 is refused ("Ports cannot be removed from the default VLAN, because they are not member of any other VLAN"), so it stays in VLAN 1, shut down.

![VLAN 1 edit: only port 7 left as a member](../assets/img/d2-vlan1-port7-only.png)

### 8. Secure management

SSH v2 on (v1 off) with AES-CTR ciphers and SHA-2 MACs. HTTPS on. HTTP and Telnet off. `show` commands need privileged mode (`enable`).

![SSH Config: SSH enabled, protocol V2 only](../assets/img/d2-ssh-config.png)

![HTTP Config: HTTP disabled](../assets/img/d2-http-disabled.png)

### 9. Clock and config backup

In D2 the clock was set from the admin PC. The running config was exported to a private folder, and a scrubbed copy is published: [dpe-sw01-config-2026-12-13.scrubbed.cfg](configs/dpe-sw01-config-2026-12-13.scrubbed.cfg). The only secret in the export was the admin password hash, replaced with `<REDACTED>`.

![System Time after Apply: synchronized with the admin PC's clock, showing Dec 20, 2026](../assets/img/d2-system-time-synced.png)

In S5, once DPE-DC01 was running, the switch moved to network time:

1. **SYSTEM → System Info → System Time**: **Get Time from NTP Server**, time zone GMT-08:00, primary and secondary server `10.10.20.10`, update rate 12 hours. The secondary field repeats the same server because the lab has one domain controller.
2. **Daylight Saving Time**: enabled, predefined mode, USA.
3. **Save**, then a new export: [dpe-sw01-config-2026-12-25.scrubbed.cfg](configs/dpe-sw01-config-2026-12-25.scrubbed.cfg). Only the two time settings differ from the D2 config.

![System Time in S5: source is the NTP server 10.10.20.10](../assets/img/s5-switch-ntp.png)

![Daylight saving enabled with the USA profile](../assets/img/s5-switch-dst.png)

## Validation

| Test | Expected | Actual |
| --- | --- | --- |
| `Test-Connection 10.10.10.2` from port 5 (VLAN 10) | Replies | ✅ Replies, 3–15 ms |
| Internet from the admin PC over Wi-Fi with 10.10.10.49 on Ethernet | No conflict | ✅ `1.1.1.1` replies |
| SSH `ssh dpe-netadmin@10.10.10.2`, then `enable`, `show system-info` | Login, fw 3.30.6 | ✅ Login OK; `show system-info` reports firmware 3.30.6 Build 20260509 |
| `Test-NetConnection 10.10.10.2 -Port 443` / `-Port 22` | True / True | ✅ True / True |
| `-Port 23` (Telnet) | False | ✅ False |
| `curl.exe -s http://10.10.10.2` | No login page | ✅ Only a script redirect to `https://10.10.10.2:443` (HTTP management is off; port 80 serves the redirect) |
| Running config | `no ip routing`, `no ip http server`, `telnet disable`, port 7 `shutdown` | ✅ All present |
| Clock source (S5) | NTP server | ✅ NTP server, correct time |

![SSH session: show system-info after enable, firmware 3.30.6 and the synchronized clock (MAC and serial redacted)](../assets/img/d2-ssh-system-info-synced.png)

![Port tests: 80, 443 and 22 open; port 80 only redirects to HTTPS](../assets/img/d2-port-tests.png)

![Telnet port 23 closed](../assets/img/d2-telnet-closed.png)

The trunk was tested in S2 for VLAN 10, with Desktop-76 on port 8: see [Virtual Switching](virtual-switching.md#validation). The other VLANs are an [open item](#open-items).

## Troubleshooting / lessons learned

- **Factory IP = home gateway.** The fallback 192.168.0.1 matches the home router. Keep the switch off the home network and reach it over a direct cable with Wi-Fi off, then move it to the lab range right away.
- **Firmware didn't take after "Upgrade".** On this dual-image switch the new image lands in the backup slot unless the reboot box is ticked. Boot Config shows both versions.
- **Moving management VLANs** needs an overlap-free path: a transit address on the old interface, the new interface proven from a second port, then the flip.
- **The default VLAN can't be emptied** while a port belongs to no other VLAN. A shut-down port in VLAN 1 is the accepted state. A parking VLAN removes it entirely, and that is the [planned change](#planned-changes) for port 7.
- **`show` commands fail as "Bad command"** in user mode. Run `enable` first.
- **Port 80 still answers** with HTTP disabled, but only with a redirect page. Checking with `curl` proved no login is served over HTTP.

## Open items

| Item | Closes in |
| --- | --- |
| VLANs 30, 40 and 99 proven over the real cable, with a laptop on ports 3, 1 and 4 | S7 |

## References

- [Omada SG2008P support and firmware](https://support.omadanetworks.com/us/product/sg2008p/)
- SG2008P(UN) V3.30/3.36 3.30.6 release note (in the firmware download)
- "How to upgrade a TP-Link Omada Switch" (PDF in the firmware zip)
- [TP-Link configuration guide: Accessing the Switch](https://www.tp-link.com/us/configuration-guides/accessing_the_switch)
