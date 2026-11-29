# newprofile.ps1 -- a new player's first session and second launch, with saves in an empty folder (worktest\gamedata):
# boot -> online user agreement (scroll down, Accept) -> title (START) -> news screens (X) -> tutorial -> pause -> Quit
# (the FIRST save) -> kill; then a second launch must LOAD that save. Prints the save lines and the files.
$wt = 'E:\GAMES\PainRecomp\worktest'; $work = 'E:\GAMES\PainRecomp\work'
Remove-Item $wt -Recurse -Force -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force "$wt\gamedata" | Out-Null
$env1 = @{ PS3_GAMEDATA_ROOT = 'E:/GAMES/PainRecomp/worktest/gamedata'; PS3_HDD1_ROOT = 'E:/GAMES/PainRecomp/worktest/hdd1'; PS3_MUTE = '1' }
function Wait-Log($file, $pat, $secs, $press) {
    for ($i = 0; $i -lt $secs; $i++) {
        if (Select-String -Path $file -Pattern $pat -Quiet -ErrorAction SilentlyContinue) { return $true }
        if ($press -and $i % 3 -eq 0) { "$press 12" | Set-Content -NoNewline "$work\auto760_np1\pad.txt" }
        Start-Sleep 1 }
    return $false
}
& "$work\menu760.ps1" -Name np1 -Env $env1 | Out-Null
$o = "$work\auto760_np1\run.out"
$null = Wait-Log $o 'stat callback returned error -4' 90 $null      # no save yet: the agreement screen comes up
Start-Sleep 6
foreach ($k in 1..12) { & "$work\press760.ps1" 0x0040 60 -Wait 2200 | Out-Null }   # scroll the agreement down
& "$work\press760.ps1" 0x4000 -Wait 4000 | Out-Null                               # Accept
& "$work\press760.ps1" 0x0008 20 -Wait 6000 | Out-Null                            # title: START
foreach ($k in 1..4) { & "$work\press760.ps1" 0x4000 -Wait 4000 | Out-Null }      # news screens -> tutorial
& "$work\press760.ps1" 0x0008 -Wait 3000 | Out-Null                               # pause
foreach ($k in 1..5) { & "$work\press760.ps1" 0x0040 4 -Wait 700 | Out-Null }    # down to Quit
& "$work\press760.ps1" 0x4000 -Wait 10000 | Out-Null                              # Quit -> autosave
$saved = Wait-Log $o 'SAVE complete' 20 $null
Stop-Process -Id (Get-Content "$work\live.pid") -Force -ErrorAction SilentlyContinue; Start-Sleep 3
"first session: SAVE complete = $saved"
Select-String -Path $o -Pattern '\[cellSaveData\] (SAVE|file op|swap)' | ForEach-Object { '  ' + $_.Line.Substring(0, [Math]::Min(150, $_.Line.Length)) }
Get-ChildItem -Recurse -File "$wt\gamedata" | ForEach-Object { '  file: ' + $_.FullName.Substring($wt.Length) + ' ' + $_.Length }
# second launch
& "$work\menu760.ps1" -Name np2 -Env $env1 | Out-Null
$o2 = "$work\auto760_np2\run.out"
$loaded = $false
for ($i = 0; $i -lt 90; $i++) {
    if (Select-String -Path $o2 -Pattern 'LOAD complete' -SimpleMatch -Quiet -ErrorAction SilentlyContinue) { $loaded = $true; break }
    if (Select-String -Path $o2 -Pattern 'stat callback returned error' -SimpleMatch -Quiet -ErrorAction SilentlyContinue) { break }
    if ($i % 3 -eq 0) { '0x0008 12' | Set-Content -NoNewline "$work\auto760_np2\pad.txt" }
    Start-Sleep 1 }
Stop-Process -Id (Get-Content "$work\live.pid") -Force -ErrorAction SilentlyContinue
"second launch: LOAD complete = $loaded"
Select-String -Path $o2 -Pattern '\[cellSaveData\] (LOAD|stat callback)|SYS-DATA is not' | ForEach-Object { '  ' + $_.Line.Substring(0, [Math]::Min(150, $_.Line.Length)) }
