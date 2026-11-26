# boot_stress.ps1 [-Ver 0760|0343] [-Runs n] [-Secs s] -- boot the game n times, pressing START every 3 s, and
# report each run's window title after s seconds (draws per frame tell whether the front end came up).
# Logs in work\stress_<i>\. Catches the intermittent "renderer never starts" boot (1 draw/frame forever).
param([string]$Ver = '0760', [int]$Runs = 6, [int]$Secs = 50, [hashtable]$Env = @{})
$work = 'E:\GAMES\PainRecomp\work'
if ($Ver -eq '0760') { $exe = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe'; $eboot = 'E:\GAMES\PainRecomp\game\EBOOT_0760.ELF' }
else { $exe = 'E:\GAMES\PainRecomp\port\build\PainRecomp.exe'; $eboot = 'E:\GAMES\PainRecomp\game\disc\PS3_GAME\USRDIR\EBOOT.elf' }
foreach ($i in 1..$Runs) {
    $out = "$work\stress_$i"; Remove-Item $out -Recurse -Force -ErrorAction SilentlyContinue
    New-Item -ItemType Directory -Force $out | Out-Null
    $pad = "$out\pad.txt"; '' | Set-Content -NoNewline $pad
    $vars = @{ PAD_FILE = $pad; PS3_VERBOSE = '0'; PS3_HDD1_ROOT = 'E:/GAMES/PainRecomp/work/hdd1' }
    foreach ($k in $Env.Keys) { $vars[$k] = $Env[$k] -replace '\{out\}', $out }   # {out} = this run's dir
    foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $vars[$k]) }
    $p = Start-Process -FilePath $exe -ArgumentList "`"$eboot`"" -WorkingDirectory $work `
         -RedirectStandardOutput "$out\run.out" -RedirectStandardError "$out\run.err" -PassThru -NoNewWindow
    $p.Id | Set-Content "$work\live.pid"
    for ($t = 0; $t -lt $Secs; $t += 3) { Start-Sleep 3; if ($t -gt 20) { '0x0008 12' | Set-Content -NoNewline $pad } }
    $p.Refresh(); $title = $p.MainWindowTitle
    # stuck boot (1 draw/frame): take an RSX capture of the next frames when RSX_CAP=go:... is set
    if ($title -match 'draws: 1 ' -and $vars.RSX_CAP) { New-Item -ItemType Directory -Force $vars.RSX_CAP_DIR | Out-Null
        '' | Set-Content "$($vars.RSX_CAP_DIR)\cap.go"; Start-Sleep 5 }
    foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $null) }
    if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }
    "run $i : $title"
}
