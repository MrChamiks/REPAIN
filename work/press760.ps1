# press760.ps1 [<mask> [polls]] [-Wait ms] [-Shot name] -- for the session started by menu760.ps1: press a pad mask
# (0x4000 X, 0x2000 O, 0x0008 START, 0x0010 UP, 0x0040 DOWN, 0x0080 LEFT, 0x0020 RIGHT, 0x1000 TRIANGLE, 0x8000 SQUARE,
# 0x0400 L1, 0x0800 R1), wait, then grab the game window into work\auto760_<session>\<shot>.png (PrintWindow).
param([string]$Mask = '', [int]$Polls = 8, [int]$Wait = 1500, [string]$Shot = '')
$work = 'E:\GAMES\PainRecomp\work'; $name = (Get-Content "$work\live.session").Trim(); $out = "$work\auto760_$name"
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class WP {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
}
'@
if ($Mask) { "$Mask $Polls" | Set-Content -NoNewline "$out\pad.txt" }
Start-Sleep -Milliseconds $Wait
$p = Get-Process -Id (Get-Content "$work\live.pid") -ErrorAction SilentlyContinue
if (-not $p) { 'the game is not running'; return }
if (-not $Shot) { $n = @(Get-ChildItem "$out\s*.png" -ErrorAction SilentlyContinue).Count; $Shot = 's{0:D2}' -f $n }
$r = New-Object WP+RECT; [void][WP]::GetClientRect($p.MainWindowHandle, [ref]$r)
$bmp = New-Object System.Drawing.Bitmap ([Math]::Max(1, $r.R)), ([Math]::Max(1, $r.B))
$g = [System.Drawing.Graphics]::FromImage($bmp); $dc = $g.GetHdc(); [void][WP]::PrintWindow($p.MainWindowHandle, $dc, 3); $g.ReleaseHdc($dc)
$path = "$out\$Shot.png"
# half size: enough to read the menus, a quarter of the tokens
$h = New-Object System.Drawing.Bitmap ([int]($bmp.Width / 2)), ([int]($bmp.Height / 2))
$gh = [System.Drawing.Graphics]::FromImage($h); $gh.InterpolationMode = 'HighQualityBicubic'; $gh.DrawImage($bmp, 0, 0, $h.Width, $h.Height)
$h.Save($path, [System.Drawing.Imaging.ImageFormat]::Png); $gh.Dispose(); $h.Dispose(); $g.Dispose(); $bmp.Dispose()
$path
