# fieval760.ps1 -Name x [-Env @{}] [-Seconds 20] [-Press ...] -- frame-interpolation quality on the 07.60 build:
# PAIN_FI_EVAL=1 synthesises the middle of (N-2, N) and compares it with the real N-1 (NOTES "Frame interpolation").
# Downtown FreePlay; the default presses fire Jarvis (fast camera, the hard case). Prints the mean of the [FI-EVAL]
# lines that follow the presses: interp / blend / repeat errors (/255) and interp/blend.
param([string]$Name = 'fieval', [string]$Theme = 'Downtown', [hashtable]$Env = @{}, [int]$Seconds = 20,
      [int[]]$Press = @(0x4000, 0x0000, 0x4000, 0x0000, 0x4000), [string]$Exe = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe')
$e = @{ PAIN_INTERP = '1'; PAIN_FI_EVAL = '1'; PERF = '1' }
foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
& E:\GAMES\PainRecomp\work\autorun760.ps1 -Theme $Theme -Challenge FreePlay -Name $Name -Settle 15 -Keep -Press $Press -Env $e -Exe $Exe | Out-Null
$err = "E:\GAMES\PainRecomp\work\auto760_$Name\run.err"
$skip = @(Select-String -Path $err -Pattern '\[FI-EVAL\]').Count   # before/while pressing
Start-Sleep $Seconds
$p = Get-Content E:\GAMES\PainRecomp\work\live.pid; Stop-Process -Id $p -Force -ErrorAction SilentlyContinue
Start-Sleep 1
$l = @(Select-String -Path $err -Pattern '\[FI-EVAL\]' | ForEach-Object Line | Select-Object -Skip $skip)
$l | Select-Object -Last 4
Select-String -Path $err -Pattern 'compile failed' | Select-Object -First 3 | ForEach-Object Line
if ($l.Count) {
    $v = $l | ForEach-Object { if ($_ -match 'interp ([\d.]+) \| blend ([\d.]+) \| repeat ([\d.]+)') { ,@([double]$matches[1], [double]$matches[2], [double]$matches[3]) } }
    $n = $v.Count; $a = ($v | ForEach-Object { $_[0] } | Measure-Object -Average).Average
    $b = ($v | ForEach-Object { $_[1] } | Measure-Object -Average).Average; $r = ($v | ForEach-Object { $_[2] } | Measure-Object -Average).Average
    '{0}: n={1} interp {2:N3} | blend {3:N3} | repeat {4:N3} | interp/blend {5:N3}' -f $Name, $n, $a, $b, $r, ($a / $b)
    $vb = @($l | ForEach-Object { if ($_ -match 'B interp ([\d.]+) \((\d+) frames\)' -and [int]$matches[2] -gt 0) { [double]$matches[1] } })
    if ($vb.Count) { 'B (PAIN_FI_EVAL_AB): interp {0:N3} over {1} windows' -f ($vb | Measure-Object -Average).Average, $vb.Count }
    # per window: A, B, blend (the A/B pair is the same frames)
    $l | ForEach-Object { if ($_ -match 'interp ([\d.]+) \| blend ([\d.]+) \| repeat ([\d.]+).*B interp ([\d.]+)') {
        '  A {0} B {3} blend {1} repeat {2}' -f $matches[1], $matches[2], $matches[3], $matches[4] } }
}
