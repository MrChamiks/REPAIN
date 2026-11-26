# slowhunt760.ps1 [-Tries 8] [-Below 26] -- runs work\cpuprof760.ps1 (Downtown heavy view, PAIN_PROF + per-thread
# OS CPU) until a run's PERF fps falls under -Below: the bimodal "slow mode" (~21-23 FPS, kernel time x2). Keeps
# every run's auto760_slowhunt_<i> folder; prints each run's fps and stops at the first slow one.
param([int]$Tries = 8, [double]$Below = 26, [hashtable]$Env = @{}, [int]$Depth = 0)
$root = 'E:\GAMES\PainRecomp'
for ($i = 1; $i -le $Tries; $i++) {
    $n = "slowhunt_$i"
    $o = & "$root\work\cpuprof760.ps1" -Name $n -Env $Env -Depth $Depth
    $fps = @(Select-String -Path "$root\work\auto760_$n\run.err" -Pattern '\[PERF\] ([\d.]+) fps' | Select-Object -Last 3 |
             ForEach-Object { [double]$_.Matches[0].Groups[1].Value })
    $m = if ($fps.Count) { ($fps | Measure-Object -Average).Average } else { 0 }
    '{0}: {1} | mean {2:N1} fps' -f $n, (($o | Select-Object -First 1) -join ''), $m
    if ($fps.Count -and $m -lt $Below) { "SLOW: $root\work\auto760_$n"; break }
}
