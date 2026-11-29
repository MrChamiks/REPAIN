# crosshair_move.ps1 [-Name x] [-Interp 1] -- Area 51 free play: aim around with the d-pad (held), grab each aim,
# launch, come back, repeat: does the reticle survive moving the aim after a few launches?
param([string]$Name = 'xhm', [int]$Interp = 1, [int]$Rounds = 4, [switch]$Cap, [hashtable]$Env = @{})
$work = 'E:\GAMES\PainRecomp\work'
& "$work\autorun760.ps1" -Theme Area51 -Challenge FreePlay -Character Jarvis `
   -Solution '../../../../SoreSpots/Levels/SinglePlayer/FreeplayArea51/scene_PS3Solution/Solution.chl' `
   -Name $Name -Settle 8 -Keep -Press @(0x4000) -Env $(@{} + $Env + $(if ($Cap) { @{ REPAIN_SET_interp = "$Interp"; PS3_MUTE = '1'; RSX_CAP = 'go:1'; RSX_CAP_MINDRAWS = '1'; RSX_CAP_DIR = "$work\auto760_$Name\cap" } } else { @{ REPAIN_SET_interp = "$Interp"; PS3_MUTE = '1' } })) 2>$null | Out-Null
$Name | Set-Content "$work\live.session"
Start-Sleep 8
$k = 0
$dirs = @(0x0010, 0x0080, 0x0020, 0x0040)   # up, left, right, down
for ($r = 1; $r -le $Rounds; $r++) {
    foreach ($d in $dirs) {
        & "$work\press760.ps1" $d 40 -Wait 1800 | Out-Null                    # hold a direction ~1.5 s
        & "$work\press760.ps1" 0x0000 2 -Wait 400 | Out-Null
        $k++; & "$work\press760.ps1" -Wait 200 -Shot ("m{0:D3}" -f $k) | Out-Null
        if ($Cap) { '' | Set-Content "$work\auto760_$Name\cap\cap.go"; Start-Sleep 2 }   # RSX capture n = k-1
    }
    & "$work\press760.ps1" 0x4000 12 -Wait 22000 | Out-Null                   # launch, land, back to aiming
}
Stop-Process -Id (Get-Content "$work\live.pid") -Force -ErrorAction SilentlyContinue
"grabs in $work\auto760_$Name"
