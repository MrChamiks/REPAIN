# fi_eval.ps1 -Name x [-Params "r16,w16,r8,w8,r4,w4,pen16,len16,pen8,pen4,selbias"] [-Fly] [-Scale 1]
# Frame-interpolation quality on real frames: PAIN_FI_EVAL=1 synthesises the middle of (N-2, N) and compares it
# with the real N-1 (see NOTES "Frame interpolation"). -Fly fires the slingshot first (fast camera, the hard case).
# Prints the [FI-EVAL] lines and their mean: interp / blend / repeat errors (/255) and interp/blend.
param([string]$Name = 'fieval', [string]$Params = '', [switch]$Fly, [int]$Scale = 1, [int]$Seconds = 12)
$e = @{ PAIN_INTERP = '1'; PAIN_FI_EVAL = '1'; PAIN_RES_SCALE = "$Scale" }
if ($Params) { $e.PAIN_FI_P = $Params }
$act = @(); if ($Fly) { $act = @('press:0x4000:6') }
& E:\GAMES\PainRecomp\work\bench.ps1 -Seconds $Seconds -Name $Name -Env $e -Actions $act 2>&1 | Select-String -Pattern 'FAILED' | ForEach-Object Line
$l = @(Select-String -Path "E:\GAMES\PainRecomp\work\bench_$Name\run.err" -Pattern '\[FI-EVAL\]' | ForEach-Object Line)
$l | Select-Object -Last 6
if ($l.Count) {
    $v = $l | ForEach-Object { if ($_ -match 'interp ([\d.]+) \| blend ([\d.]+) \| repeat ([\d.]+)') { ,@([double]$matches[1], [double]$matches[2], [double]$matches[3]) } }
    $n = $v.Count; $a = ($v | ForEach-Object { $_[0] } | Measure-Object -Average).Average
    $b = ($v | ForEach-Object { $_[1] } | Measure-Object -Average).Average; $r = ($v | ForEach-Object { $_[2] } | Measure-Object -Average).Average
    '{0}: n={1} interp {2:N3} | blend {3:N3} | repeat {4:N3} | interp/blend {5:N3}' -f $Name, $n, $a, $b, $r, ($a / $b)
}
