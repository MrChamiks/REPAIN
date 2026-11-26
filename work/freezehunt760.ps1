# freezehunt760.ps1 [-Theme MovieLot] [-Runs 6] [-Env @{}] [-Name fz] -- the in-level freeze: the level starts and shows,
# then the scene stops being drawn (PERF: 0k verts while frames still present). Each run: autorun760.ps1 into the level
# (X presses until the level script runs), boot watchdog off, PAIN_PROF sampling every thread 75-85 s after the start.
# FROZE = scene vertices were drawn, and the last 4 PERF lines report none. Stops at the first freeze; its profile stays in
# work\auto760_<Name>_<i>\prof.txt (work\prof_hang.py <prof> port\build760\PainRecomp.map).
param([string]$Theme = 'MovieLot', [int]$Runs = 6, [hashtable]$Env = @{}, [string]$Name = 'fz')
foreach ($i in 1..$Runs) {
    $n = "${Name}_$i"; $dir = "E:\GAMES\PainRecomp\work\auto760_$n"
    $e = @{ PERF = '1'; PAIN_BOOT_WATCHDOG = '0'; PAIN_PROF = "75:10:$dir\prof.txt"; PAIN_PROF_DEPTH = '12' }
    foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
    & E:\GAMES\PainRecomp\work\autorun760.ps1 -Theme $Theme -Challenge FreePlay -Name $n -Settle 15 -Keep -Press 0x4000,0x0000,0x4000,0x0000,0x4000 -Env $e | Out-Null
    for ($t = 0; $t -lt 40; $t++) { if (Select-String -Path "$dir\run.err" -Pattern '\[prof\] wrote' -Quiet) { break }; Start-Sleep 2 }
    Stop-Process -Id (Get-Content E:\GAMES\PainRecomp\work\live.pid) -Force -ErrorAction SilentlyContinue
    $v = @(Select-String -Path "$dir\run.err" -Pattern '\[PERF\] [\d.]+ fps.*?(\d+)k verts' | ForEach-Object { [int]$_.Matches[0].Groups[1].Value })
    $drew = ($v | Where-Object { $_ -gt 0 }).Count -gt 0
    $last = $v | Select-Object -Last 4
    $froze = $drew -and $last.Count -eq 4 -and (($last | Measure-Object -Maximum).Maximum -eq 0)
    '{0}: {1} (last PERF verts: {2})' -f $n, ($(if ($froze) { 'FROZE' } elseif (-not $drew) { 'level never drawn' } else { 'ok' })), ($last -join ',')
    if ($froze) { break } else { Remove-Item -Force "$dir\prof.txt" -ErrorAction SilentlyContinue }
}
