# xh_scan.ps1 <dir> -- for each m*.png grab (half size, 640x360): is it the aiming view (the slingshot's red seat
# bottom centre) and is the reticle there (its yellow-green ring in the upper middle)? Pixel counts per grab.
param([string]$Dir)
Add-Type -AssemblyName System.Drawing
Get-ChildItem "$Dir\m*.png" | Sort-Object Name | ForEach-Object {
    $b = [System.Drawing.Bitmap]::FromFile($_.FullName)
    $seat = 0; $ring = 0
    for ($y = 300; $y -lt 356; $y += 2) { for ($x = 290; $x -lt 350; $x += 2) {
        $c = $b.GetPixel($x, $y); if ($c.R -gt 150 -and $c.G -lt 90 -and $c.B -lt 90) { $seat++ } } }
    for ($y = 40; $y -lt 260; $y += 2) { for ($x = 140; $x -lt 500; $x += 2) {
        $c = $b.GetPixel($x, $y); if ($c.G -gt 170 -and $c.R -gt 120 -and $c.R -lt 235 -and $c.B -lt 90 -and $c.G -gt $c.R) { $ring++ } } }
    $b.Dispose()
    '{0}  seat={1,4}  ring={2,4}  {3}' -f $_.Name, $seat, $ring, $(if ($seat -gt 40) { if ($ring -gt 15) { 'AIM + reticle' } else { 'AIM, NO reticle' } } else { '' })
}
