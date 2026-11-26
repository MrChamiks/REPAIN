# bench_heavy.ps1 -Name x [-Runs 2] [-Env @{}] -- level-anchored traced runs that stay in the HEAVY standing
# view (a CROSS tap landing as the level appears fires the slingshot: verts drop from ~22M to 6-15M per
# 20 frames and the run measures Jarvis' flight). Retries up to 3x per wanted run; prints ft_frames for
# each kept run. A run counts as heavy when its 2nd-4th level PERF lines all exceed 20M verts.
param([string]$Name, [int]$Runs = 2, [hashtable]$Env = @{}, [int]$Tries = 6)
$P = 'E:\GAMES\PainRecomp\tools\python\python.exe'
$kept = 0
for ($t = 1; $t -le $Tries -and $kept -lt $Runs; $t++) {
    $n = "${Name}_$t"
    $e = @{} + $Env; $e.PS3_FTRACE = "L2:8:E:\GAMES\PainRecomp\work\bench_${n}_trace.txt"
    & E:\GAMES\PainRecomp\work\bench.ps1 -Seconds 14 -Name $n -Env $e 2>&1 | Out-Null
    $v = @(Select-String -Path "E:\GAMES\PainRecomp\work\bench_$n\run.err" -Pattern "PERF" | Where-Object { $_.Line -match '(\d{4,})k verts' } |
           Select-Object -Skip 1 -First 3 | ForEach-Object { [int]([regex]::Match($_.Line, '(\d+)k verts').Groups[1].Value) })
    $heavy = $v.Count -eq 3 -and ($v | Where-Object { $_ -lt 20000 }).Count -eq 0
    if (-not $heavy -or -not (Test-Path "E:\GAMES\PainRecomp\work\bench_${n}_trace.txt")) { "--- $n skipped (verts: $($v -join ' '))"; continue }
    $kept++
    "--- $n heavy (verts: $($v -join ' '))"
    & $P E:\GAMES\PainRecomp\work\ft_frames.py "E:\GAMES\PainRecomp\work\bench_${n}_trace.txt" | Select-Object -Last 2
}
