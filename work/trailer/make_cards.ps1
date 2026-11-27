# make_cards.ps1 -- the trailer's title cards (1280x720 PNG) in work\trailer\cards\: dark background with a warm
# vignette, big condensed type (Impact), the REPAIN logo on the first and last cards.
Add-Type -AssemblyName System.Drawing
$dir = 'E:\GAMES\PainRecomp\work\trailer\cards'; New-Item -ItemType Directory -Force $dir | Out-Null
$d = [char]0x00B7; $a = [char]0x2192
$logoImg = [System.Drawing.Image]::FromFile('E:\GAMES\PainRecomp\work\mods\repain_logo.png')
function New-Card([string]$name, [string]$big, [string]$small, [switch]$Logo, [string]$accent = '#FFC21A') {
    $W = 1280; $H = 720
    $bmp = New-Object System.Drawing.Bitmap $W, $H
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'; $g.InterpolationMode = 'HighQualityBicubic'
    $g.Clear([System.Drawing.Color]::FromArgb(255, 14, 10, 8))
    # warm radial glow behind the text
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddEllipse(-200, -160, $W + 400, $H + 320)
    $pg = New-Object System.Drawing.Drawing2D.PathGradientBrush $path
    $pg.CenterColor = [System.Drawing.Color]::FromArgb(255, 70, 30, 14)
    $pg.SurroundColors = @([System.Drawing.Color]::FromArgb(255, 10, 7, 6))
    $g.FillRectangle($pg, 0, 0, $W, $H)
    $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
    $y = $H / 2
    if ($Logo) {
        $lw = 760; $lh = [int]($logoImg.Height * $lw / $logoImg.Width)
        $ly = if ($big -or $small) { 90 } else { [int](($H - $lh) / 2) }
        $g.DrawImage($logoImg, [int](($W - $lw) / 2), $ly, $lw, $lh)
        $y = $ly + $lh + 70
    }
    if ($big) {
        $f = New-Object System.Drawing.Font('Impact', $(if ($Logo) { 44 } else { 96 }), [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
        $gp = New-Object System.Drawing.Drawing2D.GraphicsPath
        $gp.AddString($big, $f.FontFamily, 0, $f.Size, (New-Object System.Drawing.RectangleF 0, ($y - 80), $W, 160), $sf)
        $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 0, 0, 0)), 10; $pen.LineJoin = 'Round'
        $g.DrawPath($pen, $gp)
        $g.FillPath((New-Object System.Drawing.SolidBrush ([System.Drawing.ColorTranslator]::FromHtml($accent))), $gp)
        $y += $(if ($Logo) { 60 } else { 95 })
    }
    if ($small) {
        $f2 = New-Object System.Drawing.Font('Segoe UI Semibold', 30, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
        $g.DrawString($small, $f2, (New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(235, 245, 235, 220))),
                      (New-Object System.Drawing.RectangleF 0, ($y - 30), $W, 60), $sf)
    }
    $bmp.Save("$dir\$name.png", [System.Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()
    "$dir\$name.png"
}
New-Card 'c01_intro' "PAIN  $d  PS3  $a  PC" 'Statically recompiled to native Windows x64' -Logo
New-Card 'c02_dx12' "NATIVE x64 $d DIRECTX 12" 'No emulator: the game itself, recompiled'
New-Card 'c03_60fps' '60 FPS' 'Frame interpolation with per-object motion vectors'
New-Card 'c04_res' 'UP TO 4x RESOLUTION' 'Sharp at 1440p and beyond'
New-Card 'c05_content' 'EVERY THEME' "Title update 07.60 $d DLC characters and themes included"
New-Card 'c06_extras' "TROPHIES $d LOCAL MULTIPLAYER" 'PS3-style trophy list, 2 to 4 players'
New-Card 'c07_end' 'RECOMPILED. RELOADED. PAINFUL.' '' -Logo
$logoImg.Dispose()
