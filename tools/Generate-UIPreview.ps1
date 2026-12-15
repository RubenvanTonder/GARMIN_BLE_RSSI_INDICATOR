<#
.SYNOPSIS
    Generates offline SVG previews of every BLE_RSSI_INDICATOR UI state.

.DESCRIPTION
    Mirrors BLE_RSSI_INDICATORView.onUpdate() / drawBars() geometry for the
    epix2 (260x260 round) so the UI can be reviewed without starting the
    simulator. Output: preview\*.svg (one file per state) plus
    preview\index.html linking them all.

    States generated:
      empty-stopped.svg      Stopped, no devices
      empty-scanning.svg     Scanning..., no devices
      browse-level0..5.svg   Browsing a device at each bar level
      locked-level0..5.svg   Locked onto a device at each bar level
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

# --- epix2 geometry (mirrors onUpdate / drawBars) -------------------------
$W = 260
$H = 260
$CX = $W / 2
$HeaderY = [int]($H * 0.18)
$NameY = [int]($H * 0.38)
$RssiY = [int]($H * 0.52)
$BarsY = [int](($H * 62) / 100)
$SubY = [int]($H * 0.70)
$Hint1Y = [int]($H * 0.78)
$Hint2Y = [int]($H * 0.88)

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
        [string]$Sub,             # "Tracking device..." or "1 / 3" or $null
        [bool]$Locked,
        [bool]$Empty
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
        $b += New-Text $CX $RssiY $FontMedium '#FFFFFF' "$Rssi dBm"
        $b += New-Bars $Level
        $b += New-Text $CX $SubY $FontXtiny '#AAAAAA' $Sub
    }
    if ($Locked) {
        $b += New-Text $CX $Hint1Y $FontXtiny '#AAAAAA' 'START: Unlock'
    } else {
        $b += New-Text $CX $Hint1Y $FontXtiny '#AAAAAA' 'START: Lock  UP/DOWN: Browse'
    }
    $b += New-Text $CX $Hint2Y $FontXtiny '#AAAAAA' 'UP-hold: Menu'
    return New-WatchSvg "BLE_RSSI_INDICATOR - $Header" ($b -join "`n")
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

$files['empty-stopped.svg'] = New-MainView -Header 'Stopped  0' -Name $null -Rssi 0 -Level 0 -Sub $null -Locked $false -Empty $true
$files['empty-scanning.svg'] = New-MainView -Header 'Scanning...  0' -Name $null -Rssi 0 -Level 0 -Sub $null -Locked $false -Empty $true

# Representative filtered RSSI per level (rising thresholds: 1:-90 2:-80 3:-72 4:-67 5:-62)
$levelRssi = @{ 0 = -95; 1 = -85; 2 = -76; 3 = -70; 4 = -65; 5 = -58 }
for ($lvl = 0; $lvl -le 5; $lvl++) {
    $files["browse-level$lvl.svg"] = New-MainView -Header 'Scanning...  3' -Name 'HR-Strap' -Rssi $levelRssi[$lvl] -Level $lvl -Sub '2 / 3' -Locked $false -Empty $false
    $files["locked-level$lvl.svg"] = New-MainView -Header 'LOCKED  3' -Name 'HR-Strap' -Rssi $levelRssi[$lvl] -Level $lvl -Sub 'Tracking device...' -Locked $true -Empty $false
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
