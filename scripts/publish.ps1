<#
.SYNOPSIS
    Publishes approved lab documentation to GitHub (commit + push).

.DESCRIPTION
    Runs nightly at 10:00 PM from the Task Scheduler job "DPE Lab - Nightly Publish",
    and can also be run by hand at any time. The GitHub Action then rebuilds the docs site.

    Safety design (why raw screenshots can never be published by accident):
      1. Only files already inside the repo can be published. Raw captures live in
         C:\Lab\screenshots and C:\Lab\photos, which are outside the repo.
      2. Only these repo paths are staged: docs/, overrides/, scripts/, mkdocs.yml, README.md,
         requirements.txt, .github/, .gitignore. Anything else is left alone and listed in the log.
      3. Images in docs/assets/img must be named <session>-<topic>.png or .jpg, the name
         approve-screenshot.ps1 enforces. Raw-looking names (date stamps, IMG_, PXL_,
         Screenshot) anywhere in the commit stop the run.
      4. Text files are scanned for secret patterns (private keys, tokens, password
         assignments, password hashes, config file secrets, MAC addresses). Config exports
         must be named *.scrubbed.*. .gitignore also blocks exports, ISOs and key files.
      5. check-site.ps1 compares the pages with each other (session count, switch ports,
         addresses, firewall rules, tests, links). A contradiction stops the run.
      6. Commits use the repo's GitHub noreply identity only, passed on every commit,
         so the personal global Git email can never be used.
    If any check fails, nothing is committed, files are unstaged (never deleted),
    the reason is written to the log, and the script exits with code 1.

.PARAMETER DryRun
    Shows what would be published, then unstages everything. Commits and pushes nothing.

.PARAMETER RepoRoot
    The local clone. Default C:\Lab\repo.

.PARAMETER LogDir
    Where the monthly log file goes. Default C:\Lab\logs (publish-yyyy-MM.log).

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File C:\Lab\repo\scripts\publish.ps1 -DryRun

.NOTES
    Project: Desert Peak Engineering lab (fictional client). Session P2.
    Target: Windows PowerShell 5.1 on Desktop-76. Keep this file ASCII only.
#>
[CmdletBinding()]
param(
    [switch]$DryRun,
    [string]$RepoRoot = 'C:\Lab\repo',
    [string]$LogDir   = 'C:\Lab\logs'
)

$ErrorActionPreference = 'Stop'

# ---------- Settings ----------
$GitName      = 'Camilo Alvarez'
$GitEmail     = '180371907+Camilo-Alvarez1@users.noreply.github.com'   # GitHub noreply, never a real address
$Branch       = 'main'
$AllowedPaths = @('docs', 'overrides', 'scripts', 'mkdocs.yml', 'README.md', 'requirements.txt', '.github', '.gitignore')
$MaxFileBytes = 5MB

# Approved image names: <session>-<topic>.png|jpg, sessions P0-P3, D1-D4, SV1-SV3, S1-S12, W1-W3, MG1, B1
$ImageNamePattern = '^(p[0-3]|d[1-4]|sv[1-3]|s([1-9]|1[0-2])|w[1-3]|mg1|b1)-[a-z0-9]+(-[a-z0-9]+)*\.(png|jpg)$'

# Names that mean "raw capture, not reviewed": ShareX date stamps, phone and Windows defaults
$RawNamePattern = '(^|/)(\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}|IMG_|PXL_|DSC|Screenshot|chrome_)[^/]*$'

# Text that should never reach a public repo
$SecretPatterns = [ordered]@{
    'a private key block'     = '-----BEGIN [A-Z ]*PRIVATE KEY-----'
    'a GitHub token'          = '\b(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{36}\b|github_pat_[A-Za-z0-9_]{20,}'
    'an AWS access key'       = '\bAKIA[0-9A-Z]{16}\b'
    'an API key or token'     = '(api[_-]?key|api[_-]?token|secret)\s*[:=]\s*[''"]?[A-Za-z0-9_\-]{16,}'
    'a password assignment'   = '(password|passwd|pwd)\s*[:=]\s*[''"]?[^\s''"|]{6,}'
    'a password hash'         = '\$(2[abxy]|5|6|y)\$[A-Za-z0-9./$=,]{20,}'
    'an unscrubbed config secret' = '<(password|prv|authorizedkeys|apikeys|secret|privatekey|psk|otp_seed)>(?!REDACTED)[^<\s][^<]*<'
    'an encoded private key'  = 'LS0tLS1CRUdJTi(BQUklWQVRF|BSU0EgUFJJ|BFQyBQUklW|BFTkNSWVBU)'
    'a MAC address'           = '\b([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}\b'
}
# Config exports may only be published as scrubbed copies
$RawConfigPattern = '(?i)(config.*\.xml|\.cfg|\.conf)$'

$TextExtensions = '\.(md|yml|yaml|ps1|psm1|psd1|csv|txt|json|xml|svg|html|css|js|ini|cfg|conf)$'

# ---------- Helpers ----------
function Write-Log {
    param([string]$Message)
    $line = '{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $Message
    Write-Host $line
    Add-Content -Path $script:LogFile -Value $line
}

# Runs git and throws if it fails. No param block on purpose, so options like -c pass straight to git.
# Git writes progress to stderr; 'Continue' stops Windows PowerShell 5.1 treating that as an error.
function Invoke-Git {
    $saved = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $out = & git @args 2>&1 | ForEach-Object { $_.ToString() }
    $code = $LASTEXITCODE
    $ErrorActionPreference = $saved
    if ($code -ne 0) { throw ('git {0} failed: {1}' -f ($args -join ' '), ($out -join ' ')) }
    return $out
}

# ---------- Main ----------
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$script:LogFile = Join-Path $LogDir ('publish-{0:yyyy-MM}.log' -f (Get-Date))
$env:GIT_TERMINAL_PROMPT = '0'   # fail instead of waiting for a login prompt nobody will see at 10:00 PM

try {
    Write-Log ('=== Publish run started{0} ===' -f $(if ($DryRun) { ' (dry run)' } else { '' }))

    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw 'git is not on PATH.' }
    Set-Location $RepoRoot

    # 1. Right branch
    $current = (Invoke-Git rev-parse --abbrev-ref HEAD | Select-Object -First 1).Trim()
    if ($current -ne $Branch) { throw "On branch '$current', expected '$Branch'." }

    # 2. Repo-level identity must be the noreply address
    $repoEmail = (Invoke-Git config --local user.email | Select-Object -First 1).Trim()
    if ($repoEmail -ne $GitEmail) { throw "Repo-level user.email is '$repoEmail', expected the GitHub noreply address." }

    # 3. Nothing staged by hand (so a failed run can safely unstage everything)
    $preStaged = @(Invoke-Git diff --cached --name-only | Where-Object { $_ })
    if ($preStaged.Count -gt 0) { throw ('Files were already staged by hand: {0}. Commit or unstage them first.' -f ($preStaged -join ', ')) }

    # 4. Catch up with GitHub first (fast-forward only, never a merge)
    if (-not $DryRun) { Invoke-Git pull --ff-only --quiet origin $Branch | Out-Null }

    # 5. Stage only the allowed paths (.gitignore still applies)
    $existing = @($AllowedPaths | Where-Object { Test-Path (Join-Path $RepoRoot $_) })
    Invoke-Git add --all -- @existing | Out-Null

    $staged = @(Invoke-Git diff --cached --name-only | Where-Object { $_ })
    $leftAlone = @(Invoke-Git status --porcelain | Where-Object { $_ -match '^( .|\?\?)' })
    foreach ($l in $leftAlone) { Write-Log "Left alone (outside publish paths): $($l.Substring(3))" }

    if ($staged.Count -eq 0) {
        Write-Log 'Nothing new to publish.'
        exit 0
    }

    # 6. Safety checks on every added or changed file
    $problems = New-Object System.Collections.Generic.List[string]
    $toCheck = @(Invoke-Git diff --cached --name-only --diff-filter=ACMR | Where-Object { $_ })
    foreach ($f in $toCheck) {
        $leaf = Split-Path $f -Leaf
        $full = Join-Path $RepoRoot $f

        if ($f -match $RawNamePattern) {
            $problems.Add("$f : raw capture name. Redact it, then add it with approve-screenshot.ps1.")
        }
        if ($f -like 'docs/assets/img/*' -and $leaf -ne '.gitkeep' -and $leaf -notmatch $ImageNamePattern) {
            $problems.Add("$f : image names must be <session>-<topic>.png or .jpg (lowercase, hyphens).")
        }
        if ($leaf -match $RawConfigPattern -and $leaf -notlike '*.scrubbed.*') {
            $problems.Add("$f : raw config export. Only a copy named *.scrubbed.* can be published.")
        }
        if ((Get-Item -LiteralPath $full -Force).Length -gt $MaxFileBytes) {
            $problems.Add("$f : larger than 5 MB.")
        }
        if ($leaf -match $TextExtensions) {
            $text = Get-Content -LiteralPath $full -Raw
            foreach ($kind in $SecretPatterns.Keys) {
                if ($text -match $SecretPatterns[$kind]) { $problems.Add("$f : contains what looks like $kind.") }
            }
        }
    }

    # 7. The pages must agree with each other
    $checkScript = Join-Path $RepoRoot 'scripts\check-site.ps1'
    $checkOut = @(& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $checkScript -RepoRoot $RepoRoot)
    if ($LASTEXITCODE -ne 0) {
        if ($checkOut.Count -eq 0) { $problems.Add('check-site.ps1 did not finish. Run it by hand to see why.') }
        foreach ($line in $checkOut) { $problems.Add($line) }
    }
    else { Write-Log ($checkOut -join ' ') }

    if ($problems.Count -gt 0) {
        Invoke-Git reset --quiet | Out-Null      # unstage only; files on disk are untouched
        foreach ($p in $problems) { Write-Log "BLOCKED  $p" }
        throw "$($problems.Count) problem(s) found. Nothing was committed."
    }

    Write-Log "Ready to publish $($staged.Count) file(s):"
    foreach ($f in $staged) { Write-Log "  $f" }

    if ($DryRun) {
        Invoke-Git reset --quiet | Out-Null
        Write-Log 'Dry run: nothing committed or pushed.'
        exit 0
    }

    # 8. Commit with the noreply identity, then push
    $message = 'Auto-publish {0:yyyy-MM-dd HH:mm}: {1} file(s)' -f (Get-Date), $staged.Count
    Invoke-Git -c "user.name=$GitName" -c "user.email=$GitEmail" commit --quiet -m $message | Out-Null
    Invoke-Git push --quiet origin $Branch | Out-Null
    $sha = (Invoke-Git rev-parse --short HEAD | Select-Object -First 1).Trim()
    Write-Log "Published $sha to origin/$Branch. The site rebuilds in about 2 minutes."
    exit 0
}
catch {
    Write-Log "FAILED  $($_.Exception.Message)"
    exit 1
}
