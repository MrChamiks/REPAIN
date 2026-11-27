# shots760.ps1 -Scenarios 'Theme/Challenge/Character[/solution]', ... [-Env @{}] [-Tag s] [-Scale 2]
# For each scenario: autorun760 into the level, START, launch (X), then an RSX capture of 2 frames mid-flight
# (RSX_CAP); the first frame's backbuffer is written as work\shots760_<tag>\<i>_<theme>.png (downscaled by -Scale).
param([string[]]$Scenarios, [hashtable]$Env = @{}, [string]$Tag = 's', [int]$Scale = 2, [int]$FlightMs = 1500)
$root = 'E:\GAMES\PainRecomp'; $work = "$root\work"; $dst = "$work\shots760_$Tag"
New-Item -ItemType Directory -Force $dst | Out-Null
$i = 0
foreach ($sc in $Scenarios) {
    $i++
    $t, $c, $ch, $sol = $sc -split '/', 4
    if (-not $ch) { $ch = 'Jarvis' }
    if (-not $sol) { $sol = 'scene_PS3Solution/Solution.chl' }
    $n = "shot_${Tag}_$i"; $out = "$work\auto760_$n"
    $e = @{ RSX_CAP = 'go:2:1'; RSX_CAP_MINDRAWS = '1'; RSX_CAP_DIR = "$out\cap" }
    foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
    & "$work\autorun760.ps1" -Theme $t -Challenge $c -Character $ch -Solution $sol -Name $n -Settle 12 -Keep -Press 0x4000,0x0000 -Env $e | Out-Null
    New-Item -ItemType Directory -Force "$out\cap" | Out-Null
    '0x4000 12' | Set-Content -NoNewline "$out\pad.txt"; Start-Sleep -Milliseconds $FlightMs
    '' | Set-Content "$out\cap\cap.go"; Start-Sleep 6
    Stop-Process -Id (Get-Content "$work\live.pid") -Force -ErrorAction SilentlyContinue
    $bb = "$out\cap\frame_00\backbuffer.bmp"
    if (Test-Path $bb) {
        & "$root\tools\python\python.exe" -I "$work\bmp2png.py" $bb "$dst\${i}_$t.png" $Scale
        "$i $sc -> $dst\${i}_$t.png"
    } else { "$i $sc -> no capture" }
}
