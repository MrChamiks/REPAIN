# matrix760.ps1 -Scenarios 'Theme/Challenge/Character[/solution path]', ... [-Secs 30] [-ThrowEvery 5] [-Env @{}] [-Tag x]
# For each scenario: autorun760 into the level, START, then X every -ThrowEvery s (launch, the flight, the next
# launch...) for -Secs, PERF on. Per run: the PERF fps of every 20-frame window after the level script started,
# min / mean, windows under 29, the vertex range, and a verdict:
#   OK      every window >= 29
#   DROPS   some windows < 29
#   SLOW    the mean < 26 (the slow mode)
#   STALL   the renderer never drew (boot stall, 0 vertices): retried once
#   NOLEVEL the level script never started
# One line per run; work\auto760_mx_<tag>_<i>\ keeps each run's log. Results also appended to work\matrix760.log.
param([string[]]$Scenarios, [int]$Secs = 30, [int]$ThrowEvery = 5, [hashtable]$Env = @{}, [string]$Tag = 'm',
      [string]$Exe = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe')
$root = 'E:\GAMES\PainRecomp'; $work = "$root\work"
function Run-One($sc, $name) {
    $t, $c, $ch, $sol = $sc -split '/', 4
    if (-not $ch) { $ch = 'Jarvis' }
    if (-not $sol) { $sol = 'scene_PS3Solution/Solution.chl' }
    $e = @{ PERF = '1' }; foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
    & "$work\autorun760.ps1" -Theme $t -Challenge $c -Character $ch -Solution $sol -Name $name -Settle 12 -Keep -Press 0x4000,0x0000 -Env $e -Exe $Exe | Out-Null
    $out = "$work\auto760_$name"; $pad = "$out\pad.txt"; $err = "$out\run.err"
    $pid2 = [int](Get-Content "$work\live.pid" -ErrorAction SilentlyContinue)
    $started = Select-String -Path $err -Pattern '[coro] start' -SimpleMatch -Quiet
    $n0 = @(Select-String -Path $err -Pattern '\[PERF\]').Count
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $rng = New-Object Random ($name.GetHashCode())
    while ($sw.Elapsed.TotalSeconds -lt $Secs) {
        # aim first (d-pad LEFT 0x80 / RIGHT 0x20 / UP 0x10, held a random 0.2-1.2 s), then launch (X 0x4000)
        $aim = @(0x0080, 0x0020, 0x0010, 0x0080, 0x0020)[$rng.Next(5)]; $hold = 200 + $rng.Next(1000)
        # the runtime holds a mask for N pad polls (~1 a frame) and reads the file again only after them
        ('0x{0:X4} {1}' -f $aim, [int]($hold / 34)) | Set-Content -NoNewline $pad; Start-Sleep -Milliseconds ($hold + 150)
        '0x4000 12' | Set-Content -NoNewline $pad; Start-Sleep -Milliseconds 600
        '' | Set-Content -NoNewline $pad; Start-Sleep -Milliseconds ([math]::Max(500, [int](1000 * $ThrowEvery) - 600 - $hold))
    }
    Stop-Process -Id $pid2 -Force -ErrorAction SilentlyContinue
    Start-Sleep 1
    $perf = @(Select-String -Path $err -Pattern '\[PERF\] ([\d.]+) fps.*?(\d+)k verts' | Select-Object -Skip $n0 |
              ForEach-Object { [pscustomobject]@{ f = [double]$_.Matches[0].Groups[1].Value; v = [int]$_.Matches[0].Groups[2].Value } })
    $perf = @($perf | Select-Object -Skip 1)   # the first window can straddle the START press
    if (-not $started) { $verdict = 'NOLEVEL' }
    elseif (-not $perf.Count -or ($perf | Measure-Object v -Maximum).Maximum -eq 0) { $verdict = 'STALL' }
    else {
        $mean = ($perf | Measure-Object f -Average).Average; $low = @($perf | Where-Object { $_.f -lt 29 }).Count
        $verdict = if ($mean -lt 26) { 'SLOW' } elseif ($low) { 'DROPS' } else { 'OK' }
    }
    $s = if ($perf.Count) { $perf | Measure-Object f -Minimum -Average } else { $null }
    $vv = if ($perf.Count) { $perf | Measure-Object v -Minimum -Maximum } else { $null }
    $line = '{0,-7} {1,-48} min {2,5:N1} mean {3,5:N1} low {4,2}/{5,-3} verts {6}-{7}k  [{8}]' -f $verdict, $sc,
        $(if ($s) { $s.Minimum } else { 0 }), $(if ($s) { $s.Average } else { 0 }),
        @($perf | Where-Object { $_.f -lt 29 }).Count, $perf.Count,
        $(if ($vv) { $vv.Minimum } else { 0 }), $(if ($vv) { $vv.Maximum } else { 0 }), $name
    # PAIN_FI_STATS=1 (60 FPS runs): real frames that arrived late (> 37 ms) or went out without a midpoint
    $fis = @(Select-String -Path $err -Pattern '\[FI-S\] 300 real frames: (\d+) without.*?37-50:(\d+) >50 ms:(\d+)' |
             ForEach-Object { ,@([int]$_.Matches[0].Groups[1].Value, [int]$_.Matches[0].Groups[2].Value, [int]$_.Matches[0].Groups[3].Value) })
    $fis = @($fis | Where-Object { $_[0] -eq 0 })   # gameplay blocks only: every real frame got its midpoint
    if ($fis.Count) {
        $nm = ($fis | ForEach-Object { $_[0] } | Measure-Object -Sum).Sum; $late = ($fis | ForEach-Object { $_[1] + $_[2] } | Measure-Object -Sum).Sum
        $line += ' | 60fps in play: {0} late (> 37 ms) of {1}' -f $late, (300 * $fis.Count)
    }
    return @{ verdict = $verdict; line = $line }
}
$i = 0
foreach ($sc in $Scenarios) {
    $i++
    $r = Run-One $sc "mx_${Tag}_$i"
    if ($r.verdict -eq 'STALL' -or $r.verdict -eq 'NOLEVEL') { $r.line; $r = Run-One $sc "mx_${Tag}_${i}b" }
    $r.line; Add-Content "$work\matrix760.log" ("{0:yyyy-MM-dd HH:mm} {1}" -f (Get-Date), $r.line)
}
