# record_clips.ps1 -- the trailer's gameplay clips: one modes760 run per map at 60 FPS (2K internal, 720p video),
# launches aimed high, each recorded whole by REPAIN_RECORD into work\trailer\clip_<Theme>.mp4.
param([string[]]$Scenarios = @('Downtown/FreePlay/Jarvis', 'MovieLot/FreePlay2/KatoSan', 'AmusementPark/FreePlay2/Luchador',
      'Gym/FreePlay2/Elvira', 'Axe/FreePlay/Kenneth', 'SkiArea/FreePlay/Monster', 'Museum/FreePlay/AndyDick',
      'Area51/FreePlay/Sumo/../../../../SoreSpots/Levels/SinglePlayer/FreeplayArea51/scene_PS3Solution/Solution.chl'),
      [int]$Secs = 45)
$work = 'E:\GAMES\PainRecomp\work'
foreach ($sc in $Scenarios) {
    $theme = ($sc -split '/')[0]
    $out = "$work\trailer\clip_$theme.mp4"
    Remove-Item $out -ErrorAction SilentlyContinue
    & "$work\modes760.ps1" -Scenarios $sc -Fps 60 -Secs $Secs -ThrowEvery 7 -Tag "tr_$theme" -Env @{ REPAIN_RECORD = $out } 2>$null |
        Select-String 'fps' | ForEach-Object { $_.Line.Substring(0, [Math]::Min(120, $_.Line.Length)) }
    Start-Sleep 3
    if (Test-Path $out) { "$theme -> $out ($([int]((Get-Item $out).Length / 1MB)) MB)" } else { "$theme -> no video" }
}
