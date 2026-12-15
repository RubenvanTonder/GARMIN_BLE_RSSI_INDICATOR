<#
.SYNOPSIS
    Generates offline SVG previews of every BLE_RSSI_INDICATOR UI state.

.DESCRIPTION
    Mirrors BLE_RSSI_INDICATORView.onUpdate() / drawBars() geometry for the
    epix2 (260x260 round) so the UI can be reviewed without starting the
    simulator. Output: preview\*.svg (one file per state) plus
    preview\index.html linking them all.

    States generated:
      empty-stopped.svg      Stopped, no devices (play icon)
      empty-scanning.svg     Scanning..., no devices (lock icon)
      browse-list.svg        3-device sliding list, middle selected (lock icon)
      browse-level0..5.svg   Browsing a device at each bar level (lock icon)
      locked-level0..5.svg   Locked onto a device at each bar level (unlock icon)
      menu.svg               Main menu (5 items)

    Font sizes are approximations of the Monkey C FONT_* constants
    (XTINY/TINY/SMALL/MEDIUM/LARGE). The layout bitmap (monkey.png) drawn
    by View.onUpdate under the custom drawing is noted, not embedded.

.PARAMETER OutDir
    Output folder. Default: <repo>\preview

.EXAMPLE
    .\tools\Generate-UIPreview.ps1
    .\tools\Generate-UIPreview.ps1 -OutDir .\preview
#>
[CmdletBinding()]
param(
    [string]$OutDir = (Join-Path $PSScriptRoot "..\preview")
)

$ErrorActionPreference = 'Stop'

# --- epix2 geometry (mirrors onUpdate / drawBars / drawDeviceList) -------
$W = 260
$H = 260
$CX = $W / 2
$HeaderY = [int]($H * 0.18)
$NameY = [int]($H * 0.30)
$RssiY = [int]($H * 0.44)
$BarsY = [int](($H * 62) / 100)
$SubY = [int]($H * 0.70)
$RowY0 = [int](($H * 34) / 100)
$RowH = [int](($H * 15) / 100)
$CountY = [int]($H * 0.82)

$BarWidth = 18
$BarGap = 6
$BarHeights = @(10, 13, 16, 19, 22)
$BarColors = @('#FF0000', '#FFA500', '#FFFF00', '#00FF00', '#00FF00')  # red, orange, yellow, green, green
$Unlit = '#404040'  # COLOR_DK_GRAY approx

# FONT_* approximations (px, epix2)
$FontXtiny = 14
$FontTiny = 16
$FontSmall = 20
$FontMedium = 24
$FontLarge = 32

function Escape-Xml([string]$s) {
    return $s -replace '&', '&amp;' -replace '<', '&lt;' -replace '>', '&gt;'
}

function New-Text {
    param([int]$X, [int]$Y, [int]$Size, [string]$Color, [string]$Text)
    return ('<text x="{0}" y="{1}" font-family="Segoe UI, Arial, sans-serif" font-size="{2}" fill="{3}" text-anchor="middle" dominant-baseline="central">{4}</text>' -f $X, $Y, $Size, $Color, (Escape-Xml $Text))
}

function New-Bars {
    param([int]$Level)
    $total = 5 * $BarWidth + 4 * $BarGap
    $startX = [int](($W - $total) / 2)
    $parts = @()
    for ($i = 0; $i -lt 5; $i++) {
        $fill = if (($i + 1) -le $Level) { $BarColors[$i] } else { $Unlit }
        $x = $startX + $i * ($BarWidth + $BarGap)
        $h = $BarHeights[$i]
        $parts += ('<rect x="{0}" y="{1}" width="{2}" height="{3}" fill="{4}"/>' -f $x, ($BarsY - $h), $BarWidth, $h, $fill)
    }
    return ($parts -join "`n")
}

function New-MiniBars {
    param([int]$Cx, [int]$Cy, [int]$Level)
    $barW = 7; $gap = 3
    $total = 5 * $barW + 4 * $gap
    $startX = $Cx - [int]($total / 2)
    $parts = @()
    for ($i = 0; $i -lt 5; $i++) {
        $fill = if (($i + 1) -le $Level) { $BarColors[$i] } else { $Unlit }
        $h = 5 + $i * 2
        $parts += ('<rect x="{0}" y="{1}" width="{2}" height="{3}" fill="{4}"/>' -f ($startX + $i * ($barW + $gap)), ($Cy - $h), $barW, $h, $fill)
    }
    return ($parts -join "`n")
}

function New-ButtonIcons {
    param([string]$StartIcon)  # play | lock | unlock
    $parts = @()
    # UP/DOWN arrows (left edge) — hidden while locked (no browsing then)
    if ($StartIcon -ne 'unlock') {
        $ux = [int]($W * 0.10); $uy = [int]($H * 0.34)
        $parts += ('<polygon points="{0},{1} {2},{3} {4},{5}" fill="#FFFFFF"/>' -f $ux, ($uy - 9), ($ux - 9), ($uy + 5), ($ux + 9), ($uy + 5))
        $dy = [int]($H * 0.66)
        $parts += ('<polygon points="{0},{1} {2},{3} {4},{5}" fill="#FFFFFF"/>' -f $ux, ($dy + 9), ($ux - 9), ($dy - 5), ($ux + 9), ($dy - 5))
    }
    # START icon (top-right status indicator)
    $ix = [int]($W * 0.82); $cy = [int]($H * 0.18)
    if ($StartIcon -eq 'play') {
        $parts += ('<polygon points="{0},{1} {2},{3} {4},{5}" fill="#00FF00"/>' -f ($ix - 7), ($cy - 10), ($ix - 7), ($cy + 10), ($ix + 10), $cy)
    } elseif ($StartIcon -eq 'lock') {
        $parts += ('<rect x="{0}" y="{1}" width="16" height="12" fill="#FF0000"/>' -f ($ix - 8), ($cy - 3))
        $parts += ('<path d="M {0} {1} A 8 8 0 0 1 {2} {1}" fill="none" stroke="#FF0000" stroke-width="2"/>' -f ($ix - 8), ($cy - 3), ($ix + 8))
        $parts += ('<circle cx="{0}" cy="{1}" r="3" fill="#000000"/>' -f $ix, ($cy + 3))
    } else {
        # Key glyph: ring bow + diagonal shaft + teeth (orange)
        $bx = $ix - 5; $by = $cy - 5
        $parts += ('<circle cx="{0}" cy="{1}" r="5" fill="none" stroke="#FFA500" stroke-width="2"/>' -f $bx, $by)
        $parts += ('<line x1="{0}" y1="{1}" x2="{2}" y2="{3}" stroke="#FFA500" stroke-width="2"/>' -f ($bx + 3), ($by + 3), ($ix + 8), ($cy + 8))
        $parts += ('<line x1="{0}" y1="{1}" x2="{2}" y2="{3}" stroke="#FFA500" stroke-width="2"/>' -f ($ix + 4), ($cy + 4), ($ix + 4), ($cy + 9))
        $parts += ('<line x1="{0}" y1="{1}" x2="{2}" y2="{3}" stroke="#FFA500" stroke-width="2"/>' -f ($ix + 8), ($cy + 8), ($ix + 8), ($cy + 12))
    }
    return ($parts -join "`n")
}

function New-WatchSvg {
    param([string]$Title, [string]$Body)
    return @"
<svg xmlns="http://www.w3.org/2000/svg" width="520" height="520" viewBox="0 0 $W $H">
  <title>$Title</title>
  <circle cx="130" cy="130" r="129" fill="#000000"/>
  <circle cx="130" cy="130" r="129" fill="none" stroke="#333333" stroke-width="2"/>
$Body
</svg>
"@
}

function New-MainView {
    param(
        [string]$Header,          # e.g. "Stopped  0", "Scanning...  3", "LOCKED  3"
        [string]$Name,            # device name or $null
        [int]$Rssi,               # filtered dBm (ignored when $Name is $null)
        [int]$Level,              # bar level 0..5 (ignored when $Name is $null)
        [string]$Sub,             # "Tracking device..." or $null
        [bool]$Locked,
        [bool]$Empty,
        [string]$StartIcon        # play | lock | unlock
    )
    $b = @()
    $b += New-Text $CX $HeaderY $FontTiny '#FFFFFF' $Header
    if ($Empty) {
        $b += New-Text $CX ([int]($H * 0.42)) $FontSmall '#AAAAAA' 'No devices yet'
    } elseif ($Locked) {
        $b += New-Text $CX $NameY $FontSmall '#00FF00' $Name
        $b += New-Text $CX $RssiY $FontLarge '#00FF00' "$Rssi dBm"
        $b += New-Bars $Level
        $b += New-Text $CX $SubY $FontXtiny '#AAAAAA' $Sub
    } else {
        $b += New-Text $CX $NameY $FontSmall '#FFFFFF' $Name
        $b += New-Text $CX ([int]($H * 0.42)) $FontSmall '#FFFFFF' "$Rssi dBm"
        $b += New-Bars $Level
        $b += New-Text $CX $SubY $FontXtiny '#AAAAAA' $Sub
    }
    $b += New-ButtonIcons $StartIcon
    return New-WatchSvg "BLE_RSSI_INDICATOR - $Header" ($b -join "`n")
}

function New-ListView {
    # 3-row sliding list, middle row selected. Devices: HR-Strap (-58, lvl5),
    # Beacon-A (-70, lvl3, selected), Temp-Sensor (-85, lvl1).
    $b = @()
    $b += New-Text $CX $HeaderY $FontTiny '#FFFFFF' 'Scanning...  5'
    $rows = @(
        @{ Name = 'HR-Strap';    Rssi = -58; Level = 5; Selected = $false },
        @{ Name = 'Beacon-A';    Rssi = -70; Level = 3; Selected = $true },
        @{ Name = 'Temp-Sensor'; Rssi = -85; Level = 1; Selected = $false }
    )
    for ($r = 0; $r -lt $rows.Count; $r++) {
        $row = $rows[$r]
        $y = $RowY0 + $r * $RowH
        if ($row.Selected) {
            $color = '#FFFFFF'
        } else {
            $color = '#AAAAAA'
        }
        $b += New-Text $CX ($y - 8) $FontXtiny $color $row.Name
        $b += New-Text $CX ($y + 10) $FontXtiny $color "$($row.Rssi) dBm"
        $b += New-MiniBars ([int]($W * 0.78)) ($y + 2) $row.Level
    }
    $b += New-Text $CX $CountY $FontXtiny '#AAAAAA' '3 / 5'
    $b += New-ButtonIcons 'lock'
    return New-WatchSvg 'BLE_RSSI_INDICATOR - Device list' ($b -join "`n")
}

function New-MenuSvg {
    $items = @('Start Scan', 'Stop Scan', 'Lock Device', 'Unlock', 'Clear List')
    $b = @()
    $b += New-Text $CX 34 $FontTiny '#FFFFFF' 'BLE_RSSI_INDICATOR'
    $y = 78
    foreach ($item in $items) {
        $b += ('<rect x="30" y="{0}" width="200" height="30" fill="#1A1A1A" stroke="#333333"/>' -f ($y - 15))
        $b += New-Text $CX $y $FontSmall '#FFFFFF' $item
        $y += 36
    }
    return New-WatchSvg 'BLE_RSSI_INDICATOR - Menu' ($b -join "`n")
}

# --- Generate ---------------------------------------------------------------
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$files = [ordered]@{}

$files['empty-stopped.svg'] = New-MainView -Header 'Stopped  0' -Name $null -Rssi 0 -Level 0 -Sub $null -Locked $false -Empty $true -StartIcon 'play'
$files['empty-scanning.svg'] = New-MainView -Header 'Scanning...  0' -Name $null -Rssi 0 -Level 0 -Sub $null -Locked $false -Empty $true -StartIcon 'lock'
$files['browse-list.svg'] = New-ListView

# Representative filtered RSSI per level (rising thresholds: 1:-90 2:-80 3:-72 4:-67 5:-62)
$levelRssi = @{ 0 = -95; 1 = -85; 2 = -76; 3 = -70; 4 = -65; 5 = -58 }
for ($lvl = 0; $lvl -le 5; $lvl++) {
    $files["browse-level$lvl.svg"] = New-MainView -Header 'Scanning...  3' -Name 'HR-Strap' -Rssi $levelRssi[$lvl] -Level $lvl -Sub '2 / 3' -Locked $false -Empty $false -StartIcon 'lock'
    $files["locked-level$lvl.svg"] = New-MainView -Header 'LOCKED  3' -Name 'HR-Strap' -Rssi $levelRssi[$lvl] -Level $lvl -Sub 'Tracking device...' -Locked $true -Empty $false -StartIcon 'unlock'
}

$files['menu.svg'] = New-MenuSvg

foreach ($name in $files.Keys) {
    $path = Join-Path $OutDir $name
    [System.IO.File]::WriteAllText($path, $files[$name], (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "Wrote $path"
}

# Index page linking every preview
$links = ($files.Keys | ForEach-Object { '    <li><a href="{0}">{0}</a></li>' -f $_ }) -join "`n"
$index = @"
<!DOCTYPE html>
<html lang="en">
<head><meta charset="utf-8"><title>BLE_RSSI_INDICATOR UI Preview</title>
<style>body{background:#111;color:#eee;font-family:Segoe UI,Arial,sans-serif} a{color:#8cf} img{width:260px;height:260px}</style></head>
<body>
<h1>BLE_RSSI_INDICATOR UI Preview (epix2 260x260)</h1>
<p>Generated by tools/Generate-UIPreview.ps1 — mirrors onUpdate()/drawBars(). Font sizes approximate FONT_* constants; layout monkey bitmap not embedded.</p>
<ul>
$links
</ul>
</body>
</html>
"@
$indexPath = Join-Path $OutDir 'index.html'
[System.IO.File]::WriteAllText($indexPath, $index, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "Wrote $indexPath"
Write-Host "Done: $($files.Count) SVG previews in $OutDir"
