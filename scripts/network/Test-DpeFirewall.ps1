<#
.SYNOPSIS
    Runs the DPE firewall matrix tests from a temporary test VM on each VLAN.
.DESCRIPTION
    Moves DPE-TEST01 between VLANs 30, 99, 40, 20 and 10, gives it a test address (.250),
    and checks one allowed or blocked flow per line. It talks to the VM through
    PowerShell Direct, so the tests never depend on the network being tested.
    Run in Terminal (Admin) on the Hyper-V host. Used in S4, S5, MG1 and S11.
    FW-01, FW-02 and FW-15a need DPE-DC01 running.
#>
param(
    [string]$VMName  = 'DPE-TEST01',
    [string]$OutFile = "C:\Lab\exports\firewall-tests-$(Get-Date -Format 'yyyy-MM-dd_HH-mm').csv",
    [pscredential]$Credential = (Get-Credential -UserName 'Administrator' -Message "Local Administrator on $VMName")
)
$ErrorActionPreference = 'Stop'

# Tries a TCP connection and gives up after 4 seconds. True = connected.
$tcp = {
    param($Target, $Port)
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $wait = $client.BeginConnect($Target, [int]$Port, $null, $null)
        [bool]($wait.AsyncWaitHandle.WaitOne(4000) -and $client.Connected)
    } catch { $false } finally { $client.Close() }
}

# Asks one DNS server for a name. True = it answered. For lab names, the answer must also be DC01's address.
$dns = {
    param($Name, $Server)
    try {
        $answer = Resolve-DnsName -Name $Name -Server $Server -Type A -DnsOnly -QuickTimeout -ErrorAction Stop
        if ($Name -like '*.ad.desertpeakeng.com') { $answer.IPAddress -contains '10.10.20.10' } else { $true }
    } catch { $false }
}

# Sets the test address inside the VM.
$setIp = {
    param($Vlan, $DnsServer)
    $nic = (Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1).Name
    Remove-NetIPAddress -InterfaceAlias $nic -AddressFamily IPv4 -Confirm:$false -ErrorAction SilentlyContinue
    Remove-NetRoute -InterfaceAlias $nic -DestinationPrefix '0.0.0.0/0' -Confirm:$false -ErrorAction SilentlyContinue
    $null = New-NetIPAddress -InterfaceAlias $nic -IPAddress "10.10.$Vlan.250" -PrefixLength 24 -DefaultGateway "10.10.$Vlan.1"
    Set-DnsClientServerAddress -InterfaceAlias $nic -ServerAddresses $DnsServer
    Clear-DnsClientCache
}

function Set-TestVlan {
    param([int]$Vlan)
    $dnsServer = if ($Vlan -eq 99) { '10.10.99.1' } else { '10.10.20.10' }
    Set-VMNetworkAdapterVlan -VMName $VMName -Access -VlanId $Vlan
    Start-Sleep -Seconds 3
    Invoke-Command -Session $session -ScriptBlock $setIp -ArgumentList $Vlan, $dnsServer
    Start-Sleep -Seconds 6
}

# Control: find a home router port that really is open from the host, so a "blocked" result means something.
$homePort = 443, 80 | Where-Object { & $tcp '192.168.0.1' $_ } | Select-Object -First 1
if (-not $homePort) {
    Write-Warning 'The home router answered on neither 443 nor 80 from this host. Confirm the home LAN blocks in the firewall log.'
    $homePort = 443
} else {
    Write-Host "Control: home router answers this host on port $homePort."
}

# Id, VLAN, kind, target or name, port or DNS server, expected result, what it proves
$tests = @(
    ,@('FW-01',     30, 'tcp', '10.10.20.10',       389,          $true,  'USERS to DC01 (LDAP)')
    ,@('FW-02',     30, 'dns', 'dpe-dc01.ad.desertpeakeng.com', '10.10.20.10', $true, 'USERS DNS from DC01')
    ,@('FW-04',     30, 'tcp', '1.1.1.1',           443,          $true,  'USERS to web')
    ,@('FW-05',     30, 'dns', 'example.com',       '1.1.1.1',    $false, 'USERS direct DNS blocked')
    ,@('FW-06',     30, 'tcp', '10.10.10.10',       445,          $false, 'USERS to MGMT blocked')
    ,@('FW-07',     30, 'tcp', '10.10.20.20',       3389,         $false, 'USERS RDP to servers blocked')
    ,@('FW-08',     30, 'tcp', '192.168.0.1',       $homePort,    $false, 'USERS to home LAN blocked')
    ,@('FW-09',     30, 'tcp', '10.10.30.1',        443,          $false, 'USERS to firewall web UI blocked')
    ,@('FW-12a',    99, 'tcp', 'www.microsoft.com', 443,          $true,  'GUEST to web by name')
    ,@('FW-12b',    99, 'dns', 'example.com',       '10.10.99.1', $true,  'GUEST DNS from the firewall')
    ,@('FW-13',     99, 'tcp', '10.10.20.10',       389,          $false, 'GUEST to servers blocked')
    ,@('FW-14',     99, 'tcp', '192.168.0.1',       $homePort,    $false, 'GUEST to home LAN blocked')
    ,@('FW-15a',    40, 'dns', 'dpe-dc01.ad.desertpeakeng.com', '10.10.20.10', $true, 'PRINT DNS from DC01')
    ,@('FW-15b',    40, 'tcp', '10.10.20.20',       445,          $false, 'PRINT SMB to FS01 blocked (not the copier)')
    ,@('EXTRA-40a', 40, 'tcp', '1.1.1.1',           443,          $true,  'PRINT HTTPS out')
    ,@('FW-18c',    40, 'tcp', '192.168.0.1',       $homePort,    $false, 'PRINT to home LAN blocked')
    ,@('FW-16b',    20, 'tcp', '10.10.10.10',       445,          $false, 'SERVERS to HV01 blocked (not BKP01)')
    ,@('EXTRA-20a', 20, 'tcp', '1.1.1.1',           443,          $true,  'SERVERS to web')
    ,@('FW-18b',    20, 'tcp', '192.168.0.1',       $homePort,    $false, 'SERVERS to home LAN blocked')
    ,@('FW-18a',    10, 'tcp', '192.168.0.1',       $homePort,    $false, 'MGMT to home LAN blocked')
)

$session = New-PSSession -VMName $VMName -Credential $Credential
$results = @()
try {
    # FW-11 runs from this host, which sits on VLAN 10.
    $actual = & $tcp '10.10.10.1' 443
    $results += [pscustomobject]@{ Id = 'FW-11'; Vlan = 10; Test = '10.10.10.1:443'; Proves = 'MGMT to firewall web UI'
        Expected = $true; Actual = $actual; Result = if ($actual) { 'PASS' } else { 'FAIL' } }

    $currentVlan = 0
    foreach ($t in $tests) {
        $id, $vlan, $kind, $target, $portOrServer, $expected, $proves = $t
        if ($vlan -ne $currentVlan) {
            Write-Host "Moving $VMName to VLAN $vlan ..."
            Set-TestVlan -Vlan $vlan
            $currentVlan = $vlan
        }
        $block  = if ($kind -eq 'dns') { $dns } else { $tcp }
        $actual = [bool](Invoke-Command -Session $session -ScriptBlock $block -ArgumentList $target, $portOrServer)
        $label  = if ($kind -eq 'dns') { "DNS $target @$portOrServer" } else { "${target}:$portOrServer" }
        $results += [pscustomobject]@{ Id = $id; Vlan = $vlan; Test = $label; Proves = $proves
            Expected = $expected; Actual = $actual; Result = if ($actual -eq $expected) { 'PASS' } else { 'FAIL' } }
    }

    $results | Export-Csv -Path $OutFile -NoTypeInformation
    $results | Format-Table -AutoSize | Out-String -Width 200 | Write-Host
    Write-Host ("{0} of {1} passed. Saved to {2}" -f @($results | Where-Object Result -eq 'PASS').Count, $results.Count, $OutFile)

    # FW-17: repeat one blocked flow while the firewall's live log is open.
    Write-Host "Moving $VMName back to VLAN 30 ..."
    Set-TestVlan -Vlan 30
    $null = Read-Host 'FW-17: open the OPNsense Live View, then press Enter to repeat FW-06'
    $again = Invoke-Command -Session $session -ScriptBlock $tcp -ArgumentList '10.10.10.10', 445
    Write-Host "FW-06 repeated: connected = $again (expected False). Look for the USERS block entry in Live View."
} finally {
    Remove-PSSession $session
}
