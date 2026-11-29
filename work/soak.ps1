# soak.ps1 [-Exe x] [-Minutes 20] [-Name s] [-Mask FF] [-Burn 6] -- a long loaded session for the SPU/PPU deadlock:
# Amusement Park free play, a launch every 8 s, the game limited to -Mask (FF = 4C/8T) with -Burn busy loops beside it.
# Stops at the first "renderer stuck" (the watchdog's 30 s report) or after -Minutes; prints when, and how many
# PUTLLC races the fix caught.
param([string]$Exe = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe', [int]$Minutes = 20, [string]$Name = 'soak',
      [string]$Mask = 'FF', [int]$Burn = 6, [hashtable]$Env = @{})
$work = 'E:\GAMES\PainRecomp\work'
& "$work\burn760.ps1" -Count $Burn | Out-Null
try {
    & "$work\autorun760.ps1" -Theme AmusementPark -Name $Name -Settle 5 -Keep -Press @(0x4000) -Exe $Exe `
       -Env (@{ PAIN_AFFINITY = $Mask; PS3_MUTE = '1'; REPAIN_SET_interp = '0' } + $Env) 2>$null | Out-Null
    $d = "$work\auto760_$Name"; $p = Get-Process -Id (Get-Content "$work\live.pid") -ErrorAction SilentlyContinue
    $t0 = Get-Date; $stuck = $false
    while (((Get-Date) - $t0).TotalMinutes -lt $Minutes -and $p -and -not $p.HasExited) {
        '0x4000 12' | Set-Content -NoNewline "$d\pad.txt"; Start-Sleep 8
        if (Select-String -Path "$d\run.err", "$d\run.out" -Pattern 'renderer stuck' -SimpleMatch -Quiet) { $stuck = $true; break }
    }
    $min = [math]::Round(((Get-Date) - $t0).TotalMinutes, 1)
    $races = (Select-String -Path "$d\run.err" -Pattern 'PPU store landed' -SimpleMatch).Count
    $spins = (Select-String -Path "$d\run.err" -Pattern 'spu-spin' -SimpleMatch).Count
    "{0}: {1} after {2} min (exited: {3}); PUTLLC races caught {4}; spu-spin reports {5}" -f $Name,
        $(if ($stuck) { 'RENDERER STUCK' } else { 'no stall' }), $min, $(if ($p) { $p.HasExited } else { '?' }), $races, $spins
} finally {
    Stop-Process -Id (Get-Content "$work\live.pid") -Force -ErrorAction SilentlyContinue
    & "$work\burn760.ps1" -Stop | Out-Null
}
