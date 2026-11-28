# cpuprof760.ps1 -Name x [-Env @{}] [-Secs 6] [-Depth 0] -- 07.60 Downtown standing start view (the heavy one):
# a PAIN_PROF sample of every thread over -Secs, the OS CPU time of each thread over the same window
# (auto760_<Name>\cpu.csv) and work\cpu_threads.py's report joining both (auto760_<Name>\cpu_report.txt).
param([string]$Name = 'cpuprof', [hashtable]$Env = @{}, [int]$Secs = 6, [int]$Depth = 0, [string]$PgoDump = '',
      [string]$Exe = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe')
$root = 'E:\GAMES\PainRecomp'; $out = "$root\work\auto760_$Name"
$e = @{ PERF = '1'; PAIN_PROF = "-1:${Secs}:$out\prof.txt" }
if ($Depth -gt 0) { $e.PAIN_PROF_DEPTH = "$Depth" }
foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
& "$root\work\autorun760.ps1" -Theme Downtown -Challenge FreePlay -Name $Name -Settle 15 -Keep -Press 0x4000,0x0000,0x4000 -Env $e -Exe $Exe | Out-Null
Start-Sleep 3
$pid2 = [int](Get-Content "$root\work\live.pid"); $pr = Get-Process -Id $pid2 -ErrorAction SilentlyContinue
if (-not $pr) { 'process gone'; return }
$t0 = @{}; foreach ($t in $pr.Threads) { try { $t0[$t.Id] = $t.TotalProcessorTime.TotalMilliseconds } catch {} }
$c0 = $pr.TotalProcessorTime.TotalMilliseconds; $w = [Diagnostics.Stopwatch]::StartNew()
'' | Set-Content "$out\prof.txt.go"
Start-Sleep $Secs; $pr.Refresh(); $el = $w.Elapsed.TotalMilliseconds; $c1 = $pr.TotalProcessorTime.TotalMilliseconds
$rows = foreach ($t in $pr.Threads) { try { '{0},{1:N1}' -f $t.Id, (100 * ($t.TotalProcessorTime.TotalMilliseconds - $t0[$t.Id]) / $el) } catch {} }
$rows | Set-Content "$out\cpu.csv"
Start-Sleep 4   # the sampler writes its file at the end of its window
if ($PgoDump) { '' | Set-Content $PgoDump; Start-Sleep 12 }   # instrumented (PAIN_PGO=GEN) exe: write the .profraw now
Stop-Process -Id $pid2 -Force
'process {0:N0}% over {1:N1} s' -f (100 * ($c1 - $c0) / $el), ($el / 1000)
Select-String -Path "$out\run.err" -Pattern '\[PERF\] ([\d.]+) fps.*?(\d+)k verts' | Select-Object -Last 3 |
    ForEach-Object { '{0} fps / {1}k verts' -f $_.Matches[0].Groups[1].Value, $_.Matches[0].Groups[2].Value }
& "$root\tools\python\python.exe" -I "$root\work\cpu_threads.py" "$out\prof.txt" ([IO.Path]::ChangeExtension($Exe, '.map')) "$out\cpu.csv" > "$out\cpu_report.txt"
"report: $out\cpu_report.txt"
