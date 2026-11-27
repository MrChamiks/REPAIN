# trophy760.ps1 [-Name x] [-Theme Axe] [-Challenge FreePlay] -- trophy check: autorun760 into a level with a test
# trophy notification (TROPHY_TOAST_TEST), grab the game window while the toast shows, then open the F2 trophy
# list (WM_KEYDOWN posted to the window, no focus needed) and grab it, page down and grab again.
# Output: work\auto760_<Name>\{toast,list1,list2}.png + the trophy lines of run.out.
param([string]$Name = 'tro', [string]$Theme = 'Axe', [string]$Challenge = 'FreePlay', [int]$ToastAt = 75,
      [hashtable]$Env = @{})
$work = 'E:\GAMES\PainRecomp\work'; $out = "$work\auto760_$Name"
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class W {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
}
'@
function Grab([string]$file) {
    $p = Get-Process -Id (Get-Content "$work\live.pid") -ErrorAction SilentlyContinue
    if (-not $p) { "no process"; return }
    $r = New-Object W+RECT; [void][W]::GetWindowRect($p.MainWindowHandle, [ref]$r)
    $w = $r.R - $r.L; $h = $r.B - $r.T
    $bmp = New-Object System.Drawing.Bitmap $w, $h
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    # PrintWindow(PW_RENDERFULLCONTENT): the window's own content even when another window covers it
    $dc = $g.GetHdc(); [void][W]::PrintWindow($p.MainWindowHandle, $dc, 2); $g.ReleaseHdc($dc)
    $bmp.Save($file, [System.Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()
    "$file ($w x $h)"
}
function Key([int]$vk) {
    $p = Get-Process -Id (Get-Content "$work\live.pid")
    [void][W]::PostMessage($p.MainWindowHandle, 0x100, [IntPtr]$vk, [IntPtr]0)
    [void][W]::PostMessage($p.MainWindowHandle, 0x101, [IntPtr]$vk, [IntPtr]0)
}
$e = @{ TROPHY_TOAST_TEST = "0:$ToastAt" }
foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
$t0 = Get-Date
& "$work\autorun760.ps1" -Theme $Theme -Challenge $Challenge -Name $Name -Settle 8 -Keep -Press 0x4000,0x0000 -Env $e | Out-Null
try {
    # the toast clock starts at the first presented frame, a few seconds after launch: grab three times
    $left = $ToastAt + 1 - ((Get-Date) - $t0).TotalSeconds
    if ($left -gt 0) { Start-Sleep -Seconds $left }
    foreach ($i in 1..3) { Grab "$out\toast$i.png"; Start-Sleep -Milliseconds 1700 }
    Start-Sleep 4
    Key 0x71; Start-Sleep 2; Grab "$out\list1.png"      # F2
    Key 0x22; Start-Sleep 2; Grab "$out\list2.png"      # Page Down
    Key 0x71; Start-Sleep 1                             # F2 closes
} finally {
    Stop-Process -Id (Get-Content "$work\live.pid") -Force -ErrorAction SilentlyContinue
}
Select-String -Path "$out\run.out", "$out\run.err" -Pattern 'sceNpTrophy|TROPHY|trophy' | Select-Object -First 30 | ForEach-Object { $_.Line }
