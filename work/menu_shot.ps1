# menu_shot.ps1 [-Name x] [-Env @{}] [-Cap] -- boot through the title screen to the MAIN MENU, wait, take a
# screenshot (work\menu_<Name>\shot.png) and, with -Cap, an rsxcap of the next 2 frames (work\menu_<Name>\cap).
# The game is killed afterwards unless -Keep.
# -Ver 0760: the 07.60 title-update build (port\build760, game\EBOOT_0760.ELF).
param([string]$Name = 'last', [hashtable]$Env = @{}, [switch]$Cap, [switch]$Keep, [int]$Settle = 8, [string]$Ver = '0343')
$work = 'E:\GAMES\PainRecomp\work'; $out = "$work\menu_$Name"
Remove-Item $out -Recurse -Force -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force $out | Out-Null
$log = "$out\run.err"; $sout = "$out\run.out"; $pad = "$out\pad.txt"; '' | Set-Content -NoNewline $pad
$vars = @{ PAD_FILE = $pad; PS3_VERBOSE = '0'; PS3_HDD1_ROOT = 'E:/GAMES/PainRecomp/work/hdd1' }
if ($Cap) { $vars.RSX_CAP = 'go:2:1'; $vars.RSX_CAP_MINDRAWS = '1'; $vars.RSX_CAP_DIR = "$out\cap"; New-Item -ItemType Directory -Force "$out\cap" | Out-Null }
foreach ($k in $Env.Keys) { $vars[$k] = $Env[$k] }
foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $vars[$k]) }
Remove-Item -Force 'E:\GAMES\PainRecomp\game\disc\PS3_GAME\USRDIR\autorun.txt' -ErrorAction SilentlyContinue
if ($Ver -eq '0760') { $exe = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe'; $eboot = 'E:\GAMES\PainRecomp\game\EBOOT_0760.ELF' }
else { $exe = 'E:\GAMES\PainRecomp\port\build\PainRecomp.exe'; $eboot = 'E:\GAMES\PainRecomp\game\disc\PS3_GAME\USRDIR\EBOOT.elf' }
$p = Start-Process -FilePath $exe -ArgumentList "`"$eboot`"" `
     -WorkingDirectory $work -RedirectStandardOutput $sout -RedirectStandardError $log -PassThru -NoNewWindow
$p.Id | Set-Content "$work\live.pid"   # postkey.ps1 targets this instance
function Press($mask, $polls = 6) { "$mask $polls" | Set-Content -NoNewline $pad }
try {
    $ok = $false
    for ($i = 0; $i -lt 120 -and -not $p.HasExited; $i++) {
        if (Select-String -Path $sout -Pattern 'LOAD complete' -SimpleMatch -Quiet -ErrorAction SilentlyContinue) { $ok = $true; break }
        if ($i % 3 -eq 0) { Press 0x0008 12 }
        Start-Sleep 1
    }
    if (-not $ok) { 'FAILED: main menu never reached'; return }
    # The title screen can still be up after the save loaded: a few spaced STARTs (harmless on the menu).
    foreach ($i in 1..3) { Start-Sleep 4; Press 0x0008 12 }
    Start-Sleep $Settle
    & "$work\shot.ps1" "$out\shot.png"
    if ($Cap) { '' | Set-Content "$out\cap\cap.go"; Start-Sleep 4 }
    "menu shot: $out\shot.png"
} finally {
    foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $null) }
    if (-not $Keep -and -not $p.HasExited) { Stop-Process -Id $p.Id -Force }
}
