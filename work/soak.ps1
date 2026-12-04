# soak.ps1 [-Exe x] [-Minutes 20] [-Name s] [-Mask FF] [-Burn 6] -- a long loaded session for the SPU/PPU deadlock:
# Amusement Park free play, a launch every 8 s, the game limited to -Mask (FF = 4C/8T) with -Burn busy loops beside it.
# Stops at the first "renderer stuck" (the watchdog's 30 s report) or after -Minutes; prints when, and how many
# PUTLLC races the fix caught.
# A whole-process hang (run.err not growing for 45 s and no watchdog report -- the watchdog itself is stuck) is
# written to auto760_<Name>\hang.dmp (dbghelp MiniDumpWriteDump: every thread's registers and stack) before the
# process is killed; work\dmp_threads.py reads the threads' RIPs out of it.
param([string]$Exe = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe', [int]$Minutes = 20, [string]$Name = 'soak',
      [string]$Mask = 'FF', [int]$Burn = 6, [hashtable]$Env = @{},
      [string]$Theme = 'AmusementPark', [string]$Challenge = 'FreePlay', [string[]]$Cycle = @('0x4000'))
# -Cycle: the pad masks sent in turn, one every 8 s (tutorial: '0x4000','0x4000','0x0001' -- X dismisses the lesson
# card and launches, SELECT resets the level (the game's own 'reset level' button))
# -Theme Downtown -Challenge Tutorial: both player reports of the freeze (DonMarek and another, 3 Dec) came from the
# tutorial, after many level resets (9 in the second log; a plain Amusement Park soak resets once, at the start)
$work = 'E:\GAMES\PainRecomp\work'
if (-not ('SoakDump' -as [type])) {
    Add-Type -TypeDefinition @'
using System; using System.IO; using System.Runtime.InteropServices;
public static class SoakDump {
    [DllImport("dbghelp.dll", SetLastError = true)]
    static extern bool MiniDumpWriteDump(IntPtr hProcess, uint pid, Microsoft.Win32.SafeHandles.SafeFileHandle hFile,
                                         uint type, IntPtr exc, IntPtr user, IntPtr cb);
    public static bool Write(System.Diagnostics.Process p, string path) {
        using (var fs = new FileStream(path, FileMode.Create, FileAccess.ReadWrite, FileShare.None))
            /* MiniDumpWithThreadInfo (0x1000) | MiniDumpWithUnloadedModules (0x20): thread contexts and stacks */
            return MiniDumpWriteDump(p.Handle, (uint)p.Id, fs.SafeFileHandle, 0x1020, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero);
    }
}
'@
}
& "$work\burn760.ps1" -Count $Burn | Out-Null
try {
    & "$work\autorun760.ps1" -Theme $Theme -Challenge $Challenge -Name $Name -Settle 5 -Keep -Press @(0x4000) -Exe $Exe `
       -Env (@{ PAIN_AFFINITY = $Mask; PS3_MUTE = '1'; REPAIN_SET_interp = '0' } + $Env) 2>$null | Out-Null
    $d = "$work\auto760_$Name"; $p = Get-Process -Id (Get-Content "$work\live.pid") -ErrorAction SilentlyContinue
    $t0 = Get-Date; $stuck = $false; $hung = $false
    $lastLen = -1; $lastGrow = Get-Date; $tick = 0
    while (((Get-Date) - $t0).TotalMinutes -lt $Minutes -and $p -and -not $p.HasExited) {
        "$($Cycle[$tick++ % $Cycle.Count]) 12" | Set-Content -NoNewline "$d\pad.txt"; Start-Sleep 8
        if (Select-String -Path "$d\run.err", "$d\run.out" -Pattern 'renderer stuck' -SimpleMatch -Quiet) {
            # the watchdog then samples every thread for 6 s into work\stall_prof_<n>.txt: let it finish
            $stuck = $true; Start-Sleep 28
            Move-Item "$work\stall_prof_*.txt" $d -Force -ErrorAction SilentlyContinue; break }
        $len = (Get-Item "$d\run.err").Length
        if ($len -ne $lastLen) { $lastLen = $len; $lastGrow = Get-Date }
        elseif (((Get-Date) - $lastGrow).TotalSeconds -ge 45) {
            $hung = $true
            $ok = [SoakDump]::Write($p, "$d\hang.dmp")
            "{0}: whole-process hang, log silent for 45 s; minidump written: {1}" -f $Name, $ok | Out-File -Append "$d\soak_note.txt"
            break
        }
    }
    $min = [math]::Round(((Get-Date) - $t0).TotalMinutes, 1)
    $races = (Select-String -Path "$d\run.err" -Pattern 'PPU store landed' -SimpleMatch).Count
    $spins = (Select-String -Path "$d\run.err" -Pattern 'spu-spin' -SimpleMatch).Count
    $what = if ($stuck) { 'RENDERER STUCK' } elseif ($hung) { 'PROCESS HUNG (hang.dmp)' } else { 'no stall' }
    "{0}: {1} after {2} min (exited: {3}); PUTLLC races caught {4}; spu-spin reports {5}" -f $Name,
        $what, $min, $(if ($p) { $p.HasExited } else { '?' }), $races, $spins
} finally {
    Stop-Process -Id (Get-Content "$work\live.pid") -Force -ErrorAction SilentlyContinue
    & "$work\burn760.ps1" -Stop | Out-Null
}
