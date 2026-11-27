# fiseqmany760.ps1 -Scenarios 'Theme/Challenge/Character', ... [-Count 16] [-FlightMs 1500] -- fiseq760 on several maps:
# for each, the 60 FPS presents mid-flight are kept as work\fiseq_<Theme>\pNNN_<mid|real>.png (half size) to look at.
param([string[]]$Scenarios, [int]$Count = 16, [int]$FlightMs = 1500, [hashtable]$Env = @{})
$work = 'E:\GAMES\PainRecomp\work'
foreach ($sc in $Scenarios) {
    $t, $c, $ch = $sc -split '/', 3
    if (-not $ch) { $ch = 'Jarvis' }
    & "$work\fiseq760.ps1" -Theme $t -Challenge $c -Character $ch -Count $Count -FlightMs $FlightMs -Env $Env | Out-Null
    $d = "$work\fiseq_$t"
    Get-ChildItem "$d\*.bmp" -ErrorAction SilentlyContinue | Remove-Item -Force -Confirm:$false   # keep the PNGs only
    '{0}: {1} mid, {2} real' -f $sc, @(Get-ChildItem "$d\*_mid.png").Count, @(Get-ChildItem "$d\*_real.png").Count
}
