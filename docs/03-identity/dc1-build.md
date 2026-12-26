# DC01 Build (DPE-DC01)

> **Session:** S5 · **Date:** Dec 25, 2026 (early, on the interim host) · **Status:** Complete (one `dcdiag` test to repeat in S6)

## Summary

DPE-DC01 is Desert Peak Engineering's first domain controller. It runs Active Directory for `ad.desertpeakeng.com`, so every staff member can have one account, managed in one place. It also runs the DNS that staff PCs use to find the domain, and it gives the network one trusted clock. The build is finished, and every check passes except one `dcdiag` test, which fails on an error that `dcdiag` itself logged.

Related: [ADR-003: AD domain name](../01-design/adr/adr-003-ad-domain-name.md) · [ADR-004: Interim host](../01-design/adr/adr-004-interim-host.md) · [AD Design](ad-design.md) · [IP Plan](../01-design/ip-plan.md) · [Firewall Traffic Matrix](../02-network/firewall-matrix.md)

## Design decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Domain | New forest `ad.desertpeakeng.com`, NetBIOS name `DPE` | A subdomain of a domain I own, so it never clashes with public DNS ([ADR-003](../01-design/adr/adr-003-ad-domain-name.md)). |
| Functional level | Windows Server 2025 for both forest and domain | No older domain controllers to support. |
| Operating system | Windows Server 2025 Standard Evaluation, Desktop Experience | Free for the lab, with the graphical tools on hand for learning and screenshots. |
| VM size | Gen 2, 2 vCPU, **static** 4 GB, 60 GB disk, automatic checkpoints off | Matches the [Inventory](../00-project/inventory.md). A domain controller should never be rolled back by a checkpoint nobody chose. |
| Network | VLAN 20, `10.10.20.10/24`, gateway `10.10.20.1` | The address in the [IP Plan](../01-design/ip-plan.md). Servers use static addresses. |
| DNS on DC01 itself | `10.10.20.10`, then `127.0.0.1` | It must find its own domain records. `1.1.1.1` was used only until promotion and is now the forwarder for internet names. |
| Time | DPE-FW01 (`10.10.20.1`) by NTP; Hyper-V time sync off inside the VM | Sign-in fails when clocks drift, so the domain needs one source. The firewall rules allow DC01 no other. |
| DSRM password | Its own password, different from Administrator, in Bitwarden | It is the way in when Active Directory won't start, so it can't depend on the domain. |
| How it was run | PowerShell Direct from the host (`Invoke-Command -VMName`) | Works without a network path to the VM, so it keeps working while the VM's own network settings change. |

## Configuration

All commands ran in an elevated PowerShell window on Desktop-76. `$dc` holds the Administrator sign-in for DPE-DC01, pasted from Bitwarden at a prompt.

1. Created the VM on `vSwitch-LAB` with its adapter in VLAN 20.

    ```powershell
    New-VM -Name "DPE-DC01" -Generation 2 -MemoryStartupBytes 4GB -Path C:\Lab\vms -NewVHDPath C:\Lab\vms\vhds\DPE-DC01.vhdx -NewVHDSizeBytes 60GB -SwitchName "vSwitch-LAB"
    Set-VM -Name "DPE-DC01" -ProcessorCount 2 -StaticMemory -AutomaticCheckpointsEnabled $false -AutomaticStartAction Nothing -AutomaticStopAction ShutDown -Notes "DPE-DC01 domain controller: AD DS, DNS, DHCP for ad.desertpeakeng.com. VLAN 20, 10.10.20.10. Built in S5 on Desktop-76 (interim host, ADR-004); moves to DPE-HV01 in MG1."
    Set-VMNetworkAdapterVlan -VMName "DPE-DC01" -Access -VlanId 20
    Add-VMDvdDrive -VMName "DPE-DC01" -Path "C:\Lab\iso\windows\26100.32230.260111-0550.lt_release_svc_refresh_SERVER_EVAL_x64FRE_en-us.iso"
    Set-VMFirmware -VMName "DPE-DC01" -FirstBootDevice (Get-VMDvdDrive -VMName "DPE-DC01")
    ```

    ![DPE-DC01: generation 2, 2 processors, static 4 GB, adapter in access mode on VLAN 20](../assets/img/s5-vm-created.png)

2. Installed Windows Server 2025 Standard Evaluation (Desktop Experience), ejected the installer image and confirmed the edition.

    ![Windows Server 2025 Standard Evaluation, installation type Server, build 26100](../assets/img/s5-windows-edition.png)

3. Set the time zone, static address and computer name, then restarted.

    ```powershell
    Invoke-Command -VMName DPE-DC01 -Credential $dc -ScriptBlock {
      Set-TimeZone -Id 'Pacific Standard Time'
      $nic = (Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1).Name
      New-NetIPAddress -InterfaceAlias $nic -IPAddress 10.10.20.10 -PrefixLength 24 -DefaultGateway 10.10.20.1 | Out-Null
      Set-DnsClientServerAddress -InterfaceAlias $nic -ServerAddresses 1.1.1.1
      Rename-Computer -NewName 'DPE-DC01' -Force
      Restart-Computer -Force
    }
    ```

    ![Name DPE-DC01, address 10.10.20.10, gateway 10.10.20.1, gateway and internet reachable](../assets/img/s5-name-ip-check.png)

4. Installed Windows updates, which brought the server to build 26100.34034.

    ![Build 26100.34034 with four updates listed](../assets/img/s5-patch-level.png)

5. Took a checkpoint, then installed the AD DS role.

    ```powershell
    Checkpoint-VM -Name DPE-DC01 -SnapshotName "DPE-DC01 - before AD DS (2026-12-25)"
    Invoke-Command -VMName DPE-DC01 -Credential $dc -ScriptBlock {
      Install-WindowsFeature AD-Domain-Services -IncludeManagementTools | Format-List Success, RestartNeeded, ExitCode | Out-String
    }
    ```

    ![Checkpoint "before AD DS" listed with its creation time](../assets/img/s5-checkpoint-before-ad-ds.png)

    ![AD DS role installed: Success True, no restart needed](../assets/img/s5-ad-ds-role-installed.png)

6. Pasted the DSRM password twice from Bitwarden into `$dsrm`, checked that both copies matched, and ran the readiness test before the real promotion.

    ```powershell
    Invoke-Command -VMName DPE-DC01 -Credential $dc -ScriptBlock {
      Test-ADDSForestInstallation -DomainName 'ad.desertpeakeng.com' -DomainNetbiosName 'DPE' -ForestMode 'Win2025' -DomainMode 'Win2025' -InstallDns:$true -CreateDnsDelegation:$false -SafeModeAdministratorPassword $using:dsrm -Force |
        Format-List Status, Message | Out-String
    }
    ```

    ![Readiness test: Success, with the expected DNS delegation warning](../assets/img/s5-forest-readiness-test.png)

    !!! note "The DNS delegation warning is expected"
        It asks for a record for `ad` in the public `desertpeakeng.com` zone. [ADR-003](../01-design/adr/adr-003-ad-domain-name.md) keeps internal names out of public DNS, so there is nothing to create.

7. Promoted the server, then restarted it from the host.

    ```powershell
    Invoke-Command -VMName DPE-DC01 -Credential $dc -ScriptBlock {
      Install-ADDSForest -DomainName 'ad.desertpeakeng.com' -DomainNetbiosName 'DPE' -ForestMode 'Win2025' -DomainMode 'Win2025' -InstallDns:$true -CreateDnsDelegation:$false -SafeModeAdministratorPassword $using:dsrm -NoRebootOnCompletion:$true -Force |
        Format-List Status, Message, RebootRequired | Out-String
    }
    Restart-VM -Name DPE-DC01 -Type Reboot -Force
    ```

    ![Promotion finished: Status Success, RebootRequired True](../assets/img/s5-forest-promotion.png)

8. Pointed DC01 at its own DNS. The sign-in is `DPE\Administrator` from here on.

    ```powershell
    Invoke-Command -VMName DPE-DC01 -Credential $dc -ScriptBlock {
      $nic = (Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1).Name
      Set-DnsClientServerAddress -InterfaceAlias $nic -ServerAddresses 10.10.20.10, 127.0.0.1
      Clear-DnsClientCache
      ipconfig /registerdns | Out-Null
    }
    ```

    ![DNS servers 10.10.20.10 and 127.0.0.1, forwarder 1.1.1.1, DC01 resolves its own name](../assets/img/s5-dns-client.png)

9. Set DPE-FW01 as the time source and turned off Hyper-V's time provider inside the VM.

    ```powershell
    Invoke-Command -VMName DPE-DC01 -Credential $dc -ScriptBlock {
      Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\W32Time\TimeProviders\VMICTimeProvider' -Name Enabled -Value 0
      w32tm /config "/manualpeerlist:10.10.20.1,0x8" /syncfromflags:manual /reliable:yes /update
      Restart-Service w32time
      Start-Sleep -Seconds 10
      w32tm /resync /rediscover
      Start-Sleep -Seconds 5
      w32tm /query /status
    }
    ```

10. Set DPE-SW01 to take its time from DC01. The steps and screenshots are on [Physical Switch](../02-network/physical-switch.md#9-clock-and-config-backup).

11. After the tests, removed the checkpoint. The disk merged back into `DPE-DC01.vhdx`, with no checkpoints left.

    ```powershell
    Remove-VMSnapshot -VMName DPE-DC01 -Name "DPE-DC01 - before AD DS (2026-12-25)"
    ```

Time now flows one way through the network:

```mermaid
flowchart LR
    NET(("Internet<br/>NTP pool")) --> FW["DPE-FW01<br/>10.10.20.1"]
    FW --> DC["DPE-DC01<br/>10.10.20.10"]
    DC --> SW["DPE-SW01<br/>10.10.10.2"]
    DC -.->|"S9"| WS["Domain PCs"]
    classDef srv fill:#E1ECF9,stroke:#1F5FA8,stroke-width:2px,color:#1E2B3C
    classDef mgmt fill:#EFE6F7,stroke:#6A3D9A,stroke-width:2px,color:#1E2B3C
    classDef usr fill:#E3F2E4,stroke:#2E7D32,stroke-width:2px,color:#1E2B3C
    classDef fw fill:#FFFFFF,stroke:#1E2B3C,stroke-width:3px,color:#1E2B3C
    classDef net fill:#F4F4F4,stroke:#8A8F96,stroke-width:2px,color:#1E2B3C
    class DC srv
    class SW mgmt
    class WS usr
    class FW fw
    class NET net
```

## Validation

| Check | Expected | Actual |
| --- | --- | --- |
| AD-01: `Get-ADDomain` | `ad.desertpeakeng.com`, `DPE`, Windows Server 2025 | ✅ `ad.desertpeakeng.com`, `DPE`, `Windows2025Domain`, forest `Windows2025Forest` |
| Services | NTDS, DNS, Kdc, Netlogon and ADWS running | ✅ All five running |
| Shares | SYSVOL and NETLOGON | ✅ Both shared |
| Name lookup | DC01 finds its own name | ✅ `10.10.20.10` |
| Time source: `w32tm /query /status` | `10.10.20.1` | ✅ `10.10.20.1,0x8`, stratum 3, about 0.01 seconds off |
| Switch time source | NTP server | ✅ NTP server, `10.10.20.10` |
| FW-01, FW-02 and the DNS half of FW-15 | Staff and printers reach DC01 as designed | ✅ All pass, in a run of 21 of 21: see [Firewall Rules](../02-network/firewall-rules.md#validation) |
| SYSVOL state | 4 (normal), no new errors after a service restart | ✅ State 4, 0 new errors or warnings |
| DN-01: `dcdiag /v /c /e` | No failed tests | ⏳ 37 passed, 1 failed (SystemLog). Cause found; the test is repeated in S6 |

![Get-ADDomain, the forest level, five running services and the SYSVOL and NETLOGON shares](../assets/img/s5-test-ad-01.png)

![SYSVOL state 4, no new errors, and the old replication log archived](../assets/img/s5-sysvol-check.png)

### dcdiag: from two failures to one explained

| Run | Result | Cause |
| --- | --- | --- |
| First, right after promotion | 36 passed, 2 failed: DFSREvent, SystemLog | Events from the updates, the promotion and the restart. `dcdiag` reads recent log history, so it reports problems that are already over. |
| Second | 37 passed, 1 failed: SystemLog | One error in the last hour, logged by the **first** `dcdiag` run. |

Before the second run, I restarted the DFS Replication service, checked that SYSVOL was healthy, and only then saved the old replication log to a file on DC01 and started a fresh one. Without that step, DFSREvent would have kept reporting the promotion events for 24 hours.

![Second dcdiag run: 37 passed, 1 failed](../assets/img/s5-test-dn-01.png)

The remaining failure is event 10028. The DNS part of `dcdiag` tries to contact each forwarder as if it were a Windows server. The forwarder is `1.1.1.1`, a public DNS service, so it can't answer, and Windows logs an error. A search of the System log since the last start found two errors, one from each `dcdiag` run, and none from anything else.

![Both errors since the last start are event 10028 from dcdiag.exe; 0 from other sources](../assets/img/s5-system-log-errors.png)

## Troubleshooting / lessons learned

- **"The credential is invalid" between promotion and restart.** Right after `Install-ADDSForest` finished, PowerShell Direct refused the local Administrator sign-in, so the restart command failed. I didn't confirm the cause. Restarting from the host with `Restart-VM -Type Reboot` worked, and after that the sign-in was `DPE\Administrator`.
- **The first time sync is slow.** `w32tm` showed `Local CMOS Clock` and printed "no time data was available", then synced within about two minutes. Check the source again before changing anything.
- **`dcdiag` can fail because of `dcdiag`.** With a public forwarder, every full run logs a DCOM error that fails SystemLog for the next hour. Leave an hour between full runs.
- **Read the event times before fixing anything.** The first run's failures were all older than the last restart or logged during it. The logs showed there was nothing to repair.
- **The firewall VM needs a minute after it starts.** The first ping test got one reply out of four, 56 seconds after DPE-FW01 booted. A minute later, all four came back.
- **Pasting a password into a VM console.** Normal paste doesn't reach the sign-in screen. Switching the console to the basic session and using **Clipboard → Type clipboard text** does.

## Open items

| Item | Closes in |
| --- | --- |
| Repeat the SystemLog test at least one hour after a full `dcdiag` run, to close DN-01 | S6 |
| Set the DNS forwarders on purpose, and add the reverse zone and scavenging | S6 |
| DHCP for VLANs 10, 30 and 40 | S7 |

!!! warning "Known risk: one domain controller"
    If DPE-DC01 stops, new domain sign-ins and lab DNS stop with it. A production site runs at least two domain controllers. DPE-DC02 is a stretch goal here, and Veeam backs up DC01 from W2.

## References

- [Install a new Active Directory forest (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/deploy/install-a-new-windows-server-2012-active-directory-forest--level-200-)
- [Configure the root PDC with an authoritative time source (Microsoft Learn)](https://learn.microsoft.com/en-us/services-hub/microsoft-engage-center/health/remediation-steps-ad/configure-the-root-pdc-with-an-authoritative-time-source-and-avoid-widespread-time-skew)
- [DfsrReplicatedFolderInfo states (Microsoft Learn)](https://learn.microsoft.com/en-us/previous-versions/windows/desktop/dfsr/dfsrreplicatedfolderinfo)
- [dcdiag (Microsoft Learn)](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/cc731968(v=ws.11))
- [Virtualizing domain controllers with Hyper-V (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/get-started/virtual-dc/virtualized-domain-controllers-hyper-v)
- [PowerShell Direct (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/powershell-direct)
