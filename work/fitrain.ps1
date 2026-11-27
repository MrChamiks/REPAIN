# fitrain.ps1 [-Name x] [-Count 24] [-Env @{}] -- 60 FPS (interp on), Downtown FreePlay start view WITHOUT launching (the elevated train
# on the right passes by): PAIN_FI_SEQ dumps the next -Count presents (mid / real, display order) into work\fitrain_<Name>\.
param([string]$Name = 'x', [int]$Count = 24, [hashtable]$Env = @{}, [string]$Theme = 'Downtown', [string]$Challenge = 'FreePlay')
$root = 'E:\GAMES\PainRecomp'; $work = "$root\work"; $dir = "$work\fitrain_$Name"
Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force $dir | Out-Null
$e = @{ REPAIN_SET_interp = '1'; REPAIN_SET_vsync = '1'; PAIN_FI_SEQ = "${dir}:$Count" }
foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
$n = "fitrain_$Name"
& "$work\autorun760.ps1" -Theme $Theme -Challenge $Challenge -Name $n -Settle 12 -Keep -Press 0x4000,0x0000,0x4000,0x0000 -Env $e | Out-Null
Start-Sleep 3
'' | Set-Content "$dir\go"; Start-Sleep 4
Stop-Process -Id (Get-Content "$work\live.pid") -Force -ErrorAction SilentlyContinue
Get-ChildItem $dir -Filter *.bmp | Sort-Object Name | ForEach-Object {
    & "$root\tools\python\python.exe" -I "$work\bmp2png.py" $_.FullName ([IO.Path]::ChangeExtension($_.FullName, '.png')) 1
    $_.Name }
