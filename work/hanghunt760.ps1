# hanghunt760.ps1 [-Runs 8] [-Env @{}] [-Name hh] [-StopAtHangs 1] -- the level-load lock-up: start Downtown FreePlay
# (autorun760.ps1 with the usual X presses) up to -Runs times. HUNG = the level script never starts its coroutines
# ("[coro] start" in run.err; healthy runs print it right after the front-end music file opens). Every run samples all
# threads with PAIN_PROF from 55 s to 65 s (chains, PAIN_PROF_DEPTH=12); a hung run keeps work\auto760_<Name>_<i>\prof.txt
# (work\prof_hang.py / cpu_threads.py / prof_top.py read it).
param([int]$Runs = 8, [hashtable]$Env = @{}, [string]$Name = 'hh', [int]$StopAtHangs = 1, [switch]$NoProf)
$hangs = 0
foreach ($i in 1..$Runs) {
    $n = "${Name}_$i"; $dir = "E:\GAMES\PainRecomp\work\auto760_$n"
    $e = @{ PERF = '1' }
    if (-not $NoProf) { $e.PAIN_PROF = "55:10:$dir\prof.txt"; $e.PAIN_PROF_DEPTH = '12' }
    foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
    & E:\GAMES\PainRecomp\work\autorun760.ps1 -Theme Downtown -Challenge FreePlay -Name $n -Settle 15 -Keep -Press 0x4000,0x0000,0x4000 -Env $e | Out-Null
    if ($NoProf) { Start-Sleep 8 }
    else { for ($t = 0; $t -lt 30; $t++) { if (Select-String -Path "$dir\run.err" -Pattern '\[prof\] wrote' -Quiet) { break }; Start-Sleep 2 } }
    Stop-Process -Id (Get-Content E:\GAMES\PainRecomp\work\live.pid) -Force -ErrorAction SilentlyContinue
    $hung = -not (Select-String -Path "$dir\run.err" -Pattern '\[coro\] start' -Quiet)
    if ($hung) { $hangs++ } else { Remove-Item -Force "$dir\prof.txt" -ErrorAction SilentlyContinue }
    '{0}: {1}' -f $n, ($(if ($hung) { 'HUNG (profile kept)' } else { 'ok' }))
    if ($hangs -ge $StopAtHangs) { break }
}
