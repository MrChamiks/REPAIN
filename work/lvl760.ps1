# lvl760.ps1 [-Name x] [-Env @{}] [-Keep] -- 07.60 build: boot, title, main menu, Single player, Downtown,
# PAINdemonium, Jarvis, then "Continue" into the level (work\lvl760_<Name>\, screenshots s*.png).
# The timings are the ones that worked on 26 Oct (install already done, game\update760_install filled).
# -Nav: pad masks pressed on the theme select before choosing (0x10 up, 0x40 down, 0x80 left, 0x20 right),
# e.g. -Nav 0x40,0x40 picks the bottom-left theme.
param([string]$Name = 'last', [hashtable]$Env = @{}, [switch]$Keep, [int[]]$Nav = @())
$work = 'E:\GAMES\PainRecomp\work'; $out = "$work\lvl760_$Name"
Remove-Item $out -Recurse -Force -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force $out | Out-Null
$pad = "$out\pad.txt"; '' | Set-Content -NoNewline $pad
$vars = @{ PAD_FILE = $pad; PS3_VERBOSE = '0'; PS3_HDD1_ROOT = 'E:/GAMES/PainRecomp/work/hdd1' }
foreach ($k in $Env.Keys) { $vars[$k] = $Env[$k] }
foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $vars[$k]) }
$p = Start-Process -FilePath 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe' -ArgumentList '"E:\GAMES\PainRecomp\game\EBOOT_0760.ELF"' `
     -WorkingDirectory $work -RedirectStandardOutput "$out\run.out" -RedirectStandardError "$out\run.err" -PassThru -NoNewWindow
$p.Id | Set-Content "$work\live.pid"
function Press($m, $w = 4) { "$m 12" | Set-Content -NoNewline $pad; Start-Sleep $w }
function Shot($n) { & "$work\shot.ps1" "$out\$n.png" }
try {
    Start-Sleep 30; foreach ($i in 1..8) { Press 0x0008 }
    Press 0x0008 6; foreach ($i in 1..4) { Press 0x0008 5 }; Shot s1_menu
    # an unchanged pad file is no new press: release in between
    Press 0x4000 5; foreach ($m in $Nav) { Press ('0x{0:X4}' -f $m) 2; Press 0x0000 1 }; Shot s1b_theme
    foreach ($i in 1..2) { Press 0x4000 5 }; Shot s2_challenge
    Press 0x4000 8; Start-Sleep 25; Shot s3_character
    foreach ($i in 1..3) { Press 0x4000 5 }; Start-Sleep 30; Shot s4_loading
    Press 0x4000 10; Start-Sleep 10; Shot s5_level
    "level shots: $out"
} finally {
    foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $null) }
    if (-not $Keep -and -not $p.HasExited) { Stop-Process -Id $p.Id -Force }
}
