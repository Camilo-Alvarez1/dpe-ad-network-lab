# Capture and Publish Workflow

> **Session:** P2 · **Date:** Dec 11, 2026 (checks extended Dec 24) · **Status:** Complete

## Summary

Every screenshot and photo on this site goes through one path: capture, review, approve, publish. Raw captures stay outside the repo, only reviewed and renamed images can enter it, and a nightly job publishes what has been approved. The lab gets documented as it is built, and nothing sensitive reaches the public site by accident.

```mermaid
flowchart TB
    subgraph review["1 · Capture and review"]
        direction LR
        A["ShareX capture<br/>C:\Lab\screenshots"] --> C{"Review<br/>for secrets"}
        B["iPhone photo<br/>C:\Lab\photos\iPhone"] --> C
        C -->|"crop or blur,<br/>rename"| D["redacted folder<br/>session-topic.png"]
    end
    subgraph approve["2 · Approve"]
        direction LR
        E["approve-screenshot.ps1<br/>strips metadata"] --> F["repo<br/>docs/assets/img"]
    end
    subgraph publish["3 · Publish"]
        direction LR
        G["publish.ps1<br/>10:00 PM nightly"] --> H["GitHub main"]
        H -->|"GitHub Actions"| I["Docs site"]
    end
    review --> approve
    approve --> publish
```

!!! info "How I use AI in this project"
    I use Claude, an AI assistant, as a working partner: it drafts pages from my session notes, suggests commands, and does a first check of every screenshot for sensitive data. I run every command, review and edit every page, and approve every image myself. Sessions move quickly because of that drafting help, not because work is skipped; each claim on this site is backed by command output or a screenshot from my own lab.

## Design decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Where raw captures live | `C:\Lab\screenshots` and `C:\Lab\photos`, outside the repo | A file that is not in the repo cannot be committed, whatever goes wrong |
| Gate into the repo | `scripts/approve-screenshot.ps1` only | One path in, with the name, source folder and metadata checked every time |
| Image names | `<session>-<topic>.png` or `.jpg`, lowercase with hyphens | Each image maps to the session page that uses it; raw date-stamp names are easy to spot and block |
| Metadata | Every image is redrawn into a new file on approval | iPhone photos carry GPS location; redrawing drops all hidden metadata |
| Publishing | `scripts/publish.ps1` from Task Scheduler at 10:00 PM | Session work publishes the same night with no manual Git steps |
| Commit identity | GitHub noreply address, passed on every commit | The personal global Git email can never appear in public history |
| Phone transfer | Download from icloud.com into `C:\Lab\photos\iPhone` | USB import found no photos (iCloud keeps originals in the cloud); the browser download works and avoids the personal OneDrive backup prompt |

## Configuration

### 1. ShareX starts at sign-in and saves to the raw folder

ShareX saves to `C:\Lab\screenshots` with the name pattern `%y-%mo-%d_%h-%mi-%s` for both region and window captures. It was not running at the start of the session, so a per-user Run entry now starts it at every sign-in.

```powershell
New-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'ShareX' `
  -Value '"C:\Program Files\ShareX\ShareX.exe" -silent' -PropertyType String -Force | Out-Null
Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' | Select-Object ShareX
```

![ShareX settings, Run entry and running process](../assets/img/p2-sharex-autostart.png)

!!! note "Capture keys"
    Alt + Print Screen captures the active window and Ctrl + Print Screen captures a region. Full-screen Print Screen is not used, because the desktop spans several monitors.

### 2. Phone photo folders

```powershell
New-Item -ItemType Directory -Force -Path C:\Lab\photos, C:\Lab\photos\redacted | Out-Null
```

![C:\Lab folder list with the new photos folder](../assets/img/p2-photo-folders.png)

Photos are downloaded from icloud.com (right-click the photo, Download, save to `C:\Lab\photos\iPhone`). On the iPhone, Settings > Photos > Transfer to Mac or PC is set to Automatic so files arrive as JPG.

![Test photo saved in C:\Lab\photos\iPhone](../assets/img/p2-photo-imported.png)

### 3. Review and approve

1. Each raw capture is checked for secrets: passwords, tokens, email addresses, serial numbers, MAC addresses, personal folders. Claude does a first visual pass and flags anything to crop or blur; I make the final call before approving.
2. The capture is cropped or blurred if needed and saved as `<session>-<topic>.png` in `C:\Lab\screenshots\redacted` (or `C:\Lab\photos\redacted`).
3. The approve script copies it into the repo:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Lab\repo\scripts\approve-screenshot.ps1 `
  -Source C:\Lab\screenshots\redacted\p2-sharex-autostart.png
```

The script refuses a file that is outside a `redacted` folder, has the wrong name, or already exists in `docs/assets/img`.

### 4. Nightly publish

`scripts/publish.ps1` stages only `docs/`, `overrides/`, `scripts/`, `mkdocs.yml`, `README.md`, `requirements.txt`, `.github/` and `.gitignore`, runs its safety checks, then commits and pushes. A failed check unstages everything, commits nothing and writes the reason to `C:\Lab\logs\publish-yyyy-MM.log`.

| Check | Blocks |
| --- | --- |
| Branch and identity | Any branch other than `main`; a repo-level email other than the noreply address |
| Raw names | Date-stamp, `IMG_`, `PXL_`, `DSC` and `Screenshot` file names |
| Image names | Anything in `docs/assets/img` not named `<session>-<topic>.png/.jpg` |
| Size | Files over 5 MB |
| Secret patterns | Private keys, password hashes, unscrubbed config secrets, GitHub and AWS tokens, API key and password assignments, MAC addresses |
| Config exports | Any switch or firewall export not named `*.scrubbed.*` |
| Site check | Pages that contradict each other (below) |

`scripts/check-site.ps1` runs before every publish and stops it if two pages disagree. Each fact has one source, and every page that repeats it must match.

| Fact | Source |
| --- | --- |
| Which sessions are done, and how many | [Session Key](sessions.md) |
| What is on each switch port, today and planned | [IP Plan](../01-design/ip-plan.md), checked against the exported switch config |
| Device addresses | [IP Plan](../01-design/ip-plan.md) |
| Firewall rules and aliases | The import files in `scripts/opnsense/` |
| Tests | [Test Plan](../05-operations/test-plan.md) |

It also finds work described as still to come in a session that is already done, broken links and missing images. It can't judge whether a sentence is true, so each page still gets a read-through.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Lab\repo\scripts\check-site.ps1
```

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Lab\repo\scripts\publish.ps1 -DryRun
```

![Publish dry run listing three files](../assets/img/p2-publish-dry-run.png)

The scheduled task runs as the everyday user, only while signed in (locked is fine), wakes the PC, and catches up if 10:00 PM was missed.

```powershell
$action    = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "C:\Lab\repo\scripts\publish.ps1"' -WorkingDirectory 'C:\Lab\repo'
$trigger   = New-ScheduledTaskTrigger -Daily -At '10:00PM'
$settings  = New-ScheduledTaskSettingsSet -StartWhenAvailable -WakeToRun -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 15)
$principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
Register-ScheduledTask -TaskName 'DPE Lab - Nightly Publish' -Action $action -Trigger $trigger -Settings $settings -Principal $principal
```

![DPE Lab - Nightly Publish: daily at 10:00 PM, runs as camil only when signed in, configured for Windows 10](../assets/img/p2-task-scheduler-fixed.png)

### 5. draw.io desktop

draw.io 32.8.0 is downloaded from the official GitHub release into `C:\Lab\installers`, its Authenticode signature is checked, and it is installed for the current user only. Diagrams are saved as editable `.drawio.svg` files in `docs/assets/diagrams`.

```powershell
$rel   = Invoke-RestMethod https://api.github.com/repos/jgraph/drawio-desktop/releases/latest
$asset = $rel.assets | Where-Object name -match '^draw\.io-[\d.]+-windows-installer\.exe$'
Invoke-WebRequest $asset.browser_download_url -OutFile "C:\Lab\installers\$($asset.name)"
Get-AuthenticodeSignature "C:\Lab\installers\$($asset.name)" | Select-Object Status, @{n='Signer';e={$_.SignerCertificate.Subject}}
```

![draw.io installer signature valid](../assets/img/p2-drawio-download.png)

## Validation

| Test | Expected | Actual |
| --- | --- | --- |
| Test capture with ShareX | File in `C:\Lab\screenshots` with a date name | `2026-12-11_20-42-28.png` |
| Approve the same image twice | Second run refused | "already in docs/assets/img", nothing overwritten |
| Approved image metadata | No text or EXIF chunks | None found; image 2560 x 1392 |
| Raw-named image in `docs/assets/img` (sandbox test) | Run blocked, nothing committed | Blocked, exit code 1 |
| Password and MAC address in a page (sandbox test) | Run blocked, nothing committed | Blocked, exit code 1 |
| Wrong repo email (sandbox test) | Run refused | Refused, exit code 1 |
| Dry run on the admin PC | 3 files listed, nothing committed | 3 files listed, nothing committed |
| First scheduled run, Dec 11, 2026, 10:00 PM | Approved images and P2 pages appear on the site | Log shows 26 files published as `cfebb94` at 10:00:05 PM; P2 pages, images and branding live on the site |

## Troubleshooting / lessons learned

- **ShareX was not running**, so captures would have fallen through to Windows and the personal OneDrive. A per-user Run entry fixes it for every sign-in. Check with `Get-Process ShareX` before a capture-heavy session.
- **The Windows Photos app did not offer an iPhone import**, even though `Get-PnpDevice` showed the phone as OK. The legacy Explorer import then found no pictures, because iCloud Photos keeps the originals in the cloud. Downloading from icloud.com works.
- **Windows PowerShell 5.1 treats Git's progress output as an error** when stderr is redirected. The publish script lowers the error preference only around Git calls.
- **Full-window browser captures pick up the profile photo and toolbar.** Use Ctrl + Print Screen around the page content, or crop before approving.

## References

- [ShareX documentation](https://getsharex.com/docs)
- [Register-ScheduledTask (Microsoft Learn)](https://learn.microsoft.com/powershell/module/scheduledtasks/register-scheduledtask)
- [Run and RunOnce registry keys (Microsoft Learn)](https://learn.microsoft.com/windows/win32/setupapi/run-and-runonce-registry-keys)
- [git-check-ignore](https://git-scm.com/docs/git-check-ignore)
- [draw.io desktop releases](https://github.com/jgraph/drawio-desktop/releases)
- [ICANN Registration Data Lookup](https://lookup.icann.org/)
