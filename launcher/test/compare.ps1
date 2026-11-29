# compare.ps1 -Shot <png> -Out <png> -- stacks launcher\mockup.png (client area, scaled to the shot's width) above a
# launcher screenshot, to check the window against the mockup.
param([string]$Shot, [string]$Out)
Add-Type -AssemblyName System.Drawing
$m = [System.Drawing.Image]::FromFile('E:\GAMES\PainRecomp\launcher\mockup.png')
$s = [System.Drawing.Image]::FromFile($Shot)
$titleBar = 33   # the mockup includes the window's title bar
$mh = [int](($m.Height - $titleBar) * $s.Width / $m.Width)
$bmp = New-Object System.Drawing.Bitmap $s.Width, ($mh + 8 + $s.Height)
$g = [System.Drawing.Graphics]::FromImage($bmp); $g.Clear([System.Drawing.Color]::Black)
$g.InterpolationMode = 'HighQualityBicubic'
$g.DrawImage($m, (New-Object System.Drawing.Rectangle 0, 0, $s.Width, $mh),
             (New-Object System.Drawing.Rectangle 0, $titleBar, $m.Width, ($m.Height - $titleBar)), 'Pixel')
$g.DrawImage($s, 0, ($mh + 8), $s.Width, $s.Height)
$g.Dispose(); $bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); $m.Dispose(); $s.Dispose()
$Out
