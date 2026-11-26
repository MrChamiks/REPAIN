# postkey.ps1 -Keys F1,DOWN,RIGHT [-Delay 300] [-ProcId n] -- post WM_KEYDOWN/WM_KEYUP to a running
# PainRecomp window (default: the instance bench.ps1 started, work\live.pid). No focus change: the window
# procedure gets the keys even in the background. For the F1 overlay.
param([string[]]$Keys, [int]$Delay = 300, [int]$ProcId = 0)
if (-not ('PK2' -as [type])) {
Add-Type @'
using System; using System.Runtime.InteropServices; using System.Text;
public class PK2 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll", CharSet = CharSet.Ansi)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  public static IntPtr Find(uint want) {
    IntPtr found = IntPtr.Zero;
    EnumWindows((h, l) => { uint pid; GetWindowThreadProcessId(h, out pid);
      var sb = new StringBuilder(64); GetClassName(h, sb, 64);
      if (pid == want && sb.ToString() == "ps3recomp_d3d12") { found = h; return false; } return true; }, IntPtr.Zero);
    return found; } }
'@
}
if (-not $ProcId) { $ProcId = [int](Get-Content E:\GAMES\PainRecomp\work\live.pid) }
$vk = @{ F1 = 0x70; UP = 0x26; DOWN = 0x28; LEFT = 0x25; RIGHT = 0x27; ENTER = 0x0D; ESC = 0x1B }
$h = [PK2]::Find([uint32]$ProcId)
if ($h -eq [IntPtr]::Zero) { "PainRecomp window (pid $ProcId) not found"; return }
foreach ($k in $Keys) {
    $c = $vk[$k.ToUpper()]; if (-not $c) { "unknown key $k"; continue }
    [void][PK2]::PostMessage($h, 0x0100, [IntPtr]$c, [IntPtr]1)
    [void][PK2]::PostMessage($h, 0x0101, [IntPtr]$c, [IntPtr]0xC0000001)
    Start-Sleep -Milliseconds $Delay
}
