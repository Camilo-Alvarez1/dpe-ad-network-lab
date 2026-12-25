# Virtual Switching

> **Session:** S2 · **Date:** Dec 20, 2026 (early; planned Jan 6; open item added Dec 24) · **Status:** Complete (on the interim host)

## Summary

Hyper-V virtual switching connects Desert Peak Engineering's virtual machines to the physical network. One external switch, `vSwitch-LAB`, rides the host's Ethernet port into the trunk on DPE-SW01 port 8. Each VM adapter gets a VLAN ID, so a server, a workstation and a guest device stay separated even though they share one cable. The firewall's LAN adapter is the only one in trunk mode: it receives all five VLANs and routes between them.

Until MG1 this runs on **Desktop-76**, the interim Hyper-V host ([ADR-004](../01-design/adr/adr-004-interim-host.md)). DPE-HV01 uses the same `vSwitch-LAB` name, so imported VMs reconnect on their own. One adapter needs an edit in MG1: DPE-FW01's WAN moves from the Default Switch to `vSwitch-WAN`.

Related: [ADR-002: VLAN and IP design](../01-design/adr/adr-002-vlan-ip-design.md) · [IP Plan](../01-design/ip-plan.md) · [Physical Switch](physical-switch.md) · [Firewall Traffic Matrix](firewall-matrix.md)

![Virtual switching: Desktop-76 hosts vSwitch-LAB on its Ethernet port, trunked to DPE-SW01 port 8. The host adapter is access VLAN 10 at 10.10.10.49, DPE-FW01's LAN-TRUNK adapter carries VLANs 10, 20, 30, 40 and 99, and the planned VMs get access VLANs 20, 10 and 30. FW01's WAN uses the Default Switch, NATed through the host's Wi-Fi.](../assets/diagrams/virtual-switching.drawio.svg)

## Design decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Switch type | One **external** switch, `vSwitch-LAB`, on the NIC cabled to the trunk | VMs must reach the physical switch and real devices on the access ports. One switch with VLAN IDs beats one switch per VLAN. |
| Host access | `-AllowManagementOS`, host adapter **access VLAN 10** | The host keeps its management address on the lab NIC. The trunk drops untagged frames, so the host must tag VLAN 10. |
| VLAN tagging | VLAN ID set on each VM adapter (access mode) | The VM's OS needs no VLAN configuration, and a VM can't jump to another VLAN by changing its own settings. |
| Firewall LAN | DPE-FW01 `LAN-TRUNK` in **trunk mode**, allowed 10, 20, 30, 40, 99, native VLAN 0 | The firewall is the router for every VLAN, so it needs all of them. Native 0 means no untagged VLAN: only the five lab VLANs pass. |
| Firewall WAN (interim) | Hyper-V **Default Switch** (NAT through Desktop-76's Wi-Fi) | Free, no second NIC needed, and the home network isn't touched. Moves to `vSwitch-WAN` on DPE-HV01 NIC 2 in MG1 ([ADR-004](../01-design/adr/adr-004-interim-host.md)). |
| Switch names | `vSwitch-LAB` (and later `vSwitch-WAN`) on both hosts | Export/import keeps each adapter's switch name. Matching names mean every `vSwitch-LAB` adapter reconnects after MG1. Only DPE-FW01's WAN has to be remapped, because the interim host uses the Default Switch for it. |
| VM storage | `C:\Lab\vms` (config) and `C:\Lab\vms\vhds` (disks) | Keeps every lab VM in one known folder instead of the hidden `C:\ProgramData` default. MG1 exports go to `C:\Lab\vm-exports`. |
| FW01 VM settings | Gen 2, Secure Boot off, 2 vCPU, **static** 4 GB, automatic checkpoints off | OPNsense (FreeBSD) doesn't boot with the Microsoft Secure Boot template and doesn't support dynamic memory well. A firewall should never be rolled back by a checkpoint nobody chose. |

### VLAN assignment per adapter

| Adapter | Switch | Mode | VLAN(s) | Session |
| --- | --- | --- | --- | --- |
| Desktop-76 host (`vEthernet (vSwitch-LAB)`) | vSwitch-LAB | Access | 10 | S2 |
| DPE-FW01 `LAN-TRUNK` | vSwitch-LAB | Trunk | 10, 20, 30, 40, 99 | S2 (OS in S3) |
| DPE-FW01 `WAN` | Default Switch (interim) | Untagged | None | S2 |
| DPE-TEST01 (temporary test VM) | vSwitch-LAB | Access | 10, 20, 30, 40 or 99, set by the test script | S4 |
| DPE-DC01 | vSwitch-LAB | Access | 20 | S5 |
| DPE-ADM01 | vSwitch-LAB | Access | 10 | S9 |
| DPE-WS01, DPE-WS02 | vSwitch-LAB | Access | 30 | S9 |
| DPE-FS01, DPE-NAS01, DPE-BKP01 | vSwitch-LAB (on DPE-HV01) | Access | 20 | W1, W2 |

## Configuration

All commands ran in PowerShell on Desktop-76. Steps 4 and 5 ran in an elevated window.

1. Recorded the starting state: one Ethernet adapter (Realtek 2.5GbE) at `10.10.10.49` on switch port 5, only the built-in Default Switch, no VMs.

    ```powershell
    Get-NetAdapter | Sort-Object Name | Format-Table Name, InterfaceDescription, Status, LinkSpeed -AutoSize
    Get-NetIPAddress -AddressFamily IPv4 | Format-Table InterfaceAlias, IPAddress, PrefixLength -AutoSize
    Get-VMSwitch | Format-Table Name, SwitchType, NetAdapterInterfaceDescription -AutoSize
    ```

    ![Starting state: Ethernet at 10.10.10.49, Wi-Fi on the home LAN, only the Default Switch, no VMs](../assets/img/s2-baseline-before.png)

2. Created the external switch while the cable was still on port 5. Windows moved the static address to the new host adapter on its own.

    ```powershell
    New-VMSwitch -Name "vSwitch-LAB" -NetAdapterName "Ethernet" -AllowManagementOS $true -Notes "DPE lab trunk: Desktop-76 Ethernet to DPE-SW01 port 8 (tagged 10,20,30,40,99). Interim host per ADR-004; same name on DPE-HV01 NIC 1 after MG1."
    ```

    ![vSwitch-LAB is External on the Realtek NIC, 10.10.10.49 is on vEthernet (vSwitch-LAB) and DPE-SW01 still answers](../assets/img/s2-vswitch-lab-created.png)

3. Tagged the host adapter as VLAN 10, then moved the cable from port 5 (access) to port 8 (trunk).

    ```powershell
    Set-VMNetworkAdapterVlan -ManagementOS -VMNetworkAdapterName "vSwitch-LAB" -Access -VlanId 10
    Test-Connection 10.10.10.2 -Count 4
    ```

    ![Host adapter in access mode on VLAN 10 and four replies from DPE-SW01 through the trunk](../assets/img/s2-host-vlan10-port8-ping.png)

    ![Back of DPE-SW01: Desktop-76's cable in port 8 (the trunk), port 5 now empty](../assets/img/s2-photo-port8-cable.jpg)

    ![Front of DPE-SW01: the port 8 link LED lit](../assets/img/s2-photo-port8-link-led.jpg)

4. Pointed Hyper-V's default storage at the Lab folders.

    ```powershell
    New-Item -ItemType Directory -Force -Path C:\Lab\vms, C:\Lab\vms\vhds, C:\Lab\vm-exports | Out-Null
    Set-VMHost -VirtualMachinePath C:\Lab\vms -VirtualHardDiskPath C:\Lab\vms\vhds
    ```

    ![Hyper-V default paths set to C:\Lab\vms and C:\Lab\vms\vhds, with 578 GB free on C:](../assets/img/s2-hyperv-vm-paths.png)

5. Created the DPE-FW01 VM shell with a WAN adapter and a trunk-mode LAN adapter. The VM stays off until OPNsense is installed in S3.

    ```powershell
    New-VM -Name "DPE-FW01" -Generation 2 -MemoryStartupBytes 4GB -Path C:\Lab\vms -NewVHDPath C:\Lab\vms\vhds\DPE-FW01.vhdx -NewVHDSizeBytes 20GB -SwitchName "Default Switch"
    Set-VM -Name "DPE-FW01" -ProcessorCount 2 -StaticMemory -AutomaticCheckpointsEnabled $false -AutomaticStartAction Nothing -AutomaticStopAction ShutDown -Notes "DPE-FW01 OPNsense firewall. WAN = Default Switch (interim NAT via Desktop-76 Wi-Fi, ADR-004; moves to vSwitch-WAN in MG1). LAN-TRUNK = vSwitch-LAB trunk 10,20,30,40,99. OS installed in S3."
    Set-VMFirmware -VMName "DPE-FW01" -EnableSecureBoot Off
    Rename-VMNetworkAdapter -VMName "DPE-FW01" -Name "Network Adapter" -NewName "WAN"
    Add-VMNetworkAdapter -VMName "DPE-FW01" -Name "LAN-TRUNK" -SwitchName "vSwitch-LAB"
    Set-VMNetworkAdapterVlan -VMName "DPE-FW01" -VMNetworkAdapterName "LAN-TRUNK" -Trunk -AllowedVlanIdList "10,20,30,40,99" -NativeVlanId 0
    ```

    ![DPE-FW01: Gen 2, 2 vCPU, static 4 GB, Secure Boot off; WAN untagged on the Default Switch; LAN-TRUNK in trunk mode with VLANs 0,10,20,30,40,99; host adapter access VLAN 10](../assets/img/s2-fw01-trunk-adapter.png)

6. Drew the virtual switching diagram in draw.io and exported it as an editable `.drawio.svg` (zoom 100%, border 10, diagram copy included).

    ![The virtual switching diagram open in draw.io](../assets/img/s2-virtual-switching-drawio.png)

## Validation

| Test | Expected | Actual |
| --- | --- | --- |
| `Get-VMSwitch vSwitch-LAB` | External, bound to the Realtek NIC, management OS on | ✅ External, Realtek Gaming 2.5GbE, `AllowManagementOS: True` |
| Host address after creating the switch | `10.10.10.49/24` on `vEthernet (vSwitch-LAB)` | ✅ Moved automatically |
| `Test-Connection 10.10.10.2` from port 8 | Replies through the trunk | ✅ 4 of 4 replies, 3–7 ms |
| DPE-SW01 `show interface status gigabitEthernet 1/0/8` | Link up | ✅ LinkUp, 1000M, Full |
| DPE-SW01 `show interface switchport gigabitEthernet 1/0/8` | Tagged 10, 20, 30, 40, 99; not in VLAN 1 | ✅ General, tagged in all five, ingress checking on |
| DPE-SW01 `show mac address-table vlan 10` | The host's MAC learned on Gi1/0/8 | ✅ One dynamic entry on Gi1/0/8 |
| `Get-VMNetworkAdapterVlan -VMName DPE-FW01` | `LAN-TRUNK` Trunk 10, 20, 30, 40, 99; `WAN` untagged | ✅ Trunk `0,10,20,30,40,99` (0 = no native VLAN) |
| `Get-VMNetworkAdapterVlan -ManagementOS` | Host adapter access 10 | ✅ Access 10 |

![DPE-SW01 over SSH: port 8 up, tagged in VLANs 10 to 99, and one MAC learned on VLAN 10 through Gi1/0/8 (MAC blurred)](../assets/img/s2-sw01-trunk-port8.png)

This closes the trunk test that D2 left open: a Hyper-V host on port 8 sends tagged VLAN 10 frames and the switch accepts them. S4 then tested VLANs 20, 30, 40 and 99 through DPE-FW01, but the test VM sat on the same virtual switch as the firewall, so that traffic never used the cable.

!!! note "Port 8's description"
    Port 8 still reads `TRUNK to DPE-HV01 NIC1 (10,20,30,40,99)`. That's where it ends up after MG1, so the switch config doesn't change twice. Until then, Desktop-76 is the device on port 8, and port 5 is empty.

## Open items

| Item | Closes in |
| --- | --- |
| VLANs 30, 40 and 99 proven over the real cable, with a laptop on switch ports 3, 1 and 4. VLAN 20 has no access port, so only VMs use it. | S7 |

## Troubleshooting / lessons learned

- **Expect the ping to drop between tagging and moving the cable.** Port 5 is an access port, so once the host tags VLAN 10, port 5 drops its frames until the cable reaches the trunk. Tag first, then move, then test.
- **Creating an external switch moves the host's IP.** Windows carried the static `10.10.10.49` from `Ethernet` to `vEthernet (vSwitch-LAB)`. Always check, because if it doesn't move, the host loses its lab address.
- **Build on the NIC the session isn't using.** Internet and remote access stayed on Wi-Fi, so creating the switch on Ethernet never cut off the session.
- **`NativeVlanId 0` shows up as `0` in the VLAN list.** That isn't VLAN 0 traffic; it means the trunk has no untagged VLAN.
- **Check the VM configuration version for MG1.** DPE-FW01 is version 12.0, which Windows Server 2025 supports, so the import won't need a downgrade.
- **draw.io exports next to the source file by default.** Check the save folder in the export dialog, or move the `.drawio.svg` into `docs/assets/diagrams` afterward.

## References

- [Create a virtual switch for Hyper-V virtual machines (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/get-started/create-a-virtual-switch-for-hyper-v-virtual-machines)
- [New-VMSwitch (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/hyper-v/new-vmswitch)
- [Set-VMNetworkAdapterVlan (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/hyper-v/set-vmnetworkadaptervlan)
- [Set-VMHost (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/hyper-v/set-vmhost)
- [Best practices for running FreeBSD on Hyper-V (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/best-practices-for-running-freebsd-on-hyper-v)
- [ADR-004: Interim Hyper-V host](../01-design/adr/adr-004-interim-host.md)
