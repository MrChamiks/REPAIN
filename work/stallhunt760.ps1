# stallhunt760.ps1 [-Tries 8] [-Env @{}] [-Theme Downtown] -- boots the 07.60 build into a level until one run shows
# the renderer stall (PERF windows with 0k vertices and < 200 texture calls after the level script started), keeping every run's log in
# work\auto760_stall_<i>. Prints one line per run.
param([int]$Tries = 8, [hashtable]$Env = @{}, [string]$Theme = 'Downtown', [switch]$All)
$root = 'E:\GAMES\PainRecomp'
for ($i = 1; $i -le $Tries; $i++) {
    $n = "stall_$i"; $e = @{ PERF = '1' }; foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
    & "$root\work\autorun760.ps1" -Theme $Theme -Challenge FreePlay -Name $n -Settle 15 -Keep -Press 0x4000,0x0000,0x4000 -Env $e | Out-Null
    Start-Sleep 6
    Stop-Process -Id (Get-Content "$root\work\live.pid") -Force -ErrorAction SilentlyContinue
    $p = @(Select-String -Path "$root\work\auto760_$n\run.err" -Pattern '\[PERF\] ([\d.]+) fps \| tex [^(]*\(\d+%, (\d+) calls\).*?(\d+)k verts' | Select-Object -Last 3 |
           ForEach-Object { '{0}/{1}t/{2}k' -f $_.Matches[0].Groups[1].Value, $_.Matches[0].Groups[2].Value, $_.Matches[0].Groups[3].Value })
    # the renderer stall: no vertices and almost no texture calls (~20 per 20 frames) -- not a 2D screen (~200 a frame)
    $stall = ($p | Where-Object { $_ -match '/(\d+)t/0k$' -and [int]$Matches[1] -lt 200 }).Count -eq $p.Count -and $p.Count
    '{0}: {1} {2}' -f $n, ($p -join ' '), $(if ($stall) { 'STALL' } else { '' })
    if ($stall -and -not $All) { break }
}
