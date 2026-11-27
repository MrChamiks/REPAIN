# fiseq760.ps1 -Theme Downtown [-Character Jarvis] [-Count 12] [-FlightMs 1200] [-Env @{}] -- 60 FPS interpolation on,
# START, launch, then PAIN_FI_SEQ dumps the next -Count presents (mid / real / solo, in display order) mid-flight
# into work\fiseq_<Theme>\pNNN_<kind>.bmp; each is also written as a half-size PNG beside it.
param([string]$Theme = 'Downtown', [string]$Challenge = 'FreePlay', [string]$Character = 'Jarvis',
      [string]$Solution = 'scene_PS3Solution/Solution.chl', [int]$Count = 12, [int]$FlightMs = 1200, [hashtable]$Env = @{})
$root = 'E:\GAMES\PainRecomp'; $work = "$root\work"; $dir = "$work\fiseq_$Theme"
Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force $dir | Out-Null
$e = @{ REPAIN_SET_interp = '1'; REPAIN_SET_vsync = '1'; PAIN_FI_SEQ = "${dir}:$Count" }
foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
$n = "fiseq_$Theme"
& "$work\autorun760.ps1" -Theme $Theme -Challenge $Challenge -Character $Character -Solution $Solution -Name $n -Settle 12 -Keep -Press 0x4000,0x0000,0x4000,0x0000 -Env $e | Out-Null
'0x4000 12' | Set-Content -NoNewline "$work\auto760_$n\pad.txt"; Start-Sleep -Milliseconds $FlightMs
'' | Set-Content "$dir\go"; Start-Sleep 4
Stop-Process -Id (Get-Content "$work\live.pid") -Force -ErrorAction SilentlyContinue
Get-ChildItem $dir -Filter *.bmp | Sort-Object Name | ForEach-Object {
    & "$root\tools\python\python.exe" -I "$work\bmp2png.py" $_.FullName ([IO.Path]::ChangeExtension($_.FullName, '.png')) 2
    $_.Name }
