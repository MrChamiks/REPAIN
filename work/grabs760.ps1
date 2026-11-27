# grabs760.ps1 -Theme Downtown [-Challenge FreePlay] [-Character Jarvis] [-Launches 3] [-Gap 8] [-Grabs 24] [-Every 500]
#   [-Env @{}] [-Name x] -- autorun760 into a level (60 FPS by default), launch -Launches times -Gap s apart, then grab
# the game window (PrintWindow: what is on screen, midpoints included) -Grabs times every -Every ms while the next
# launch flies. Output: work\auto760_<Name>\g<NN>.png.
param([string]$Theme = 'Downtown', [string]$Challenge = 'FreePlay', [string]$Character = 'Jarvis',
      [int]$Launches = 3, [int]$Gap = 8, [int]$Grabs = 24, [int]$Every = 500, [hashtable]$Env = @{}, [string]$Name = 'grabs')
$work = 'E:\GAMES\PainRecomp\work'; $out = "$work\auto760_$Name"
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class WG {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
}
'@
$e = @{ REPAIN_SET_interp = '1'; REPAIN_SET_vsync = '1' }
foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
& "$work\autorun760.ps1" -Theme $Theme -Challenge $Challenge -Character $Character -Name $Name -Settle 10 -Keep -Press 0x4000,0x0000 -Env $e | Out-Null
$pad = "$out\pad.txt"
try {
    $p = Get-Process -Id (Get-Content "$work\live.pid")
    for ($i = 0; $i -lt $Launches; $i++) {
        '0x0080 15' | Set-Content -NoNewline $pad; Start-Sleep -Milliseconds 700      # aim a little left
        '0x4000 12' | Set-Content -NoNewline $pad; Start-Sleep -Milliseconds 600      # launch
        '' | Set-Content -NoNewline $pad; Start-Sleep -Seconds $Gap
        '0x4000 12' | Set-Content -NoNewline $pad; Start-Sleep -Milliseconds 800      # past the score screen, if any
        '' | Set-Content -NoNewline $pad; Start-Sleep -Seconds 2
    }
    '0x0020 15' | Set-Content -NoNewline $pad; Start-Sleep -Milliseconds 700
    '0x4000 12' | Set-Content -NoNewline $pad
    for ($g = 0; $g -lt $Grabs; $g++) {
        $r = New-Object WG+RECT; [void][WG]::GetClientRect($p.MainWindowHandle, [ref]$r)
        $bmp = New-Object System.Drawing.Bitmap ([Math]::Max(1, $r.R)), ([Math]::Max(1, $r.B))
        $gr = [System.Drawing.Graphics]::FromImage($bmp); $dc = $gr.GetHdc()
        [void][WG]::PrintWindow($p.MainWindowHandle, $dc, 3); $gr.ReleaseHdc($dc)   # client area, full content
        $bmp.Save(('{0}\g{1:D2}.png' -f $out, $g), [System.Drawing.Imaging.ImageFormat]::Png); $gr.Dispose(); $bmp.Dispose()
        Start-Sleep -Milliseconds $Every
    }
} finally { Stop-Process -Id (Get-Content "$work\live.pid") -Force -ErrorAction SilentlyContinue }
"$Grabs grabs in $out"
