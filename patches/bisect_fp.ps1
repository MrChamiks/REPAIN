# Bisect which colour-pass fragment program makes the flying character transparent.
# Each step forces alpha=1 for a subset of programs (PAIN_FP_ALPHA1=lo-hi) and counts
# pixels of the colour pass clear colour (142,119,127) in a mid-flight capture.
param([string]$List = 'E:\GAMES\PainRecomp\work\colour_fps.txt')
$fps = Get-Content $List | Where-Object { $_ } | Sort-Object { [Convert]::ToUInt32($_.Substring(2), 16) }
Add-Type -AssemblyName System.Drawing
function PinkCount($bmp) {
    if (-not (Test-Path $bmp)) { return -1 }
    $b = [Drawing.Bitmap]::FromFile($bmp); $n = 0
    for ($y = 0; $y -lt 720; $y += 2) { for ($x = 0; $x -lt 1280; $x += 2) {
        $c = $b.GetPixel($x, $y); if ($c.R -eq 142 -and $c.G -eq 119 -and $c.B -eq 127) { $n++ } } }
    $b.Dispose(); return $n
}
function Trial($lo, $hi, $tag) {
    $r = & E:\GAMES\PainRecomp\work\bench.ps1 -Seconds 1 -Name "bis_$tag" -Env @{PAIN_FP_ALPHA1 = "$lo-$hi"} `
           -Actions @('sleep:3000','press:0x4000:12','sleep:2500','cap')
    return PinkCount "E:\GAMES\PainRecomp\work\bench_bis_$tag\cap\frame_00\backbuffer.bmp"
}
$a = 0; $z = $fps.Count - 1; $step = 0
while ($a -lt $z) {
    $m = [int][Math]::Floor(($a + $z) / 2)
    $n = Trial $fps[$a] $fps[$m] $step
    "step $step : [$($fps[$a]) .. $($fps[$m])] ($($m - $a + 1) programs) -> pink=$n"
    if ($n -lt 0) { "no capture, retry"; continue }
    if ($n -lt 50) { $z = $m } else { $a = $m + 1 }
    $step++
}
"culprit: $($fps[$a])"
