# Firewall Rules (DPE-FW01)

> **Session:** S4 · **Date:** Dec 23, 2026 (early, on the interim host; planned change added Dec 24; DC01 tests added in S5, Dec 25) · **Status:** Complete (tests that need FS01, ADM01 and BKP01 run when those servers exist)

## Summary

These are the rules that separate Desert Peak Engineering's five networks. Staff PCs reach only the servers and printers they need, guests get the internet and nothing else, and no lab network can reach the home network. DPE-FW01 enforces 42 rules built from the [Firewall Traffic Matrix](firewall-matrix.md), and every test that could run without the servers passed.

Related: [Firewall (DPE-FW01)](firewall.md) · [Firewall Traffic Matrix](firewall-matrix.md) · [Test Plan](../05-operations/test-plan.md#firewall-matrix-tests-dod-2) · [ADR-002: VLAN and IP design](../01-design/adr/adr-002-vlan-ip-design.md) · [ADR-004: Interim host](../01-design/adr/adr-004-interim-host.md)

## Design decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Source of the rules | The [Firewall Traffic Matrix](firewall-matrix.md), with the rule number in every description (`USERS-06`) | A log entry or a failed test points straight to one line of the design. |
| How the rules get in | Import files: aliases as JSON, rules as CSV | 42 hand-typed rules invite mistakes. The files can be reviewed first, and they are in the repo to rebuild from. |
| Split rules | 38 matrix rules became 42. MGMT-01, MGMT-04, USERS-02 and PRINT-02 are each split into `a` and `b` | One rule holds one protocol and port set. HTTPS and SSH also get separate hit counts. |
| Rule order | Sequence numbers with gaps (MGMT from 1010, SERVERS from 2010, and so on) | First match wins, and the gaps leave room to add a rule without renumbering. |
| Logging | Every block rule logs | Blocked traffic is the first clue when something breaks. |
| Final deny | Last rule on every interface, IPv4 and IPv6 | The lab design is IPv4 only, so IPv6 is dropped on purpose. |
| Daily admin account | `adm-camilo.alvarez`, a member of `admins`, no shell | Changes are tied to a person. `root` is kept for emergencies only. |
| Anti-lockout rule | Disabled after MGMT-01a was in place, with the VM console open as the way back | OPNsense's automatic rule allows more than the matrix does and hides whether MGMT-01a works. |
| Test method | A temporary VM, DPE-TEST01, moved between VLANs by a script over PowerShell Direct | Tests start from the source VLAN, while the script's own connection never depends on the network being tested. |

## Configuration

PowerShell steps ran on Desktop-76. The rest ran in the OPNsense web UI.

1. Took a checkpoint of DPE-FW01 before changing any rules.

    ```powershell
    Checkpoint-VM -Name DPE-FW01 -SnapshotName "DPE-FW01 - before S4 rules (2026-12-23)"
    Get-VMSnapshot -VMName DPE-FW01 | Select-Object Name, CreationTime
    Test-Connection 10.10.10.1 -Count 4
    ```

    ![Checkpoint created, DPE-FW01 running and answering four pings](../assets/img/s4-checkpoint-before-rules.png)

2. Created the named admin account (**System → Access → Users**), then signed in with it for the rest of the session.

    ![User list: root and adm-camilo.alvarez, both in the admins group](../assets/img/s4-named-admin-user.png)

3. Checked the alias file, then imported it (**Firewall → Aliases**) and applied it. File: [`dpe-fw01-aliases.json`](https://github.com/Camilo-Alvarez1/dpe-ad-network-lab/blob/main/scripts/opnsense/dpe-fw01-aliases.json).

    ![The alias file holds 15 aliases for hosts, networks and ports](../assets/img/s4-alias-file-check.png)

    ![All 15 aliases loaded in OPNsense](../assets/img/s4-aliases-loaded.png)

    ![RFC1918_ALL holds the three private ranges in Firewall, Diagnostics, Aliases](../assets/img/s4-alias-rfc1918.png)

4. Checked the rule file, then imported it (**Firewall → Rules**). File: [`dpe-fw01-rules.csv`](https://github.com/Camilo-Alvarez1/dpe-ad-network-lab/blob/main/scripts/opnsense/dpe-fw01-rules.csv).

    ```powershell
    $r = Import-Csv C:\Lab\exports\dpe-fw01-rules.csv
    $r | Group-Object interface | Format-Table Name, Count
    $r | Format-Table action, protocol, source_net, destination_not, destination_net, destination_port, description -AutoSize
    ```

    ![The rule file: 42 rules, 11 MGMT, 7 SERVERS, 9 USERS, 9 PRINTVOIP, 5 GUEST and 1 WAN](../assets/img/s4-rules-file-check.png)

    ![All rules after the import, including the nine PRINTVOIP rules, with the two default MGMT rules still on top](../assets/img/s4-rules-imported.png)

5. Deleted the two default "allow LAN to any" rules (IPv4 and IPv6) and applied. They sat above the new rules, so nothing below them would ever have matched.

    ![Before S4: the two default MGMT rules allow everything](../assets/img/s4-default-mgmt-rules.png)

    ![Deleting the two default rules](../assets/img/s4-default-rules-delete.png)

6. Checked the rules on each interface.

    === "MGMT (10)"

        ![MGMT rules MGMT-01a to MGMT-09](../assets/img/s4-rules-mgmt.png)

    === "SERVERS (20)"

        ![SERVERS rules SERVERS-01 to SERVERS-07](../assets/img/s4-rules-servers.png)

    === "USERS (30)"

        ![USERS rules USERS-01 to USERS-08](../assets/img/s4-rules-users.png)

    === "PRINT/VOIP (40)"

        ![PRINTVOIP rules PRINT-01 to PRINT-08, with hit counts from the tests](../assets/img/s4-rules-printvoip.png)

    === "GUEST (99)"

        ![GUEST rules GUEST-01 to GUEST-05](../assets/img/s4-rules-guest.png)

    === "WAN"

        ![WAN rule WAN-01, default deny with no port forwards](../assets/img/s4-rules-wan.png)

7. Turned off the automatic anti-lockout rule (**Firewall → Settings → Advanced → Disable anti-lockout**), then signed in again to prove that MGMT-01a carries the web UI.

    ![Disable administration anti-lockout rule is checked](../assets/img/s4-anti-lockout-disabled.png)

    !!! tip "Way back if the web UI is lost"
        Open the VM console, sign in as `root`, choose option 8 (shell) and run `pfctl -d` to switch filtering off. Clear the checkbox in the web UI, save, and filtering comes back on.

8. Built DPE-TEST01, a temporary Windows Server 2025 Core VM on `vSwitch-LAB`.

    ```powershell
    New-VM -Name "DPE-TEST01" -Generation 2 -MemoryStartupBytes 4GB -Path C:\Lab\vms -NewVHDPath C:\Lab\vms\vhds\DPE-TEST01.vhdx -NewVHDSizeBytes 40GB -SwitchName "vSwitch-LAB"
    Set-VMNetworkAdapterVlan -VMName "DPE-TEST01" -Access -VlanId 30
    ```

    ![DPE-TEST01 created with its adapter on VLAN 30](../assets/img/s4-test-vm-created.png)

9. Ran the test script, which moves DPE-TEST01 through VLANs 30, 99, 40 and 20. Script: [`Test-DpeFirewall.ps1`](https://github.com/Camilo-Alvarez1/dpe-ad-network-lab/blob/main/scripts/network/Test-DpeFirewall.ps1). Results are under [Validation](#validation).

    ```powershell
    powershell -ExecutionPolicy Bypass -File C:\Lab\exports\Test-DpeFirewall.ps1
    ```

10. Exported the configuration (**System → Configuration → Backups**), made a scrubbed copy and checked it for leftovers. The full file stays private.

    ![Both user passwords are REDACTED, 42 rules and 15 aliases are present, 0 secrets or MAC addresses left](../assets/img/s4-config-scrub-check.png)

    Scrubbed backup: [dpe-fw01-config-2026-12-23.scrubbed.xml](configs/dpe-fw01-config-2026-12-23.scrubbed.xml)

11. Shut down DPE-TEST01 and deleted the checkpoint. The exported configuration is now the restore point.

    ```powershell
    Remove-VMSnapshot -VMName DPE-FW01 -Name "DPE-FW01 - before S4 rules (2026-12-23)"
    ```

    ![No checkpoints left, DPE-FW01 running normally and the web UI still answering](../assets/img/s4-checkpoint-removed.png)

## Validation

The script first confirmed that the home router answers Desktop-76 on port 443. Without that check, "blocked" could simply have meant that the router wasn't listening.

![17 of 17 checks passed](../assets/img/s4-test-matrix-results.png)

| Test | From | Check | Expected | Actual |
| --- | --- | --- | --- | --- |
| FW-04 | USERS | `1.1.1.1:443` (by IP, because DC01's DNS didn't exist yet) | Connects | ✅ Connects |
| FW-05 | USERS | DNS query sent straight to `1.1.1.1` | No answer | ✅ No answer |
| FW-06 | USERS | `10.10.10.10:445` | Blocked | ✅ Blocked |
| FW-07 | USERS | `10.10.20.20:3389` | Blocked | ✅ Blocked |
| FW-08 | USERS | Home router, `192.168.0.1:443` | Blocked | ✅ Blocked |
| FW-09 | USERS | Firewall web UI, `10.10.30.1:443` | Blocked | ✅ Blocked |
| FW-11 | MGMT (Desktop-76) | Firewall web UI, `10.10.10.1:443` | Connects | ✅ Connects |
| FW-12 | GUEST | `www.microsoft.com:443` and DNS from `10.10.99.1` | Both work | ✅ Both work |
| FW-13 | GUEST | `10.10.20.10:389` | Blocked | ✅ Blocked |
| FW-14 | GUEST | Home router, `192.168.0.1:443` | Blocked | ✅ Blocked |
| FW-15 (block half) | PRINTVOIP | `10.10.20.20:445` from a device that isn't the copier | Blocked | ✅ Blocked |
| FW-16 (block half) | SERVERS | `10.10.10.10:445` from a server that isn't BKP01 | Blocked | ✅ Blocked |
| FW-17 | OPNsense Live View | Repeat FW-06 and look for the log entry | Block logged on USERS | ✅ Logged as USERS-06 |
| Extra (home router half is now part of FW-18) | PRINTVOIP, SERVERS | Internet on 443, then the home router | Connects, then blocked | ✅ As expected on both |

![Live View: USERS-06 and SERVERS-04 blocking DPE-TEST01 on its way to 10.10.10.10 port 445](../assets/img/s4-test-fw-17.png)

Hit counts show which rule handled the traffic:

| Rule | Check | Result |
| --- | --- | --- |
| MGMT-01b (SSH) | `Test-NetConnection 10.10.10.1 -Port 22` | ✅ 5 packets matched. The connection itself fails because SSH is off on the firewall. |
| MGMT-02 (ping) | `Test-Connection 10.10.10.1 -Count 2` | ✅ 2 packets matched |
| MGMT-01a (web UI) | New sign-in with anti-lockout off | ✅ 1.7 K packets matched |
| USERS-06 (no MGMT, no guests, no home LAN) | Blocked tests from USERS | ✅ 39 packets blocked |
| PRINT-04 (no other lab VLANs, no home LAN) | Blocked tests from PRINTVOIP | ✅ 18 packets blocked |

![MGMT-01b and MGMT-02 with matched packets](../assets/img/s4-mgmt-ssh-and-ping-hits.png)

![MGMT-01a with 1.7 K packets after the new sign-in](../assets/img/s4-mgmt-web-ui-hits.png)

![USERS rules with hit counts: USERS-06 blocked 39 packets](../assets/img/s4-users-hits.png)

### After DC01 was built (S5)

In S5 the script gained the checks that needed a domain controller, and ran again with [DPE-DC01](../03-identity/dc1-build.md) up. **21 of 21 passed**: the 17 checks from S4 and these four new ones.

| Test | From | Check | Expected | Actual |
| --- | --- | --- | --- | --- |
| FW-01 | USERS | `10.10.20.10:389` (LDAP on DC01) | Connects | ✅ Connects |
| FW-02 | USERS | DNS for `dpe-dc01.ad.desertpeakeng.com` from DC01 | Answers `10.10.20.10` | ✅ Answers `10.10.20.10` |
| FW-15 (DNS half) | PRINTVOIP | The same DNS query | Answers `10.10.20.10` | ✅ Answers `10.10.20.10` |
| FW-18 (MGMT part) | MGMT | Home router, `192.168.0.1:443` | Blocked | ✅ Blocked |

This also makes FW-13 real evidence. DC01 answers staff on port 389, and guests still can't reach it.

![21 of 21 checks passed, with DPE-TEST01 moved through all five VLANs](../assets/img/s5-test-matrix-results.png)

### Still to test

!!! note "What these results don't prove yet"
    A blocked test to an address with no server behind it can't show by itself that the firewall did the blocking. This applies to FW-06, FW-07, FW-15 and FW-16 today. Live View confirms the block for FW-06 and for the FW-16 check, and the USERS-06 and PRINT-04 counts show those rules at work. All of them are repeated once the real servers are up (MG1 and S11).

| Test | Waiting for |
| --- | --- |
| FW-03 | DPE-FS01 (W1) |
| FW-10 | DPE-ADM01 (S9) and DPE-FS01 (W1) |
| FW-16, allowed half | DPE-BKP01 (W2) |
| FW-11 repeated from the admin workstation | DPE-ADM01 (S9) |

### Planned change

Rule `MGMT-01b` allows SSH from MGMT, but SSH is switched off on the firewall and the [design](firewall-matrix.md) no longer includes it. The rule will be deleted, which leaves 41 rules. Until then, this page, the rule file and the published configuration show the 42 rules that are on the firewall.

## Troubleshooting / lessons learned

- **OPNsense starts with two "allow any" rules on its first LAN interface, not one.** The IPv4 rule is easy to spot, and the IPv6 rule sits right under it. Leaving either one on top defeats every rule below it.
- **The anti-lockout rule hides the rule that replaces it.** It matches first, so MGMT-01a showed no hits until anti-lockout was off. Hit counts told the difference; a working web UI alone would not have.
- **The alias list looked unchanged after the import.** The new aliases showed up only after a page refresh.
- **"The credential is invalid" from PowerShell Direct.** The first script run stopped at the sign-in to DPE-TEST01. Pasting the password again fixed it. The script changes nothing until that sign-in works, so running it again is safe.
- **A "blocked" result needs a control.** Testing the home router from the host first is what makes FW-08 and FW-14 real evidence.

## References

- [OPNsense documentation: Firewall rules](https://docs.opnsense.org/manual/firewall.html)
- [OPNsense documentation: Firewall settings (anti-lockout)](https://docs.opnsense.org/manual/firewall_settings.html)
- [OPNsense documentation: Aliases](https://docs.opnsense.org/manual/aliases.html)
- [OPNsense documentation: Firewall logs and Live View](https://docs.opnsense.org/manual/logging_firewall.html)
- [OPNsense documentation: Configuration backups](https://docs.opnsense.org/manual/backups.html)
- [PowerShell Direct (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/powershell-direct)
- [Set-VMNetworkAdapterVlan (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/hyper-v/set-vmnetworkadaptervlan)
