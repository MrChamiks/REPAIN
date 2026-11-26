# ab760.ps1 -Configs @{name=@{VAR='v'}} [-Rounds 1] -- interleaved A/B on the 07.60 Downtown standing start view.
# Per run: ft_frames (missed / total), heavy-frame mean (ft_heavy_sites) and the PERF vertex counts (scene check).
param([hashtable]$Configs, [int]$Rounds = 1)
foreach ($r in 1..$Rounds) { foreach ($k in ($Configs.Keys | Sort-Object)) {
    $n = "ab_${k}_$r"; $tr = "E:\GAMES\PainRecomp\work\auto760_${n}_trace.txt"
    $e = @{ PS3_FTRACE = "L2:8:$tr"; PERF = '1' }; $x = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe'   # EXE=<path> in a config: another build
    foreach ($v in $Configs[$k].Keys) { if ($v -eq 'EXE') { $x = $Configs[$k][$v] } else { $e[$v] = $Configs[$k][$v] } }
    & E:\GAMES\PainRecomp\work\autorun760.ps1 -Theme Downtown -Challenge FreePlay -Name $n -Settle 15 -Keep -Press 0x4000,0x0000,0x4000 -Env $e -Exe $x | Out-Null
    Start-Sleep 14; Stop-Process -Id (Get-Content E:\GAMES\PainRecomp\work\live.pid) -Force -ErrorAction SilentlyContinue   # its own instance only
    if (-not (Test-Path $tr)) { "${k}#${r}: no trace"; continue }
    $f = & E:\GAMES\PainRecomp\tools\python\python.exe E:\GAMES\PainRecomp\work\ft_frames.py $tr | Select-Object -Last 1
    $h = & E:\GAMES\PainRecomp\tools\python\python.exe E:\GAMES\PainRecomp\work\ft_heavy_sites.py $tr
    $v = Select-String -Path "E:\GAMES\PainRecomp\work\auto760_$n\run.err" -Pattern '(\d+)k verts' | Select-Object -Last 4 | ForEach-Object { [int]([int]$_.Matches[0].Groups[1].Value / 1000) }
    "${k}#${r}: $($f -replace 'frames > 34 ms \(missed 30 FPS\): ','missed ') | $($h[0]) | $(($h | Select-Object -Skip 1 -First 2) -join ';') | verts $($v -join ',')"
} }
