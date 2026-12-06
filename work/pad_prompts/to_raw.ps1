# Decodes images (JPEG, PNG, ...) to raw 8-bit RGBA for pad_photos.py: each line of the jobs file is  in|out.raw
# out.raw = u32 width, u32 height (little-endian), then width*height*4 bytes R G B A.
param([string]$Jobs)
Add-Type -AssemblyName System.Drawing
foreach ($ln in Get-Content $Jobs) {
  $f = $ln.Split('|'); $src = New-Object System.Drawing.Bitmap $f[0]
  $bmp = New-Object System.Drawing.Bitmap $src.Width, $src.Height, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp); $g.DrawImage($src, 0, 0, $src.Width, $src.Height); $g.Dispose(); $src.Dispose()
  $r = New-Object System.Drawing.Rectangle 0, 0, $bmp.Width, $bmp.Height
  $d = $bmp.LockBits($r, 'ReadOnly', [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $n = $bmp.Width * 4; $px = New-Object byte[] ($n * $bmp.Height)
  for ($y = 0; $y -lt $bmp.Height; $y++) { [System.Runtime.InteropServices.Marshal]::Copy([IntPtr]($d.Scan0.ToInt64() + $y * $d.Stride), $px, $y * $n, $n) }
  $bmp.UnlockBits($d)
  for ($i = 0; $i -lt $px.Length; $i += 4) { $t = $px[$i]; $px[$i] = $px[$i + 2]; $px[$i + 2] = $t }   # BGRA -> RGBA
  $hdr = [BitConverter]::GetBytes([uint32]$bmp.Width) + [BitConverter]::GetBytes([uint32]$bmp.Height)
  [IO.File]::WriteAllBytes($f[1], [byte[]]($hdr + $px)); $bmp.Dispose()
}
