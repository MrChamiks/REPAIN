# Press and hold one key (~150 ms) in the RPCS3 game window, then wait.
# usage: rpcs3_key.ps1 -Key x|enter|up|down|left|right|c [-Wait 2]
param([string]$Key, [int]$Wait = 2, [int]$Hold = 150)
if (-not ('RK2' -as [type])) {
Add-Type @'
using System; using System.Runtime.InteropServices;
public class RK2 { [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte sc, uint f, UIntPtr e);
[DllImport("user32.dll")] public static extern uint MapVirtualKey(uint c, uint t); }
'@
}
$vk = @{ x = 0x58; c = 0x43; z = 0x5A; v = 0x56; enter = 0x0D; up = 0x26; down = 0x28; left = 0x25; right = 0x27 }[$Key.ToLower()]
if (-not $vk) { "unknown key $Key"; return }
$p = Get-Process -Id ([int](Get-Content E:\GAMES\PainRecomp\work\rpcs3.pid)) -ErrorAction SilentlyContinue
if (-not $p) { "rpcs3 not running"; return }
if ([RK2]::GetForegroundWindow() -ne $p.MainWindowHandle) {   # an Alt tap breaks the next key in RPCS3, so only when needed
    [RK2]::keybd_event(0x12, 0, 0, [UIntPtr]::Zero); [RK2]::keybd_event(0x12, 0, 2, [UIntPtr]::Zero)
    [void][RK2]::SetForegroundWindow($p.MainWindowHandle); Start-Sleep -Milliseconds 800
    [RK2]::keybd_event(0x7C, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 100   # F13 soaks up the post-Alt glitch
    [RK2]::keybd_event(0x7C, 0, 2, [UIntPtr]::Zero); Start-Sleep -Milliseconds 300
}
$ext = if ($vk -ge 0x25 -and $vk -le 0x28) { 1 } else { 0 }
$sc = [byte][RK2]::MapVirtualKey($vk, 0)
[RK2]::keybd_event([byte]$vk, $sc, $ext, [UIntPtr]::Zero); Start-Sleep -Milliseconds $Hold
[RK2]::keybd_event([byte]$vk, $sc, 2 -bor $ext, [UIntPtr]::Zero)
Start-Sleep -Seconds $Wait

