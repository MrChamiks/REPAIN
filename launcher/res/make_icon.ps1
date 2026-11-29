# make_icon.ps1 -- builds launcher\res\repain.ico from the REPAIN logo (work\mods\repain_logo.png): the bandage "A"
# with its bomb, cropped square, on a rounded dark tile. Windows PowerShell 5.1 + System.Drawing, no other tool.
# The .ico holds PNG-compressed images (256/64/48/32/24/16), valid on Windows Vista and later.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$logo = [System.Drawing.Image]::FromFile((Join-Path $here '..\..\work\mods\repain_logo.png'))
$src = New-Object System.Drawing.Rectangle 790, 20, 610, 610        # the "A" + bomb, in logo pixels
$sizes = 256, 64, 48, 32, 24, 16
$pngs = @()
foreach ($s in $sizes) {
    $bmp = New-Object System.Drawing.Bitmap $s, $s, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
    # rounded tile, clipped: the crop's blue splash fills it
    $r = [Math]::Max(2, [int]($s * 0.18)); $d = 2 * $r
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddArc(0, 0, $d, $d, 180, 90); $path.AddArc($s - $d - 1, 0, $d, $d, 270, 90)
    $path.AddArc($s - $d - 1, $s - $d - 1, $d, $d, 0, 90); $path.AddArc(0, $s - $d - 1, $d, $d, 90, 90); $path.CloseFigure()
    $g.SetClip($path)
    $g.Clear([System.Drawing.Color]::FromArgb(255, 32, 120, 200))
    $g.DrawImage($logo, (New-Object System.Drawing.Rectangle 0, 0, $s, $s), $src, [System.Drawing.GraphicsUnit]::Pixel)
    $g.Dispose()
    $ms = New-Object System.IO.MemoryStream
    $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
    $pngs += ,($ms.ToArray())
}
$logo.Dispose()
# ICONDIR + ICONDIRENTRY[] + PNG blobs
$out = New-Object System.IO.MemoryStream
$w = New-Object System.IO.BinaryWriter $out
$w.Write([UInt16]0); $w.Write([UInt16]1); $w.Write([UInt16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $s = $sizes[$i]; $b = if ($s -ge 256) { 0 } else { $s }
    $w.Write([byte]$b); $w.Write([byte]$b); $w.Write([byte]0); $w.Write([byte]0)
    $w.Write([UInt16]1); $w.Write([UInt16]32); $w.Write([UInt32]$pngs[$i].Length); $w.Write([UInt32]$offset)
    $offset += $pngs[$i].Length
}
foreach ($p in $pngs) { $w.Write($p) }
$w.Flush()
[System.IO.File]::WriteAllBytes((Join-Path $here 'repain.ico'), $out.ToArray())
# a preview of the largest image, to check the crop
[System.IO.File]::WriteAllBytes((Join-Path $here 'icon_preview.png'), $pngs[0])
'repain.ico written'
