<#
.SYNOPSIS
    Approves a redacted screenshot or photo for publishing: strips hidden metadata,
    checks the name, and copies it into the repo's docs/assets/img folder.

.DESCRIPTION
    This is the only way images should enter the repo. The workflow is:
      raw capture  -> C:\Lab\screenshots (ShareX) or C:\Lab\photos (iPhone import)
      redact/crop  -> save as <session>-<topic>.png|jpg in ...\redacted\
      approve      -> this script copies it to C:\Lab\repo\docs\assets\img
      publish      -> publish.ps1 commits it at 10:00 PM

    What the script enforces:
      - The source must be in C:\Lab\screenshots\redacted or C:\Lab\photos\redacted.
      - The name must be <session>-<topic>.png or .jpg (lowercase, hyphens), e.g. p2-publish-task.png.
      - An existing image is never overwritten.
      - The image is redrawn into a new file, which drops all hidden metadata
        (iPhone GPS location, camera serial, editing software). iPhone rotation is applied first
        so photos stay the right way up.

.PARAMETER Source
    Full path of the redacted file.

.PARAMETER Name
    Optional new file name. Defaults to the source file's name in lowercase.

.EXAMPLE
    C:\Lab\repo\scripts\approve-screenshot.ps1 -Source C:\Lab\screenshots\redacted\p2-sharex-autostart.png

.NOTES
    Project: Desert Peak Engineering lab (fictional client). Session P2.
    Target: Windows PowerShell 5.1 on Desktop-76. Keep this file ASCII only.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Source,
    [string]$Name,
    [string]$RepoRoot = 'C:\Lab\repo',
    [string[]]$ApprovedFrom = @('C:\Lab\screenshots\redacted', 'C:\Lab\photos\redacted')
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$ImageNamePattern = '^(p[0-3]|d[1-4]|sv[1-3]|s([1-9]|1[0-2])|w[1-3]|mg1|b1)-[a-z0-9]+(-[a-z0-9]+)*\.(png|jpg)$'
$ImgDir = Join-Path $RepoRoot 'docs\assets\img'

# 1. Source must exist and sit in a redacted folder
$src = (Resolve-Path -LiteralPath $Source).Path
$srcFolder = Split-Path $src -Parent
if ($ApprovedFrom -notcontains $srcFolder) {
    throw "Only files in $($ApprovedFrom -join ' or ') can be approved. Redact the capture and save it there first."
}

# 2. Work out and check the published name
if (-not $Name) { $Name = Split-Path $src -Leaf }
$Name = $Name.ToLower() -replace '\.jpeg$', '.jpg'
if ($Name -notmatch $ImageNamePattern) {
    throw "'$Name' must be named <session>-<topic>.png or .jpg, lowercase with hyphens, e.g. p2-publish-task.png."
}
$dest = Join-Path $ImgDir $Name
if (Test-Path -LiteralPath $dest) {
    throw "$Name is already in docs/assets/img. Choose a new name; existing images are never overwritten."
}

# 3. Redraw the image into a clean bitmap (drops EXIF/GPS and all other metadata)
$img = [System.Drawing.Image]::FromFile($src)
try {
    $orientationId = 0x0112   # EXIF orientation set by phones
    if ($img.PropertyIdList -contains $orientationId) {
        switch ([int]$img.GetPropertyItem($orientationId).Value[0]) {
            2 { $img.RotateFlip([System.Drawing.RotateFlipType]::RotateNoneFlipX) }
            3 { $img.RotateFlip([System.Drawing.RotateFlipType]::Rotate180FlipNone) }
            4 { $img.RotateFlip([System.Drawing.RotateFlipType]::Rotate180FlipX) }
            5 { $img.RotateFlip([System.Drawing.RotateFlipType]::Rotate90FlipX) }
            6 { $img.RotateFlip([System.Drawing.RotateFlipType]::Rotate90FlipNone) }
            7 { $img.RotateFlip([System.Drawing.RotateFlipType]::Rotate270FlipX) }
            8 { $img.RotateFlip([System.Drawing.RotateFlipType]::Rotate270FlipNone) }
        }
    }
    $clean = New-Object System.Drawing.Bitmap($img.Width, $img.Height)
    try {
        $g = [System.Drawing.Graphics]::FromImage($clean)
        $g.DrawImage($img, 0, 0, $img.Width, $img.Height)
        $g.Dispose()

        if ($Name.EndsWith('.jpg')) {
            $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
            $params = New-Object System.Drawing.Imaging.EncoderParameters(1)
            $params.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, [long]90)
            $clean.Save($dest, $codec, $params)
        }
        else {
            $clean.Save($dest, [System.Drawing.Imaging.ImageFormat]::Png)
        }
    }
    finally { $clean.Dispose() }
}
finally { $img.Dispose() }

Write-Host "Approved: $Name -> docs/assets/img (metadata removed). It publishes at the next 10:00 PM run."
