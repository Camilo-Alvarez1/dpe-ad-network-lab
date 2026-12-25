<#
.SYNOPSIS
    Checks the docs site against itself and reports anything that contradicts.

.DESCRIPTION
    publish.ps1 runs this before every publish. If it finds a problem, nothing is published.
    It can also be run by hand after any edit.

    Each fact has one source. Every other page that repeats it must match:
      Session status and count   docs/00-project/sessions.md
      Switch ports               docs/01-design/ip-plan.md, and the newest scrubbed switch config
      Device addresses           docs/01-design/ip-plan.md
      Firewall rules, aliases    scripts/opnsense/
      Tests                      docs/05-operations/test-plan.md
      Publish time               the scheduled task command in docs/00-project/workflow.md

    It also looks for finished sessions written as future work, broken links and images,
    unnumbered or repeated tests, and image names the scripts would refuse.
    Journal pages are a record of one day, so only their links are checked.

    What it cannot do: judge whether a sentence is true. A page still needs a read-through.

.PARAMETER RepoRoot
    The local clone. Default: the folder above this script.

.PARAMETER PrivateWords
    Optional text file, one word per line, that must never appear on the site.
    It stays outside the repo. A hit names the file, never the word.

.OUTPUTS
    One line per problem. Exit code 0 = clean, 1 = problems found.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File C:\Lab\repo\scripts\check-site.ps1

.NOTES
    Project: Desert Peak Engineering lab (fictional client).
    Target: Windows PowerShell 5.1 on Desktop-76. Keep this file ASCII only.
#>
[CmdletBinding()]
param(
    [string]$RepoRoot = (Split-Path $PSScriptRoot -Parent),
    [string]$PrivateWords = 'C:\Lab\records\never-publish-words.txt'
)

$ErrorActionPreference = 'Stop'
$problems = New-Object System.Collections.Generic.List[string]
function Add-Problem { param([string]$File, [string]$Text) $script:problems.Add("$File : $Text") }

# ---------- Helpers ----------
$docs = Join-Path $RepoRoot 'docs'
function Read-Text {
    param([string]$RelPath)
    $full = Join-Path $RepoRoot $RelPath
    if (-not (Test-Path -LiteralPath $full)) { Add-Problem $RelPath 'file is missing.'; return '' }
    return [IO.File]::ReadAllText($full, [Text.Encoding]::UTF8) -replace "`r", ''
}
# Splits a Markdown table row into trimmed cells
function Get-Cells {
    param([string]$Line)
    $parts = $Line.Trim() -replace '\\\|', '/' -split '\|'
    if ($parts.Count -lt 3) { return @() }
    return @($parts[1..($parts.Count - 2)] | ForEach-Object { $_.Trim() })
}
# Returns the rows (as cell arrays) of the first table whose header matches
function Get-Table {
    param([string]$Text, [string]$HeaderPattern)
    $rows = New-Object System.Collections.ArrayList
    $inTable = $false
    foreach ($line in $Text -split "`n") {
        if (-not $inTable) { if ($line -match $HeaderPattern) { $inTable = $true }; continue }
        if ($line.Trim() -notmatch '^\|') { break }
        if ($line -match '^\s*\|\s*:?-{3}') { continue }
        [void]$rows.Add([string[]](Get-Cells $line))
    }
    return ,$rows
}
# "10, 20 (tagged)" becomes "10,20"
function Get-Numbers { param([string]$Text) return (([regex]::Matches($Text, '\d+') | ForEach-Object { $_.Value }) -join ',') }

$pages = @(Get-ChildItem -Path $docs -Recurse -Filter *.md | ForEach-Object {
    $rel = $_.FullName.Substring($RepoRoot.TrimEnd('\', '/').Length + 1) -replace '\\', '/'
    [pscustomobject]@{ Rel = $rel; Dir = $_.DirectoryName; Text = (Read-Text $rel); IsJournal = ($rel -match '/06-journal/\d') }
})
$pages += [pscustomobject]@{ Rel = 'README.md'; Dir = $RepoRoot; Text = (Read-Text 'README.md'); IsJournal = $false }
$livePages = @($pages | Where-Object { -not $_.IsJournal })

# ---------- 1. Sessions: status and count ----------
$sessionsFile = 'docs/00-project/sessions.md'
$sessions = Get-Table (Read-Text $sessionsFile) '^\| Code \| Session \| Status'
$codes = @($sessions | ForEach-Object { $_[0] })
$done  = @($sessions | Where-Object { $_[2] -match '^Done' } | ForEach-Object { $_[0] })
$total = @($codes | Where-Object { $_ -notmatch '^B' }).Count     # the buffer is not counted
if ($total -eq 0) { Add-Problem $sessionsFile 'could not read the sessions table.' }

foreach ($p in $livePages) {
    foreach ($m in [regex]::Matches($p.Text, '(\d+) of (\d+)(?:</?\w[^>]*>|\s|\*)*sessions')) {
        if ([int]$m.Groups[1].Value -ne $done.Count -or [int]$m.Groups[2].Value -ne $total) {
            Add-Problem $p.Rel "says '$($m.Groups[1].Value) of $($m.Groups[2].Value) sessions'. The Session Key has $($done.Count) of $total done."
        }
    }
    foreach ($m in [regex]::Matches($p.Text, '(\d+) (?:planned )?sessions\b')) {
        $before = $p.Text.Substring([Math]::Max(0, $m.Index - 4), [Math]::Min(4, $m.Index))
        if ($before -match 'of $') { continue }
        if ([int]$m.Groups[1].Value -ne $total) { Add-Problem $p.Rel "says '$($m.Value)'. The Session Key has $total planned sessions." }
    }
}
$homeFile = 'docs/index.md'
$homeText = Read-Text $homeFile
if ($homeText -match 'aria-valuenow="(\d+)"' -and [int]$Matches[1] -ne $done.Count) {
    Add-Problem $homeFile "the progress bar says $($Matches[1]) sessions. The Session Key has $($done.Count) done."
}
if ($homeText -match 'aria-valuemax="(\d+)"' -and [int]$Matches[1] -ne $total) {
    Add-Problem $homeFile "the progress bar counts to $($Matches[1]). The Session Key has $total planned sessions."
}
if ($total -gt 0 -and $homeText -match 'dpe-progress"[^\n]*width: ([\d.]+)%') {
    $width = [double]::Parse($Matches[1], [Globalization.CultureInfo]::InvariantCulture)
    if ([Math]::Abs($width - 100 * $done.Count / $total) -gt 0.1) {
        Add-Problem $homeFile ('the progress bar is {0}% wide. It should be {1:0.0}%.' -f $Matches[1], (100 * $done.Count / $total))
    }
}
$homeDone = @(Get-Table $homeText '^\| Session \| What it delivers' | ForEach-Object { $_ } | Where-Object { $_[2] -match '^Done' } | ForEach-Object { $_[0] })
foreach ($c in $done)     { if ($homeDone -notcontains $c) { Add-Problem $homeFile "the progress table does not show $c as done. The Session Key does." } }
foreach ($c in $homeDone) { if ($done -notcontains $c)     { Add-Problem $homeFile "the progress table shows $c as done. The Session Key does not." } }

$journalIndex = Read-Text 'docs/06-journal/index.md'
$nav = Read-Text 'mkdocs.yml'
foreach ($c in $done) {
    $entry = @(Get-ChildItem (Join-Path $docs '06-journal') -Filter "*-$($c.ToLower()).md")
    if ($entry.Count -eq 0) { Add-Problem $sessionsFile "$c is done but has no journal entry."; continue }
    if ($journalIndex -notlike "*$($entry[0].Name)*") { Add-Problem 'docs/06-journal/index.md' "does not list the $c entry." }
    if ($nav -notlike "*$($entry[0].Name)*") { Add-Problem 'mkdocs.yml' "the menu does not list the $c journal entry." }
}

# ---------- 2. Finished sessions written as future work ----------
if ($done.Count -gt 0) {
    $anyDone = '(?:' + ($done -join '|') + ')'
    $future  = '(?i)\b(comes?|arrives?|moves?|goes?|gets?|builds|installs?|adds?|replaces?|hands? out|will|(?:is|are) (?:tested|added|built|decided|recorded))\b[^.|,;)]{0,60}\b(?:in|during|until|with)\s+' + $anyDone + '\b'
    foreach ($p in $livePages) {
        $inOpen = $false
        foreach ($line in $p.Text -split "`n") {
            if ($line -match '^#+ ') { $inOpen = $line -match '(?i)open items|still to' }
            $m = [regex]::Match($line, $future)
            if ($m.Success) { Add-Problem $p.Rel "written as future, but the session is done: '$($m.Value)'." }
            if ($line -notmatch '^\|') { continue }
            $cells = @(Get-Cells $line)
            if ($cells.Count -lt 2) { continue }
            if ($inOpen) {
                $last = [regex]::Matches($cells[-1], '\b(?:P|D|SV|S|W|MG|B)\d+\b') | ForEach-Object { $_.Value }
                $openCodes = @($last | Where-Object { $done -notcontains $_ })
                if (@($last).Count -gt 0 -and $openCodes.Count -eq 0 -and $cells[-1] -notmatch '(?i)after') {
                    Add-Problem $p.Rel "open item '$($cells[0])' points to $(@($last) -join ', '), which is done."
                }
            }
            if ($cells -contains 'Planned' -and @($cells | Where-Object { $done -contains $_ }).Count -gt 0) {
                Add-Problem $p.Rel "'$($cells[0])' is marked Planned, but its session is done."
            }
        }
    }
}

# ---------- 3. Switch ports ----------
$ipFile = 'docs/01-design/ip-plan.md'; $swFile = 'docs/02-network/physical-switch.md'
$ipText = Read-Text $ipFile;           $swText = Read-Text $swFile
$ipPorts = Get-Table $ipText '^\| Port \| PoE\+ \| Mode \| VLAN \| Connected today'
$swPorts = Get-Table $swText '^\| Port \| VLAN \| Mode \| PoE \| Description on the switch \| Connected today'
if ($ipPorts.Count -ne 8) { Add-Problem $ipFile 'the port table (Port, PoE+, Mode, VLAN, Connected today) must have 8 ports.' }
if ($swPorts.Count -ne 8) { Add-Problem $swFile 'the port map (Port, VLAN, Mode, PoE, Description, Connected today) must have 8 ports.' }
if ($ipPorts.Count -eq 8 -and $swPorts.Count -eq 8) {
    for ($i = 0; $i -lt 8; $i++) {
        $a = $ipPorts[$i]; $b = $swPorts[$i]
        if ((Get-Numbers $a[3]) -ne (Get-Numbers $b[1])) { Add-Problem $swFile "port $($b[0]) is VLAN '$($b[1])' here and '$($a[3])' on the IP Plan." }
        if ($a[4] -ne $b[5]) { Add-Problem $swFile "port $($b[0]) is connected to '$($b[5])' here and '$($a[4])' on the IP Plan." }
    }
}
$ipNext = Get-Table $ipText '^\| Port \| Planned \| When'
$swNext = Get-Table $swText '^\| Port \| Planned \| When'
$strip = { param($rows) @($rows | ForEach-Object { ($_ -join ' / ') -replace '\s*\(?\[[^\]]*\]\([^)]*\)\)?', '' }) }
$ipNextText = & $strip $ipNext; $swNextText = & $strip $swNext
if (($ipNextText -join "`n") -ne ($swNextText -join "`n")) { Add-Problem $swFile 'the planned port changes differ from the IP Plan.' }

$swCfg = Get-ChildItem (Join-Path $docs '02-network/configs') -Filter 'dpe-sw01-config-*.scrubbed.cfg' | Sort-Object Name | Select-Object -Last 1
if ($swCfg -and $swPorts.Count -eq 8) {
    $blocks = [IO.File]::ReadAllText($swCfg.FullName) -replace "`r", '' -split '(?m)^interface gigabitEthernet 1/0/'
    foreach ($block in $blocks | Select-Object -Skip 1) {
        $n = [int]([regex]::Match($block, '^\d+').Value)
        if ($n -lt 1 -or $n -gt 8) { continue }
        $row = $swPorts[$n - 1]
        $body = ($block -split "`n#|`ninterface ")[0]
        $tagged = [regex]::Match($body, 'allowed vlan ([\d,\-]+) tagged')
        $untag  = [regex]::Match($body, 'allowed vlan ([\d,\-]+) untagged')
        $real = @(@($untag, $tagged) | Where-Object { $_.Success } | ForEach-Object { $_.Groups[1].Value }) -join ','
        if ($real -and $real -ne (Get-Numbers $row[1])) { Add-Problem $swFile "port $n shows VLAN $(Get-Numbers $row[1]). The exported config ($($swCfg.Name)) has $real." }
        if (($body -match '(?m)^\s+shutdown') -ne ($row[2] -match '(?i)shut down')) { Add-Problem $swFile "port $n is on in one place and shut down in the other (page and exported config)." }
    }
}

# ---------- 4. Device addresses ----------
$assigned = @{}
foreach ($r in (Get-Table $ipText '^\| Device \| VLAN \| IP \| Type')) { $assigned[$r[0]] = [regex]::Match($r[2], '10\.10\.\w+\.\d+').Value }
foreach ($header in '^\| Asset \| Role \| Make / model', '^\| Asset \| Role \| vCPU') {
    foreach ($r in (Get-Table (Read-Text 'docs/00-project/inventory.md') $header)) {
        $ip = [regex]::Match(($r -join ' '), '10\.10\.\w+\.\d+').Value
        if (-not $ip) { continue }
        if (-not $assigned.ContainsKey($r[0])) { Add-Problem $ipFile "$($r[0]) is in the Inventory with $ip but not in the address table." }
        elseif ($assigned[$r[0]] -ne $ip) { Add-Problem 'docs/00-project/inventory.md' "$($r[0]) is $ip here and $($assigned[$r[0]]) on the IP Plan." }
    }
}
foreach ($dup in $assigned.GetEnumerator() | Where-Object { $_.Value } | Group-Object Value | Where-Object Count -gt 1) {
    Add-Problem $ipFile "$($dup.Name) is given to more than one device."
}

# ---------- 5. Firewall rules and aliases ----------
$matrixFile = 'docs/02-network/firewall-matrix.md'
$matrix = Read-Text $matrixFile
$rules  = @(Import-Csv (Join-Path $RepoRoot 'scripts/opnsense/dpe-fw01-rules.csv'))
$aliasJson = (Read-Text 'scripts/opnsense/dpe-fw01-aliases.json') | ConvertFrom-Json
$aliases = @{}
$walk = { param($node) foreach ($pr in $node.PSObject.Properties) { $v = $pr.Value; if ($v -is [pscustomobject]) { if ($v.PSObject.Properties['name'] -and $v.PSObject.Properties['content']) { $aliases[$v.name] = $v } else { & $walk $v } } } }
& $walk $aliasJson
$ruleText = ($rules | ForEach-Object { "$($_.source_net) $($_.destination_net) $($_.destination_port)" }) -join ' '
foreach ($name in $aliases.Keys) {
    if ($ruleText -notmatch "\b$name\b" -and $matrix -notmatch "``$name``[^\n]*no rule uses it") { Add-Problem $matrixFile "alias $name is used by no rule, and the page does not say so." }
}
$pageAliases = @(Get-Table $matrix '^\| Alias \| Type \| Contents' | ForEach-Object { $_ } | ForEach-Object { $_[0].Trim('`') })
if ((@($pageAliases | Sort-Object) -join ',') -ne (@($aliases.Keys | Sort-Object) -join ',')) { Add-Problem $matrixFile 'the alias table does not match scripts/opnsense/dpe-fw01-aliases.json.' }
foreach ($f in 'docs/index.md', 'docs/00-project/inventory.md', 'docs/02-network/firewall-rules.md') {
    foreach ($m in [regex]::Matches((Read-Text $f), '(?:enforces |^\|[^\n]*?\| |, )(\d+) (?:firewall )?rules(?: from| built| added)', 'Multiline')) {
        if ([int]$m.Groups[1].Value -ne $rules.Count) { Add-Problem $f "says $($m.Groups[1].Value) rules. The rule file has $($rules.Count)." }
    }
}
# Every rule number in the design tables must exist on the firewall, and the other way round
$prefix = @{ 'MGMT (10)' = 'MGMT'; 'SERVERS (20)' = 'SERVERS'; 'USERS (30)' = 'USERS'; 'PRINT/VOIP (40)' = 'PRINT'; 'GUEST (99)' = 'GUEST'; 'WAN' = 'WAN' }
$onFirewall = @($rules | ForEach-Object { [regex]::Match($_.description, '^[A-Z]+-\d+').Value } | Sort-Object -Unique)
$onPage = @(foreach ($tab in $prefix.Keys) {
    $i = $matrix.IndexOf('=== "' + $tab + '"')
    if ($i -lt 0) { Add-Problem $matrixFile "has no rule tab for $tab."; continue }
    foreach ($r in (Get-Table $matrix.Substring($i) '^\s*\| # \| Action')) { '{0}-{1:00}' -f $prefix[$tab], [int]$r[0] }
}) | Sort-Object -Unique
$diff = @(Compare-Object @($onFirewall) @($onPage) | ForEach-Object { $_.InputObject })
if ($diff.Count) { Add-Problem $matrixFile "rules differ from the rule file: $($diff -join ', ')." }

# ---------- 6. Tests ----------
$testFile = 'docs/05-operations/test-plan.md'
$testText = Read-Text $testFile
$testIds = @([regex]::Matches($testText, '(?m)^\| ([A-Z]{2,3}-\d{2}) \|') | ForEach-Object { $_.Groups[1].Value })
foreach ($g in $testIds | Group-Object | Where-Object Count -gt 1) { Add-Problem $testFile "$($g.Name) is defined more than once." }
$core = @($testIds | Where-Object { $_ -notlike 'WF-*' }).Count
$areas = @($testIds | ForEach-Object { $_.Split('-')[0] } | Sort-Object -Unique) -join '|'
foreach ($p in $livePages) {
    foreach ($m in [regex]::Matches($p.Text, "\b(?:$areas)-\d{2}\b")) {
        if ($testIds -notcontains $m.Value) { Add-Problem $p.Rel "mentions test $($m.Value), which is not in the Test Plan." }
    }
    foreach ($m in [regex]::Matches($p.Text, "\b($areas)-01\*{0,2} to \*{0,2}\1-(\d{2})\b")) {
        $lastId = @($testIds | Where-Object { $_ -like "$($m.Groups[1].Value)-*" } | Sort-Object)[-1]
        if ($m.Groups[2].Value -ne $lastId.Split('-')[1]) { Add-Problem $p.Rel "says '$($m.Value)'. The last one in the Test Plan is $lastId." }
    }
    foreach ($m in [regex]::Matches($p.Text, '\b(\d{2,3})[- ]tests?\b')) {
        if ([int]$m.Groups[1].Value -ne $core) { Add-Problem $p.Rel "says '$($m.Value)'. The Test Plan has $core, not counting the Wi-Fi stretch tests." }
    }
}

# ---------- 7. ADR status ----------
foreach ($r in (Get-Table (Read-Text 'docs/01-design/adr/index.md') '^\| ADR \| Decision \| Status')) {
    $file = [regex]::Match($r[0], '\(([^)]+)\)').Groups[1].Value
    $m = [regex]::Match((Read-Text "docs/01-design/adr/$file"), '\*\*Status:\*\* (\w+)')
    if ($r[2] -notlike "$($m.Groups[1].Value)*") { Add-Problem 'docs/01-design/adr/index.md' "$file is '$($m.Groups[1].Value)' on its page and '$($r[2])' in the index." }
}

# ---------- 8. Links, images and image names ----------
foreach ($p in $pages) {
    $noCode = [regex]::Replace($p.Text, '(?ms)^\s*```.*?^\s*```', '')
    foreach ($m in [regex]::Matches($noCode, '\]\(([^)\s]+)(?:\s+"[^"]*")?\)')) {
        $target = ($m.Groups[1].Value -split '#')[0]
        if (-not $target -or $target -match '^(https?:|mailto:)') { continue }
        if (-not (Test-Path -LiteralPath (Join-Path $p.Dir ([uri]::UnescapeDataString($target))))) { Add-Problem $p.Rel "links to $target, which does not exist." }
    }
}
$sessionsText = Read-Text $sessionsFile
foreach ($m in [regex]::Matches($sessionsText, '`([a-z0-9-]+\.(?:png|jpg))`')) {
    if (-not (Test-Path -LiteralPath (Join-Path $docs "assets/img/$($m.Groups[1].Value)"))) { Add-Problem $sessionsFile "names the image $($m.Groups[1].Value), which does not exist." }
}
$patterns = @{}
foreach ($s in 'scripts/publish.ps1', 'scripts/approve-screenshot.ps1') {
    $patterns[$s] = [regex]::Match((Read-Text $s), "(?m)^\`$ImageNamePattern = '([^']+)'").Groups[1].Value
    foreach ($c in $codes) {
        if ("$($c.ToLower())-topic.png" -notmatch $patterns[$s]) { Add-Problem $s "would refuse screenshots from session $c." }
    }
}
if (@($patterns.Values | Sort-Object -Unique).Count -ne 1) { Add-Problem 'scripts/approve-screenshot.ps1' 'allows different image names from publish.ps1.' }
$template = Read-Text 'docs/00-project/page-template.md'
foreach ($m in [regex]::Matches($template, '([A-Za-z0-9-]+\.png)')) {
    if ($m.Value -notmatch $patterns['scripts/publish.ps1']) { Add-Problem 'docs/00-project/page-template.md' "the sample image name $($m.Value) would be refused." }
}

# ---------- 9. Publish time ----------
$task = [regex]::Match((Read-Text 'docs/00-project/workflow.md'), "-Daily -At '(\d+:\d+)\s*PM'").Groups[1].Value
foreach ($f in 'docs/00-project/workflow.md', 'scripts/publish.ps1', 'scripts/approve-screenshot.ps1') {
    foreach ($m in [regex]::Matches((Read-Text $f), '(?<![:\d])(\d{1,2}:\d{2}) PM\b')) {
        if ($m.Groups[1].Value -ne $task) { Add-Problem $f "says $($m.Value). The scheduled task runs at $task PM." }
    }
}

# ---------- 10. Words that must never be published ----------
if (Test-Path -LiteralPath $PrivateWords) {
    $words = @(Get-Content -LiteralPath $PrivateWords | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    foreach ($p in $pages) {
        foreach ($w in $words) { if ($p.Text -match ('(?i)\b' + [regex]::Escape($w) + '\b')) { Add-Problem $p.Rel 'contains a word from the private never-publish list.' } }
    }
}

# ---------- Result ----------
$problems = @($problems | Select-Object -Unique)
if ($problems.Count -eq 0) {
    Write-Output "Site check passed: $($pages.Count) pages, $($done.Count) of $total sessions done, $($rules.Count) firewall rules, $($testIds.Count) tests."
    exit 0
}
$problems | ForEach-Object { Write-Output $_ }
exit 1
