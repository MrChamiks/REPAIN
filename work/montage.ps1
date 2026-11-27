# montage.ps1 <dir> <out.png> [-Pattern *.png] [-Cols 4] [-W 480] [-Crop x,y,w,h] -- contact sheet of the images in <dir> (name on each)
param([string]$Dir, [string]$Out, [string]$Pattern = '*.png', [int]$Cols = 4, [int]$W = 480, [int[]]$Crop = @())
Add-Type -AssemblyName System.Drawing
$files = @(Get-ChildItem (Join-Path $Dir $Pattern) | Sort-Object Name)
if (-not $files.Count) { "no images"; return }
$first = [System.Drawing.Image]::FromFile($files[0].FullName)
$src = if ($Crop.Count -eq 4) { New-Object System.Drawing.Rectangle $Crop[0], $Crop[1], $Crop[2], $Crop[3] } else { New-Object System.Drawing.Rectangle 0, 0, $first.Width, $first.Height }
$H = [int]($W * $src.Height / $src.Width); $first.Dispose()
$rows = [Math]::Ceiling($files.Count / $Cols)
$sheet = New-Object System.Drawing.Bitmap ($Cols * $W), ($rows * $H)
$g = [System.Drawing.Graphics]::FromImage($sheet); $g.InterpolationMode = 'HighQualityBicubic'
$font = New-Object System.Drawing.Font 'Segoe UI', 11, ([System.Drawing.FontStyle]::Bold)
for ($i = 0; $i -lt $files.Count; $i++) {
    $im = [System.Drawing.Image]::FromFile($files[$i].FullName)
    $x = ($i % $Cols) * $W; $y = [Math]::Floor($i / $Cols) * $H
    $g.DrawImage($im, (New-Object System.Drawing.Rectangle $x, $y, $W, $H), $src, [System.Drawing.GraphicsUnit]::Pixel); $im.Dispose()
    $g.FillRectangle([System.Drawing.Brushes]::Black, $x, $y, 120, 20)
    $g.DrawString($files[$i].BaseName, $font, [System.Drawing.Brushes]::Yellow, $x + 2, $y)
}
$sheet.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $sheet.Dispose()
"$($files.Count) images -> $Out"
