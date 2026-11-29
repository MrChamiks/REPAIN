# crosshair.ps1 [-Interp 1] [-Launches 6] [-Name x] [-Env @{}] -- Area 51 free play: a window grab of the aiming view
# before the first launch and after each launch (X, then the character lands and the view comes back), to see when
# the aiming reticle disappears. Grabs: work\auto760_<Name>\aim<N>.png (half size).
param([int]$Interp = 1, [int]$Launches = 6, [string]$Name = 'xh', [hashtable]$Env = @{}, [int]$Gap = 10)
$work = 'E:\GAMES\PainRecomp\work'
$e = @{ REPAIN_SET_interp = "$Interp"; PS3_MUTE = '1' } + $Env
& "$work\autorun760.ps1" -Theme Area51 -Challenge FreePlay -Character Jarvis `
   -Solution '../../../../SoreSpots/Levels/SinglePlayer/FreeplayArea51/scene_PS3Solution/Solution.chl' `
   -Name $Name -Settle 8 -Keep -Press @(0x4000) -Env $e 2>$null | Out-Null
$name | Set-Content "$work\live.session"
Start-Sleep 6
& "$work\press760.ps1" -Wait 200 -Shot aim0 | Out-Null
$k = 0
for ($i = 1; $i -le $Launches; $i++) {
    & "$work\press760.ps1" 0x4000 12 -Wait 500 | Out-Null          # launch (or leave a screen)
    for ($t = 0; $t -lt $Gap; $t += 3) { $k++; & "$work\press760.ps1" -Wait 3000 -Shot ("g{0:D3}" -f $k) | Out-Null }
}
Stop-Process -Id (Get-Content "$work\live.pid") -Force -ErrorAction SilentlyContinue
"grabs in $work\auto760_$Name"
