# shot_at_level.ps1 <name> <delay s> [env hashtable as k=v;k=v] -- run bench (autorun) and take a
# screen shot <delay> seconds after "level on screen" (diagnostics: which scene a trace window covers).
param([string]$Name, [int]$Delay = 4, [string]$EnvSpec = '')
$envh = @{}
foreach ($kv in ($EnvSpec -split ';')) { if ($kv -match '^(\w+)=(.*)$') { $envh[$Matches[1]] = $Matches[2] } }
$job = Start-Job -ArgumentList $Name, $envh { param($n, $e) & E:\GAMES\PainRecomp\work\bench.ps1 -Seconds 12 -Name $n -Env $e 2>&1 | Out-String }
$log = "E:\GAMES\PainRecomp\work\bench_$Name\run.err"
$t0 = Get-Date
while (((Get-Date) - $t0).TotalSeconds -lt 120) {
    Start-Sleep -Milliseconds 250
    if ((Test-Path $log) -and (Select-String -Path $log -Pattern '[mark] level frame' -SimpleMatch -Quiet)) { break }
}
Start-Sleep $Delay
& E:\GAMES\PainRecomp\work\shot.ps1 "E:\GAMES\PainRecomp\work\shot_$Name.png"
Receive-Job $job -Wait | Out-Null
"shot_$Name.png"
