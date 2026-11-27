# modes760.ps1 -Scenarios '[MP:]Theme/Challenge[/Character[/solution]]', ... [-Fps 30,60] [-Secs 40] [-Tag x] [-Env @{}]
# Every game mode in 30 and in 60 FPS at 2K (res_scale 2): autorun760 into the level (MP: two players, -Mode
# MultiPlayer with Character2 = Kenneth), then launches aimed HIGH (d-pad UP held 1-1.6 s, a little left or right,
# X) every -ThrowEvery s for -Secs, PERF and PAIN_FI_STATS on. Verdict on the play only -- the first 4 PERF windows
# after the level script started (the level's first frames, the "press X" screen) are reported apart as "start":
#   OK      every play window >= 29 FPS and no real frame later than 50 ms after the previous one
#   DROPS   a play window < 29 or a frame later than 50 ms ([FI-LATE] lines: what came with it)
#   SLOW    play mean < 26     STALL no 3D drawn     NOLEVEL the level script never started (retried once)
# One line per run; work\modes760.log keeps them.
param([string[]]$Scenarios, [int[]]$Fps = @(30, 60), [int]$Secs = 40, [int]$ThrowEvery = 6, [hashtable]$Env = @{},
      [string]$Tag = 'md', [string]$Exe = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe')
$root = 'E:\GAMES\PainRecomp'; $work = "$root\work"
function Run-One($sc, $fps, $name) {
    $mode = 'SinglePlayer'; $c2 = ''
    if ($sc.StartsWith('MP:')) { $mode = 'MultiPlayer'; $c2 = 'Kenneth'; $sc = $sc.Substring(3) }
    $t, $c, $ch, $sol = $sc -split '/', 4
    if (-not $ch) { $ch = 'Jarvis' }
    if (-not $sol) { $sol = 'scene_PS3Solution/Solution.chl' }
    $e = @{ PERF = '1'; PAIN_FI_STATS = '1'; REPAIN_SET_res_scale = '2'; REPAIN_SET_vsync = '1';
            REPAIN_SET_interp = $(if ($fps -eq 60) { '1' } else { '0' }) }
    foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
    & "$work\autorun760.ps1" -Theme $t -Challenge $c -Character $ch -Character2 $c2 -Mode $mode -Solution $sol -Name $name `
        -Settle 10 -Keep -Press 0x4000,0x0000 -Env $e -Exe $Exe | Out-Null
    $out = "$work\auto760_$name"; $pad = "$out\pad.txt"; $err = "$out\run.err"
    $pid2 = [int](Get-Content "$work\live.pid" -ErrorAction SilentlyContinue)
    $started = Select-String -Path $err -Pattern '[coro] start' -SimpleMatch -Quiet
    $l0 = @(Get-Content $err).Count
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $rng = New-Object Random ($name.GetHashCode())
    while ($sw.Elapsed.TotalSeconds -lt $Secs) {
        $up = 1000 + $rng.Next(600)                     # aim high: a long, heavy flight
        ('0x0010 {0}' -f [int]($up / 34)) | Set-Content -NoNewline $pad; Start-Sleep -Milliseconds ($up + 150)
        $side = $rng.Next(300); $dir = @(0x0080, 0x0020)[$rng.Next(2)]
        if ($side -gt 60) { ('0x{0:X4} {1}' -f $dir, [int]($side / 34)) | Set-Content -NoNewline $pad; Start-Sleep -Milliseconds ($side + 150) }
        '0x4000 12' | Set-Content -NoNewline $pad; Start-Sleep -Milliseconds 600
        '' | Set-Content -NoNewline $pad
        Start-Sleep -Milliseconds ([math]::Max(500, [int](1000 * $ThrowEvery) - 900 - $up - $side))
    }
    Stop-Process -Id $pid2 -Force -ErrorAction SilentlyContinue
    Start-Sleep 1
    $lines = @(Get-Content $err | Select-Object -Skip $l0)
    $win = @(); $late = @(); $nwin = 0
    foreach ($ln in $lines) {
        if ($ln -match '\[PERF\] ([\d.]+) fps.*?(\d+)k verts') {
            $win += [pscustomobject]@{ f = [double]$Matches[1]; v = [int]$Matches[2] }; $nwin++
        } elseif ($nwin -ge 4 -and $ln -match '\[FI-LATE\] ([\d.]+) ms.*?: (\d+) draws, (\d+) new PSOs, textures (\d+) new') {
            if ([double]$Matches[1] -gt 50) { $late += ('{0:N0}ms/{1}pso/{2}tex' -f [double]$Matches[1], $Matches[3], $Matches[4]) }
        }
    }
    $startw = @($win | Select-Object -First 4); $play = @($win | Select-Object -Skip 4)
    if (-not $started) { $verdict = 'NOLEVEL' }
    elseif (-not $play.Count -or ($win | Measure-Object v -Maximum).Maximum -eq 0) { $verdict = 'STALL' }
    else {
        $mean = ($play | Measure-Object f -Average).Average; $low = @($play | Where-Object { $_.f -lt 29 }).Count
        $verdict = if ($mean -lt 26) { 'SLOW' } elseif ($low -or $late.Count) { 'DROPS' } else { 'OK' }
    }
    $s = if ($play.Count) { $play | Measure-Object f -Minimum -Average } else { $null }
    $st = if ($startw.Count) { ($startw | Measure-Object f -Minimum).Minimum } else { 0 }
    $vv = if ($play.Count) { ($play | Measure-Object v -Maximum).Maximum } else { 0 }
    $line = '{0,-7} {1}fps {2,-40} play min {3,5:N1} mean {4,5:N1} low {5}/{6} | >50ms: {7} {8} | start min {9:N1} | max {10}k verts [{11}]' -f `
        $verdict, $fps, ($(if ($mode -eq 'MultiPlayer') { 'MP:' } else { '' }) + $sc), $(if ($s) { $s.Minimum } else { 0 }),
        $(if ($s) { $s.Average } else { 0 }), @($play | Where-Object { $_.f -lt 29 }).Count, $play.Count, $late.Count,
        ($late -join ' '), $st, $vv, $name
    return @{ verdict = $verdict; line = $line }
}
$i = 0
foreach ($sc in $Scenarios) {
    foreach ($f in $Fps) {
        $i++
        $r = Run-One $sc $f "md_${Tag}_$i"
        if ($r.verdict -eq 'STALL' -or $r.verdict -eq 'NOLEVEL') { $r.line; $r = Run-One $sc $f "md_${Tag}_${i}b" }
        $r.line; Add-Content "$work\modes760.log" ("{0:yyyy-MM-dd HH:mm} {1}" -f (Get-Date), $r.line)
    }
}
