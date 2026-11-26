# Capture the RPCS3 game window (PrintWindow, full content) to work\rpcs3_shot.png at half size.
Add-Type -AssemblyName System.Drawing
if (-not ('RS' -as [type])) {
Add-Type @'
using System; using System.Runtime.InteropServices;
public class RS { [StructLayout(LayoutKind.Sequential)] public struct R { public int L,T,Ri,B; }
[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out R r);
[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint f); }
'@
}
$p = Get-Process -Id ([int](Get-Content E:\GAMES\PainRecomp\work\rpcs3.pid)) -ErrorAction SilentlyContinue
if (-not $p) { "rpcs3 not running"; return }
$h = $p.MainWindowHandle; $r = New-Object RS+R; [void][RS]::GetClientRect($h, [ref]$r)
$b = New-Object Drawing.Bitmap $r.Ri, $r.B; $g = [Drawing.Graphics]::FromImage($b); $dc = $g.GetHdc()
[void][RS]::PrintWindow($h, $dc, 3); $g.ReleaseHdc($dc)
$s = New-Object Drawing.Bitmap ([int]($r.Ri / 2)), ([int]($r.B / 2)); $g2 = [Drawing.Graphics]::FromImage($s)
$g2.DrawImage($b, 0, 0, $s.Width, $s.Height); $s.Save('E:\GAMES\PainRecomp\work\rpcs3_shot.png'); "$($r.Ri)x$($r.B) title=$($p.MainWindowTitle)"
