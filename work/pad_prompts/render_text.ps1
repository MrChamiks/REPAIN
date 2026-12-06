# Renders text masks: each line of the jobs file is  out.raw|text|W|H|stretch(0/1)
param([string]$Jobs)
Add-Type -AssemblyName System.Drawing
foreach ($ln in Get-Content $Jobs) {
  $f = $ln.Split('|'); $out = $f[0]; $txt = $f[1]; $W = [int]$f[2]; $H = [int]$f[3]; $st = $f[4] -eq '1'; $fn = if ($f.Count -gt 5 -and $f[5]) { $f[5] } else { 'Segoe UI' }
  $S = 4; $bw = $W * $S; $bh = $H * $S
  $bmp = New-Object System.Drawing.Bitmap $bw, $bh
  $g = [System.Drawing.Graphics]::FromImage($bmp); $g.SmoothingMode = 'AntiAlias'; $g.Clear([System.Drawing.Color]::Black)
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $ff = New-Object System.Drawing.FontFamily $fn
  $path.AddString($txt, $ff, $(if ($fn -eq 'Impact') { 0 } else { [int][System.Drawing.FontStyle]::Bold }), 100, (New-Object System.Drawing.PointF 0, 0), [System.Drawing.StringFormat]::GenericTypographic)
  $b = $path.GetBounds()
  $sx = $bw / $b.Width; $sy = $bh / $b.Height
  if (-not $st) { $mn = [Math]::Min($sx, $sy); $sx = $mn; $sy = $mn }
  $m = New-Object System.Drawing.Drawing2D.Matrix
  $m.Translate(($bw - $b.Width * $sx) / 2, ($bh - $b.Height * $sy) / 2)
  $m.Scale($sx, $sy); $m.Translate(-$b.X, -$b.Y)
  $path.Transform($m); $g.FillPath([System.Drawing.Brushes]::White, $path); $g.Dispose()
  $r = New-Object System.Drawing.Rectangle 0, 0, $bw, $bh
  $d = $bmp.LockBits($r, 'ReadOnly', [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $bytes = New-Object byte[] ($d.Stride * $bh); [System.Runtime.InteropServices.Marshal]::Copy($d.Scan0, $bytes, 0, $bytes.Length); $bmp.UnlockBits($d)
  [IO.File]::WriteAllBytes($out, $bytes); $bmp.Dispose()
}
