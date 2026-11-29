# shot.ps1 -ProcessId <pid> -Out <png> [-Wait ms] -- grabs a window's client area with PrintWindow
# (PW_RENDERFULLCONTENT), like work\press760.ps1 does for the game. Used to capture launcher\shots\*.png.
param([int]$ProcessId, [string]$Out, [int]$Wait = 0)
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class WP {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
}
'@
if ($Wait) { Start-Sleep -Milliseconds $Wait }
$p = Get-Process -Id $ProcessId -ErrorAction SilentlyContinue
if (-not $p) { 'the process is not running'; exit 1 }
$h = $p.MainWindowHandle
if ($h -eq [IntPtr]::Zero) { 'no window'; exit 1 }
$r = New-Object WP+RECT; [void][WP]::GetClientRect($h, [ref]$r)
$bmp = New-Object System.Drawing.Bitmap ([Math]::Max(1, $r.R)), ([Math]::Max(1, $r.B))
$g = [System.Drawing.Graphics]::FromImage($bmp); $dc = $g.GetHdc()
[void][WP]::PrintWindow($h, $dc, 3)   # PW_CLIENTONLY | PW_RENDERFULLCONTENT
$g.ReleaseHdc($dc); $g.Dispose()
$bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
"$Out ($($r.R)x$($r.B))"
