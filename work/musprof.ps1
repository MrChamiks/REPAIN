# musprof.ps1 -Name x [-Env @{}] [-Secs 8] -- Museum FreePlay3 (Kenneth): PAIN_PROF sample + per-thread CPU over -Secs
# while aimed throws run (like modes760.ps1); PERF lines in auto760_<Name>\run.err.
param([string]$Name = 'musprof', [hashtable]$Env = @{}, [int]$Secs = 8, [string]$Challenge = 'FreePlay3', [string]$Character = 'Kenneth',
      [switch]$Trace, [string]$PgoDump = '', [string]$Exe = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe')
$root = 'E:\GAMES\PainRecomp'; $out = "$root\work\auto760_$Name"
$e = @{ PERF = '1'; PAIN_FI_STATS = '1' }
if ($Trace) { $e.PS3_FTRACE = "L2:${Secs}:$out\trace.txt" } else { $e.PAIN_PROF = "-1:${Secs}:$out\prof.txt" }
foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
& "$root\work\autorun760.ps1" -Theme Museum -Challenge $Challenge -Character $Character -Name $Name -Settle 10 -Keep -Press 0x4000,0x0000 -Env $e -Exe $Exe | Out-Null
$pid2 = [int](Get-Content "$root\work\live.pid"); $pr = Get-Process -Id $pid2 -ErrorAction SilentlyContinue
if (-not $pr) { 'process gone'; return }
$pad = "$out\pad.txt"; $rng = New-Object Random 7
function Throw1 { $up = 1000 + $rng.Next(600); ('0x0010 {0}' -f [int]($up / 34)) | Set-Content -NoNewline $pad; Start-Sleep -Milliseconds ($up + 150)
    '0x4000 12' | Set-Content -NoNewline $pad; Start-Sleep -Milliseconds 600; '' | Set-Content -NoNewline $pad; Start-Sleep -Milliseconds 1500 }
Throw1
$t0 = @{}; foreach ($t in $pr.Threads) { try { $t0[$t.Id] = $t.TotalProcessorTime.TotalMilliseconds } catch {} }
$c0 = $pr.TotalProcessorTime.TotalMilliseconds; $w = [Diagnostics.Stopwatch]::StartNew()
if (-not $Trace) { '' | Set-Content "$out\prof.txt.go" }
while ($w.Elapsed.TotalSeconds -lt $Secs + 2) { Throw1 }
$pr.Refresh(); $el = $w.Elapsed.TotalMilliseconds; $c1 = $pr.TotalProcessorTime.TotalMilliseconds
$rows = foreach ($t in $pr.Threads) { try { '{0},{1:N1}' -f $t.Id, (100 * ($t.TotalProcessorTime.TotalMilliseconds - $t0[$t.Id]) / $el) } catch {} }
$rows | Set-Content "$out\cpu.csv"
Start-Sleep 4
if ($PgoDump) { '' | Set-Content $PgoDump; Start-Sleep 12 }   # instrumented (PAIN_PGO=GEN) exe: write the .profraw now
Stop-Process -Id $pid2 -Force
'process {0:N0}% over {1:N1} s' -f (100 * ($c1 - $c0) / $el), ($el / 1000)
Select-String -Path "$out\run.err" -Pattern '\[PERF\] ([\d.]+) fps.*?(\d+)k verts' | Select-Object -Last 6 | ForEach-Object { $_.Line.Substring(0, [math]::Min(200, $_.Line.Length)) }
Select-String -Path "$out\run.err" -Pattern 'FI-LATE' | Select-Object -Last 8 | ForEach-Object { $_.Line }
& "$root\tools\python\python.exe" -I "$root\work\cpu_threads.py" "$out\prof.txt" ([IO.Path]::ChangeExtension($Exe, '.map')) "$out\cpu.csv" > "$out\cpu_report.txt"
"report: $out\cpu_report.txt"
