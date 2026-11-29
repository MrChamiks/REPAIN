# xh_bisect.ps1 -- which fragment program draws the Area 51 aiming reticle: bisect the blended programs of the reference
# aim frame (scratchpad blendfps.txt) by painting half of them magenta (PAIN_FP_EXPR + FP_TEX_FP) and reading the
# reticle's screen area of an RSX capture.
param([string]$List = 'C:\Users\delab\AppData\Local\Temp\claude\3c515764271446d6\b9b8c23f-0b6b-46b5-a36f-6a221292117e\scratchpad\blendfps.txt')
Add-Type -AssemblyName System.Drawing
function Run-Paint($name, $fps) {
    $env1 = ($fps | ForEach-Object { $_; $_.Substring(0, 7) + '0' }) -join ','
    & E:\GAMES\PainRecomp\work\autorun760.ps1 -Theme Area51 -Challenge FreePlay -Character Jarvis `
       -Solution '../../../../SoreSpots/Levels/SinglePlayer/FreeplayArea51/scene_PS3Solution/Solution.chl' `
       -Name $name -Settle 8 -Press @(0x4000, 0x0000, 0x4000) -Cap `
       -Env @{ REPAIN_SET_interp = '0'; PS3_MUTE = '1'; PAIN_FP_EXPR = 'float3(1,0,1)'; FP_TEX_FP = $env1 } 2>$null | Out-Null
    $d = "E:\GAMES\PainRecomp\work\auto760_$name\cap\frame_00"
    if (-not (Test-Path "$d\backbuffer.bmp")) { return -1 }
    # the reticle's green ring, tight box around it (2560x1440 capture): painted = its green is gone
    $b = [System.Drawing.Bitmap]::FromFile("$d\backbuffer.bmp"); $grn = 0
    for ($y = 620; $y -lt 780; $y += 2) { for ($x = 1180; $x -lt 1360; $x += 2) {
        $c = $b.GetPixel($x, $y); if ($c.G -gt 170 -and $c.R -gt 120 -and $c.B -lt 90 -and $c.G -gt $c.R) { $grn++ } } }
    $b.Dispose(); return $grn
}
$cand = @(Get-Content $List | Where-Object { $_ -and $_ -ne '02E6C801' })
$ref = Run-Paint 'xhb_ref' @('FFFFFFF1')   # nothing painted
"reference ring green: $ref"
$step = 0
while ($cand.Count -gt 1) {
    $step++; $half = [int][math]::Ceiling($cand.Count / 2)
    $a = $cand[0..($half - 1)]; $b2 = $cand[$half..($cand.Count - 1)]
    $m = Run-Paint ("xhb$step") $a
    "step ${step}: $($cand.Count) candidates, first half ($($a.Count)) ring green=$m (ref $ref)"
    if ($m -lt 0) { 'capture failed'; break }
    if ($m -lt $ref * 0.3) { $cand = $a } else { $cand = $b2 }
}
"reticle program: $($cand -join ',')"
