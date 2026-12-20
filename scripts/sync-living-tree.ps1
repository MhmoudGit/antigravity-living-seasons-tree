<#
.SYNOPSIS
  Living Seasons Tree — Live clock-synced photorealistic animated tree & dark atmospheric theme generator.

.DESCRIPTION
  Reads the laptop's local clock (or an explicit -Hour override), smoothly pixel-blends the
  two surrounding pixel-aligned 1344x756 photorealistic seasonal stages (Dawn, Morning Full Green,
  Autumn Midday, Late Autumn Dusk, Winter Night), wraps the result in self-contained Home & Chat
  SVGs with live CSS @keyframes animations (falling autumn leaves, winter snowfall, twinkling stars,
  morning pollen motes), and atomically updates the Antigravity theme JSON + SVG assets.
#>

param(
  [double]$Hour = -1,
  [string]$ThemeId = "living-seasons-live",
  [string]$ThemeLabel = "Living Seasons (Live)",
  [string]$AssetPrefix = "live"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Drawing

$script:Inv = [System.Globalization.CultureInfo]::InvariantCulture
function Fmt([double]$v, [int]$d = 1) {
  return [math]::Round($v, $d).ToString("F$d", $script:Inv)
}

$PluginRoot = Split-Path -Parent $PSScriptRoot
$ThemesDir  = Join-Path $PluginRoot "themes"
$AssetsDir  = Join-Path $PluginRoot "assets"
$StagesDir  = Join-Path $AssetsDir  "stages"

New-Item -ItemType Directory -Force -Path $ThemesDir | Out-Null
New-Item -ItemType Directory -Force -Path $AssetsDir | Out-Null

# Resolve local clock hour (0.0 .. 23.999)
if ($Hour -lt 0) {
  $now = Get-Date
  $Hour = $now.Hour + ($now.Minute / 60.0) + ($now.Second / 3600.0)
} else {
  $Hour = $Hour - [math]::Floor($Hour / 24.0) * 24.0
}

# ── Math & Color Utilities ───────────────────────────────────────────────────
function Clamp([double]$v, [double]$lo, [double]$hi) {
  if ($v -lt $lo) { return $lo }
  if ($v -gt $hi) { return $hi }
  return $v
}
function Lerp([double]$a, [double]$b, [double]$t) { return $a + ($b - $a) * $t }
function SmoothStep([double]$t) {
  $c = Clamp $t 0.0 1.0
  return $c * $c * (3.0 - 2.0 * $c)
}
function HexToRgb([string]$hex) {
  $h = $hex.TrimStart('#')
  return @(
    [Convert]::ToInt32($h.Substring(0, 2), 16),
    [Convert]::ToInt32($h.Substring(2, 2), 16),
    [Convert]::ToInt32($h.Substring(4, 2), 16)
  )
}
function RgbToHex([double]$r, [double]$g, [double]$b) {
  $ri = [int][math]::Round((Clamp $r 0 255))
  $gi = [int][math]::Round((Clamp $g 0 255))
  $bi = [int][math]::Round((Clamp $b 0 255))
  return ("#{0:x2}{1:x2}{2:x2}" -f $ri, $gi, $bi)
}
function LerpColor([string]$c1, [string]$c2, [double]$t) {
  $a = HexToRgb $c1
  $b = HexToRgb $c2
  return RgbToHex (Lerp $a[0] $b[0] $t) (Lerp $a[1] $b[1] $t) (Lerp $a[2] $b[2] $t)
}
function WithAlpha([string]$hex, [double]$alpha) {
  $h = $hex.TrimStart('#').Substring(0, 6)
  $ai = [int][math]::Round((Clamp $alpha 0.0 1.0) * 255.0)
  return ("#{0}{1:x2}" -f $h, $ai)
}

$script:Rng = [System.Random]::new(265443)
function Reset-Rng([int]$seed) { $script:Rng = [System.Random]::new($seed) }
function Next-Rand() { return $script:Rng.NextDouble() }
function Rand-Range([double]$lo, [double]$hi) { return $lo + $script:Rng.NextDouble() * ($hi - $lo) }

# ── 24-Hour Seasonal Keyframes (All-Day Dark Atmospheric UI + Stage Mapping) ─
$WinterUi = @{
  bg = "#0b101b"; sidebar = "#070b14"; card = "#121a2b"; cardStrong = "#182338"; sidebarStrong = "#0a0f1c"
  fg = "#e4edf8"; primary = "#7dd3fc"; primaryFg = "#051929"; codeFg = "#bae6fd"
  link = "#93c5fd"; success = "#6ee7b7"; warning = "#fcd34d"; error = "#fca5a5"
  glow = "#7dd3fc"; border = "#bae6fd"
  syn = @{
    comment = "#6f86a3"; punctuation = "#8ca2bd"; property = "#93c5fd"; deleted = "#fca5a5"
    inserted = "#6ee7b7"; tag = "#7dd3fc"; constant = "#c4b5fd"; number = "#fde68a"
    string = "#a5f3fc"; attrName = "#bae6fd"; builtin = "#818cf8"; operator = "#94b4d8"
    variable = "#e2ebf8"; attrValue = "#a5f3fc"; keyword = "#a5b4fc"; function = "#7dd3fc"
    className = "#e0f2fe"; regex = "#f9a8d4"
  }
}
$DawnUi = @{
  bg = "#0f141e"; sidebar = "#0a0e16"; card = "#161e2b"; cardStrong = "#1d2738"; sidebarStrong = "#0d121c"
  fg = "#e8eff5"; primary = "#86efac"; primaryFg = "#072112"; codeFg = "#a7f3d0"
  link = "#93c5fd"; success = "#6ee7b7"; warning = "#fde68a"; error = "#fca5a5"
  glow = "#a7f3d0"; border = "#cbd5e1"
  syn = @{
    comment = "#7b8a9c"; punctuation = "#98a6b8"; property = "#a7f3d0"; deleted = "#fca5a5"
    inserted = "#86efac"; tag = "#7dd3fc"; constant = "#d8b4fe"; number = "#fde68a"
    string = "#bbf7d0"; attrName = "#a7f3d0"; builtin = "#93c5fd"; operator = "#a6b5c7"
    variable = "#e8eff5"; attrValue = "#bbf7d0"; keyword = "#c4b5fd"; function = "#86efac"
    className = "#fde68a"; regex = "#f9a8d4"
  }
}
$MorningUi = @{
  bg = "#0c1511"; sidebar = "#080f0c"; card = "#121f1a"; cardStrong = "#182a22"; sidebarStrong = "#0b1410"
  fg = "#e5f0e9"; primary = "#4ade80"; primaryFg = "#052010"; codeFg = "#86efac"
  link = "#6ee7b7"; success = "#4ade80"; warning = "#fbbf24"; error = "#f87171"
  glow = "#4ade80"; border = "#86efac"
  syn = @{
    comment = "#6c8c79"; punctuation = "#8ca897"; property = "#86efac"; deleted = "#fca5a5"
    inserted = "#4ade80"; tag = "#5eead4"; constant = "#fde047"; number = "#fcd34d"
    string = "#bef264"; attrName = "#6ee7b7"; builtin = "#38bdf8"; operator = "#94b5a2"
    variable = "#e5f0e9"; attrValue = "#bef264"; keyword = "#7dd3fc"; function = "#4ade80"
    className = "#fde68a"; regex = "#fda4af"
  }
}
$AutumnUi = @{
  bg = "#16110e"; sidebar = "#100c09"; card = "#211914"; cardStrong = "#2b211a"; sidebarStrong = "#140f0c"
  fg = "#f3e8de"; primary = "#f59e0b"; primaryFg = "#1f1003"; codeFg = "#fdba74"
  link = "#fbbf24"; success = "#86efac"; warning = "#fcd34d"; error = "#fca5a5"
  glow = "#f59e0b"; border = "#fdba74"
  syn = @{
    comment = "#947a66"; punctuation = "#b09680"; property = "#fdba74"; deleted = "#fca5a5"
    inserted = "#86efac"; tag = "#fb923c"; constant = "#fde047"; number = "#fbbf24"
    string = "#fcd34d"; attrName = "#fdba74"; builtin = "#f59e0b"; operator = "#c4a78e"
    variable = "#f3e8de"; attrValue = "#fcd34d"; keyword = "#fb7185"; function = "#fbbf24"
    className = "#fed7aa"; regex = "#f9a8d4"
  }
}
$DuskUi = @{
  bg = "#151015"; sidebar = "#0f0b10"; card = "#201720"; cardStrong = "#2a1f2a"; sidebarStrong = "#130e14"
  fg = "#f2e8ed"; primary = "#fb923c"; primaryFg = "#210d04"; codeFg = "#fdba74"
  link = "#f59e0b"; success = "#86efac"; warning = "#fcd34d"; error = "#fca5a5"
  glow = "#fb923c"; border = "#fda4af"
  syn = @{
    comment = "#947888"; punctuation = "#b094a3"; property = "#fdba74"; deleted = "#fca5a5"
    inserted = "#86efac"; tag = "#fb923c"; constant = "#e9d5ff"; number = "#fbbf24"
    string = "#fed7aa"; attrName = "#fdba74"; builtin = "#c084fc"; operator = "#c2a1b2"
    variable = "#f2e8ed"; attrValue = "#fed7aa"; keyword = "#fda4af"; function = "#fb923c"
    className = "#fde68a"; regex = "#f9a8d4"
  }
}

$Keyframes = @(
  @{ h = 0.0;  stage = "winter";  phase = "Winter Night";       fallRate = 0.00; snowRate = 0.95; starOp = 0.85; pollenOp = 0.00; leafColors = @("#6b7f96","#8ea6bf","#b8cfe6"); ui = $WinterUi },
  @{ h = 4.5;  stage = "winter";  phase = "Winter Night";       fallRate = 0.00; snowRate = 0.85; starOp = 0.78; pollenOp = 0.00; leafColors = @("#6b7f96","#8ea6bf","#b8cfe6"); ui = $WinterUi },
  @{ h = 6.2;  stage = "dawn";    phase = "Spring Dawn";        fallRate = 0.00; snowRate = 0.08; starOp = 0.12; pollenOp = 0.35; leafColors = @("#4e8a59","#7ab872","#a8db8c"); ui = $DawnUi },
  @{ h = 8.0;  stage = "morning"; phase = "Full Green Morning"; fallRate = 0.12; snowRate = 0.00; starOp = 0.00; pollenOp = 0.85; leafColors = @("#2f8a48","#57b863","#96de78"); ui = $MorningUi },
  @{ h = 10.5; stage = "morning"; phase = "Full Green Morning"; fallRate = 0.18; snowRate = 0.00; starOp = 0.00; pollenOp = 0.75; leafColors = @("#449449","#74ba57","#b8d65e"); ui = $MorningUi },
  @{ h = 12.5; stage = "autumn";  phase = "Autumn Midday";      fallRate = 1.00; snowRate = 0.00; starOp = 0.00; pollenOp = 0.18; leafColors = @("#b8431d","#e07c24","#f2b838"); ui = $AutumnUi },
  @{ h = 14.5; stage = "autumn";  phase = "Autumn Midday";      fallRate = 1.00; snowRate = 0.00; starOp = 0.00; pollenOp = 0.10; leafColors = @("#a8351c","#d96622","#f0a430"); ui = $AutumnUi },
  @{ h = 16.8; stage = "dusk";    phase = "Late Autumn Dusk";   fallRate = 0.62; snowRate = 0.05; starOp = 0.25; pollenOp = 0.00; leafColors = @("#872d1e","#b84e26","#d9843b"); ui = $DuskUi },
  @{ h = 19.2; stage = "winter";  phase = "Winter Night";       fallRate = 0.00; snowRate = 0.90; starOp = 0.82; pollenOp = 0.00; leafColors = @("#6b7f96","#8ea6bf","#b8cfe6"); ui = $WinterUi },
  @{ h = 24.0; stage = "winter";  phase = "Winter Night";       fallRate = 0.00; snowRate = 0.95; starOp = 0.85; pollenOp = 0.00; leafColors = @("#6b7f96","#8ea6bf","#b8cfe6"); ui = $WinterUi }
)

function Sample-State([double]$h) {
  $a = $Keyframes[0]
  $b = $Keyframes[$Keyframes.Count - 1]
  for ($i = 0; $i -lt $Keyframes.Count - 1; $i++) {
    if ($h -ge $Keyframes[$i].h -and $h -le $Keyframes[$i + 1].h) {
      $a = $Keyframes[$i]
      $b = $Keyframes[$i + 1]
      break
    }
  }
  $rawT = if ($b.h -eq $a.h) { 0.0 } else { ($h - $a.h) / ($b.h - $a.h) }
  $t = SmoothStep $rawT

  $syn = @{}
  foreach ($k in $a.ui.syn.Keys) {
    $syn[$k] = LerpColor $a.ui.syn[$k] $b.ui.syn[$k] $t
  }

  return @{
    hour       = $h
    phase      = if ($rawT -lt 0.5) { $a.phase } else { $b.phase }
    stageA     = $a.stage
    stageB     = $b.stage
    blendT     = $t
    fallRate   = Lerp $a.fallRate $b.fallRate $t
    snowRate   = Lerp $a.snowRate $b.snowRate $t
    starOp     = Lerp $a.starOp $b.starOp $t
    pollenOp   = Lerp $a.pollenOp $b.pollenOp $t
    leafColors = @(0..2 | ForEach-Object { LerpColor $a.leafColors[$_] $b.leafColors[$_] $t })
    ui = @{
      bg            = LerpColor $a.ui.bg $b.ui.bg $t
      sidebar       = LerpColor $a.ui.sidebar $b.ui.sidebar $t
      card          = LerpColor $a.ui.card $b.ui.card $t
      cardStrong    = LerpColor $a.ui.cardStrong $b.ui.cardStrong $t
      sidebarStrong = LerpColor $a.ui.sidebarStrong $b.ui.sidebarStrong $t
      fg            = LerpColor $a.ui.fg $b.ui.fg $t
      primary       = LerpColor $a.ui.primary $b.ui.primary $t
      primaryFg     = LerpColor $a.ui.primaryFg $b.ui.primaryFg $t
      codeFg        = LerpColor $a.ui.codeFg $b.ui.codeFg $t
      link          = LerpColor $a.ui.link $b.ui.link $t
      success       = LerpColor $a.ui.success $b.ui.success $t
      warning       = LerpColor $a.ui.warning $b.ui.warning $t
      error         = LerpColor $a.ui.error $b.ui.error $t
      glow          = LerpColor $a.ui.glow $b.ui.glow $t
      border        = LerpColor $a.ui.border $b.ui.border $t
      syn           = $syn
    }
  }
}

# ── Pixel-Aligned Photorealistic Stage Blender (System.Drawing) ──────────────
function Get-BlendedJpegBase64([string]$stageA, [string]$stageB, [double]$t, [long]$quality = 78) {
  $pathA = Join-Path $StagesDir "$stageA.jpg"
  $pathB = Join-Path $StagesDir "$stageB.jpg"

  $bmpA = $null; $bmpB = $null; $outBmp = $null; $g = $null; $ia = $null; $ms = $null
  try {
    $bmpA = [System.Drawing.Bitmap]::new($pathA)
    $w = $bmpA.Width
    $h = $bmpA.Height
    $outBmp = [System.Drawing.Bitmap]::new($w, $h, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $g = [System.Drawing.Graphics]::FromImage($outBmp)
    $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
    $g.InterpolationMode  = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode      = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality

    $rect = [System.Drawing.Rectangle]::new(0, 0, $w, $h)
    $g.DrawImage($bmpA, $rect)

    if ($stageA -ne $stageB -and $t -gt 0.01) {
      $bmpB = [System.Drawing.Bitmap]::new($pathB)
      $cm = New-Object System.Drawing.Imaging.ColorMatrix
      $cm.Matrix00 = 1.0; $cm.Matrix11 = 1.0; $cm.Matrix22 = 1.0
      $cm.Matrix33 = [float](Clamp $t 0.0 1.0)
      $cm.Matrix44 = 1.0
      $ia = New-Object System.Drawing.Imaging.ImageAttributes
      $ia.SetColorMatrix($cm, [System.Drawing.Imaging.ColorMatrixFlag]::Default, [System.Drawing.Imaging.ColorAdjustType]::Bitmap)
      $g.DrawImage($bmpB, $rect, 0, 0, $bmpB.Width, $bmpB.Height, [System.Drawing.GraphicsUnit]::Pixel, $ia)
    }

    $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() |
      Where-Object { $_.MimeType -eq 'image/jpeg' } | Select-Object -First 1
    $ep = New-Object System.Drawing.Imaging.EncoderParameters(1)
    $ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, $quality)

    $ms = New-Object System.IO.MemoryStream
    $outBmp.Save($ms, $codec, $ep)
    return [Convert]::ToBase64String($ms.ToArray())
  } finally {
    if ($ms)     { $ms.Dispose() }
    if ($ia)     { $ia.Dispose() }
    if ($g)      { $g.Dispose() }
    if ($outBmp) { $outBmp.Dispose() }
    if ($bmpB)   { $bmpB.Dispose() }
    if ($bmpA)   { $bmpA.Dispose() }
  }
}

# ── Live Animated SVG Compositor (Photorealistic Base + CSS Motion Overlays) ─
function Build-AnimatedPhotoSvg($state, [string]$photoB64, [string]$variant) {
  $isChat = ($variant -eq "chat")
  $sb = New-Object System.Text.StringBuilder (300 * 1024)

  [void]$sb.AppendLine('<?xml version="1.0" encoding="UTF-8"?>')
  [void]$sb.AppendLine('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1344 756" preserveAspectRatio="xMidYMid slice">')
  [void]$sb.AppendLine('<style>')
  [void]$sb.AppendLine(@'
  @keyframes leafFallA {
    0%   { transform: translate(0px, 0px) rotate(0deg) scaleX(1); opacity: 0; }
    10%  { opacity: 0.92; }
    34%  { transform: translate(-52px, 118px) rotate(-82deg) scaleX(0.38); opacity: 0.95; }
    66%  { transform: translate(34px, 248px) rotate(-205deg) scaleX(0.92); opacity: 0.85; }
    88%  { opacity: 0.50; }
    100% { transform: translate(-38px, 375px) rotate(-320deg) scaleX(0.45); opacity: 0; }
  }
  @keyframes leafFallB {
    0%   { transform: translate(0px, 0px) rotate(15deg) scaleX(0.85); opacity: 0; }
    12%  { opacity: 0.88; }
    40%  { transform: translate(48px, 140px) rotate(98deg) scaleX(0.35); opacity: 0.92; }
    72%  { transform: translate(-26px, 275px) rotate(220deg) scaleX(0.88); opacity: 0.78; }
    100% { transform: translate(28px, 400px) rotate(335deg) scaleX(0.42); opacity: 0; }
  }
  @keyframes snowFall {
    0%   { transform: translate(0px, -20px); opacity: 0; }
    12%  { opacity: 0.82; }
    50%  { transform: translate(-28px, 340px); opacity: 0.72; }
    88%  { opacity: 0.55; }
    100% { transform: translate(18px, 720px); opacity: 0; }
  }
  @keyframes starGlow {
    0%, 100% { opacity: 0.12; transform: scale(0.85); }
    50%      { opacity: 0.92; transform: scale(1.18); }
  }
  @keyframes moteDrift {
    0%, 100% { transform: translate(0px, 0px); opacity: 0.12; }
    45%      { transform: translate(24px, -22px); opacity: 0.68; }
    78%      { transform: translate(-10px, -38px); opacity: 0.36; }
  }
  .leafA { animation: leafFallA var(--d, 9s) ease-in-out var(--s, 0s) infinite; }
  .leafB { animation: leafFallB var(--d, 10.5s) ease-in-out var(--s, 0s) infinite; }
  .snow  { animation: snowFall var(--d, 12s) linear var(--s, 0s) infinite; }
  .star  { animation: starGlow var(--d, 4.2s) ease-in-out var(--s, 0s) infinite; transform-box: fill-box; transform-origin: center; }
  .mote  { animation: moteDrift var(--d, 8.5s) ease-in-out var(--s, 0s) infinite; }
  @media (prefers-reduced-motion: reduce) {
    .leafA, .leafB, .snow, .star, .mote { animation: none; }
  }
'@)
  [void]$sb.AppendLine('</style>')

  [void]$sb.AppendLine('<defs>')
  [void]$sb.AppendLine(@"
  <linearGradient id="bottomFade" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0%"   stop-color="$($state.ui.bg)" stop-opacity="0"/>
    <stop offset="72%"  stop-color="$($state.ui.bg)" stop-opacity="0"/>
    <stop offset="92%"  stop-color="$($state.ui.bg)" stop-opacity="0.65"/>
    <stop offset="100%" stop-color="$($state.ui.bg)" stop-opacity="0.96"/>
  </linearGradient>
  <radialGradient id="chatVeil" cx="48%" cy="54%" r="68%">
    <stop offset="0%"   stop-color="$($state.ui.bg)" stop-opacity="0.72"/>
    <stop offset="68%"  stop-color="$($state.ui.bg)" stop-opacity="0.54"/>
    <stop offset="100%" stop-color="$($state.ui.bg)" stop-opacity="0.34"/>
  </radialGradient>
  <!-- Realistic oak & maple leaf silhouettes for live falling leaves -->
  <path id="oakLeaf" d="M0 7 L0.5 2 C-3 2 -4.5 0 -3.2 -2 C-5 -3 -5 -5.5 -2.5 -6 C-3.2 -8.5 -1.5 -10.5 0 -11.5 C1.5 -10.5 3.2 -8.5 2.5 -6 C5 -5.5 5 -3 3.2 -2 C4.5 0 3 2 -0.5 2 Z"/>
  <path id="mapleLeaf" d="M0 7 L0.4 1.5 C-3.5 3 -7 2 -9 -0.5 C-5.5 -1.2 -4 -2.8 -7 -6.2 C-3.5 -5.5 -2 -5.5 0 -10.5 C2 -5.5 3.5 -5.5 7 -6.2 C4 -2.8 5.5 -1.2 9 -0.5 C7 2 3.5 3 -0.4 1.5 Z"/>
"@)
  [void]$sb.AppendLine('</defs>')

  # 1. Pixel-aligned photorealistic tree backdrop
  [void]$sb.AppendLine("<image href=`"data:image/jpeg;base64,$photoB64`" width=`"1344`" height=`"756`" preserveAspectRatio=`"xMidYMid slice`"/>")

  # 2. Subtle seamless dark-ground transition at bottom edge into UI background
  [void]$sb.AppendLine('<rect width="1344" height="756" fill="url(#bottomFade)"/>')

  # 3. Twinkling subtle night stars (Winter Night / Dusk)
  if ($state.starOp -gt 0.04) {
    Reset-Rng 551923
    [void]$sb.AppendLine("<g opacity=`"$(Fmt $state.starOp 2)`">")
    for ($i = 0; $i -lt 48; $i++) {
      $sx = Rand-Range 24.0 1320.0
      $sy = Rand-Range 14.0 295.0
      # Keep clear of dense tree crown core slightly
      if ($sx -gt 540 -and $sx -lt 1120 -and $sy -gt 125) { continue }
      $sr = Rand-Range 0.8 1.85
      $sc = if ($i % 5 -eq 0) { "#bae6fd" } elseif ($i % 9 -eq 0) { "#fef3c7" } else { "#ffffff" }
      $dur = Fmt (Rand-Range 2.8 6.0) 1
      $del = Fmt (Rand-Range -6.0 0.0) 1
      [void]$sb.AppendLine("  <circle cx=`"$(Fmt $sx)`" cy=`"$(Fmt $sy)`" r=`"$(Fmt $sr 2)`" fill=`"$sc`" class=`"star`" style=`"--d:${dur}s;--s:${del}s`"/>")
    }
    [void]$sb.AppendLine('</g>')
  }

  # 4. Animated Falling Leaves detaching from the real oak canopy (x=450..1210, y=130..420)
  if ($state.fallRate -gt 0.05) {
    Reset-Rng 8821931
    $count = [int][math]::Round(5 + $state.fallRate * 26)
    [void]$sb.AppendLine("<g opacity=`"$(Fmt (Clamp ($state.fallRate * 0.95) 0.25 0.92) 2)`">")
    for ($i = 0; $i -lt $count; $i++) {
      $fx = Rand-Range 455.0 1190.0
      $fy = Rand-Range 130.0 415.0
      $fsc = Rand-Range 0.62 1.18
      $dur = Fmt (Rand-Range 7.5 14.5) 1
      $del = Fmt (Rand-Range -14.0 0.0) 1
      $cls = if ($i % 2 -eq 0) { "leafA" } else { "leafB" }
      $pick = Next-Rand
      $col = if ($pick -lt 0.32) { $state.leafColors[0] } elseif ($pick -lt 0.72) { $state.leafColors[1] } else { $state.leafColors[2] }
      $sym = if ($i % 2 -eq 0) { "#oakLeaf" } else { "#mapleLeaf" }
      [void]$sb.AppendLine("  <g transform=`"translate($(Fmt $fx) $(Fmt $fy))`"><use href=`"$sym`" fill=`"$col`" class=`"$cls`" style=`"--d:${dur}s;--s:${del}s`" transform=`"scale($(Fmt $fsc 2))`"/></g>")
    }
    [void]$sb.AppendLine('</g>')
  }

  # 5. Gentle sunlit floating pollen/light motes (Morning / Dawn)
  if ($state.pollenOp -gt 0.05) {
    Reset-Rng 441299
    [void]$sb.AppendLine("<g opacity=`"$(Fmt ($state.pollenOp * 0.58) 2)`">")
    for ($i = 0; $i -lt 22; $i++) {
      $mx = Rand-Range 180.0 1180.0
      $my = Rand-Range 120.0 540.0
      $mr = Rand-Range 1.1 2.6
      $dur = Fmt (Rand-Range 7.0 13.0) 1
      $del = Fmt (Rand-Range -12.0 0.0) 1
      [void]$sb.AppendLine("  <circle cx=`"$(Fmt $mx)`" cy=`"$(Fmt $my)`" r=`"$(Fmt $mr 1)`" fill=`"#fef3c7`" class=`"mote`" style=`"--d:${dur}s;--s:${del}s`"/>")
    }
    [void]$sb.AppendLine('</g>')
  }

  # 6. Layered Winter Night Snowfall
  if ($state.snowRate -gt 0.05) {
    Reset-Rng 619044
    $snowCount = [int][math]::Round(12 + $state.snowRate * 42)
    [void]$sb.AppendLine("<g opacity=`"$(Fmt ($state.snowRate * 0.84) 2)`">")
    for ($i = 0; $i -lt $snowCount; $i++) {
      $sx = Rand-Range 20.0 1324.0
      $sy = Rand-Range -20.0 140.0
      $sr = Rand-Range 1.0 2.5
      $dur = Fmt (Rand-Range 10.0 19.0) 1
      $del = Fmt (Rand-Range -18.0 0.0) 1
      $op = Fmt (Rand-Range 0.30 0.85) 2
      [void]$sb.AppendLine("  <circle cx=`"$(Fmt $sx)`" cy=`"$(Fmt $sy)`" r=`"$(Fmt $sr 1)`" fill=`"#eef6ff`" opacity=`"$op`" class=`"snow`" style=`"--d:${dur}s;--s:${del}s`"/>")
    }
    [void]$sb.AppendLine('</g>')
  }

  # 7. Chat readability veil (keeps conversation text effortless to read)
  if ($isChat) {
    [void]$sb.AppendLine('<rect width="1344" height="756" fill="url(#chatVeil)"/>')
  }

  [void]$sb.AppendLine('</svg>')
  return $sb.ToString()
}

# ── Atomic File Writer ───────────────────────────────────────────────────────
function Write-AtomicUtf8([string]$path, [string]$content) {
  $tmp = "$path.tmp.$PID"
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($tmp, $content, $utf8NoBom)
  Move-Item -LiteralPath $tmp -Destination $path -Force
}

# ── Generate Assets First, Then Theme JSON Atomically ────────────────────────
$state = Sample-State $Hour

# Encode photorealistic blended frame, auto-stepping JPEG quality down if ever near 512 KiB SVG cap
$quality = 78
$photoB64 = Get-BlendedJpegBase64 $state.stageA $state.stageB $state.blendT $quality
$homeSvg = Build-AnimatedPhotoSvg $state $photoB64 "home"
$chatSvg = Build-AnimatedPhotoSvg $state $photoB64 "chat"

if ([System.Text.Encoding]::UTF8.GetByteCount($homeSvg) -gt 485000 -or
    [System.Text.Encoding]::UTF8.GetByteCount($chatSvg) -gt 485000) {
  $quality = 68
  $photoB64 = Get-BlendedJpegBase64 $state.stageA $state.stageB $state.blendT $quality
  $homeSvg = Build-AnimatedPhotoSvg $state $photoB64 "home"
  $chatSvg = Build-AnimatedPhotoSvg $state $photoB64 "chat"
}

$homeRel = "assets/${AssetPrefix}-home.svg"
$chatRel = "assets/${AssetPrefix}-chat.svg"
$homeAbs = Join-Path $PluginRoot $homeRel
$chatAbs = Join-Path $PluginRoot $chatRel

Write-AtomicUtf8 $homeAbs $homeSvg
Write-AtomicUtf8 $chatAbs $chatSvg

$themeObj = [ordered]@{
  id    = $ThemeId
  label = $ThemeLabel
  mode  = "dark"
  seeds = [ordered]@{
    background        = $state.ui.bg
    foreground        = $state.ui.fg
    primary           = $state.ui.primary
    primaryForeground = $state.ui.primaryFg
    codeForeground    = $state.ui.codeFg
    sidebar           = $state.ui.sidebar
    card              = $state.ui.card
    homeGlow          = (WithAlpha $state.ui.glow 0.20)
    border            = (WithAlpha $state.ui.border 0.14)
    cardBorder        = (WithAlpha $state.ui.border 0.18)
    link              = $state.ui.link
    success           = $state.ui.success
    warning           = $state.ui.warning
    error             = $state.ui.error
    sidebarStrong     = $state.ui.sidebarStrong
    cardStrong        = $state.ui.cardStrong
    borderStrong      = (WithAlpha $state.ui.border 0.28)
    cardBorderStrong  = (WithAlpha $state.ui.border 0.34)
  }
  syntax = [ordered]@{
    comment     = $state.ui.syn.comment
    punctuation = $state.ui.syn.punctuation
    property    = $state.ui.syn.property
    deleted     = $state.ui.syn.deleted
    inserted    = $state.ui.syn.inserted
    tag         = $state.ui.syn.tag
    constant    = $state.ui.syn.constant
    number      = $state.ui.syn.number
    string      = $state.ui.syn.string
    attrName    = $state.ui.syn.attrName
    builtin     = $state.ui.syn.builtin
    operator    = $state.ui.syn.operator
    variable    = $state.ui.syn.variable
    attrValue   = $state.ui.syn.attrValue
    keyword     = $state.ui.syn.keyword
    function    = $state.ui.syn.function
    className   = $state.ui.syn.className
    regex       = $state.ui.syn.regex
  }
  wallpapers = [ordered]@{
    home = [ordered]@{
      src       = $homeRel
      rendering = "auto"
      opacity   = 1
    }
    chat = [ordered]@{
      src       = $chatRel
      rendering = "auto"
      opacity   = 0.42
    }
  }
}

$themeJson = $themeObj | ConvertTo-Json -Depth 6
$themeAbs  = Join-Path $ThemesDir "$ThemeId.json"
Write-AtomicUtf8 $themeAbs $themeJson

$hh = [int][math]::Floor($Hour)
$mm = [int][math]::Floor(($Hour - $hh) * 60)
$homeKB = [math]::Round([System.Text.Encoding]::UTF8.GetByteCount($homeSvg) / 1024.0, 1)
$chatKB = [math]::Round([System.Text.Encoding]::UTF8.GetByteCount($chatSvg) / 1024.0, 1)
Write-Output ("Synced {0} ({1:00}:{2:00} - {3}) | blend={4}->{5} ({6:P0}) | home={7}KB | chat={8}KB" -f `
  $ThemeId, $hh, $mm, $state.phase, $state.stageA, $state.stageB, $state.blendT, $homeKB, $chatKB)
