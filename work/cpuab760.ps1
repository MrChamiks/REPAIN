# cpuab760.ps1 -Configs @{name=@{VAR='v'}} [-Rounds 1] -- interleaved, 07.60 Downtown standing start view (the heavy
# one): per run, the process CPU and its hottest threads over 8 s (OS thread times, % of one core), PERF fps and verts.
param([hashtable]$Configs, [int]$Rounds = 1)
foreach ($r in 1..$Rounds) { foreach ($k in ($Configs.Keys | Sort-Object)) {
    $n = "cab_${k}_$r"; $e = @{ PERF = '1' }
    $x = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe'   # EXE=<path> in a config: another build
    foreach ($v in $Configs[$k].Keys) { if ($v -eq 'EXE') { $x = $Configs[$k][$v] } else { $e[$v] = $Configs[$k][$v] } }
    & E:\GAMES\PainRecomp\work\autorun760.ps1 -Theme Downtown -Challenge FreePlay -Name $n -Settle 15 -Keep -Press 0x4000,0x0000,0x4000 -Env $e -Exe $x | Out-Null
    Start-Sleep 3
    $pid2 = [int](Get-Content E:\GAMES\PainRecomp\work\live.pid); $pr = Get-Process -Id $pid2 -ErrorAction SilentlyContinue
    if (-not $pr) { "${k}#${r}: process gone"; continue }
    $t0 = @{}; foreach ($t in $pr.Threads) { try { $t0[$t.Id] = $t.TotalProcessorTime.TotalMilliseconds } catch {} }
    $c0 = $pr.TotalProcessorTime.TotalMilliseconds; $k0 = $pr.PrivilegedProcessorTime.TotalMilliseconds; $w = [Diagnostics.Stopwatch]::StartNew(); Start-Sleep 8; $pr.Refresh()
    $el = $w.Elapsed.TotalMilliseconds; $c1 = $pr.TotalProcessorTime.TotalMilliseconds; $k1 = $pr.PrivilegedProcessorTime.TotalMilliseconds
    $th = foreach ($t in $pr.Threads) { try { [math]::Round(100 * ($t.TotalProcessorTime.TotalMilliseconds - $t0[$t.Id]) / $el) } catch {} }
    $top = ($th | Sort-Object -Descending | Select-Object -First 8) -join ' '
    Stop-Process -Id $pid2 -Force
    $p = Select-String -Path "E:\GAMES\PainRecomp\work\auto760_$n\run.err" -Pattern '\[PERF\] ([\d.]+) fps.*?(\d+)k verts' | Select-Object -Last 3 |
         ForEach-Object { '{0}/{1}k' -f $_.Matches[0].Groups[1].Value, $_.Matches[0].Groups[2].Value }
    '{0}#{1}: process {2:N0}% (kernel {5:N0}%) | top threads {3} | {4}' -f $k, $r, (100 * ($c1 - $c0) / $el), $top, ($p -join ' '), (100 * ($k1 - $k0) / $el)
} }
