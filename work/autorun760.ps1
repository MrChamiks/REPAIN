# autorun760.ps1 -Theme Axe -Challenge FreePlay [-Name x] [-Env @{}] [-Cap] [-Keep] -- 07.60 build straight into a
# level through the game's dev autorun (game\update760_install\autorun.txt, read through PS3_BDVD_WRITES), wait
# for the level script, screenshot the START view (work\auto760_<Name>\shot.png) and, with -Cap, RSX-capture it.
param([string]$Theme = 'Axe', [string]$Challenge = 'FreePlay', [string]$Name = 'last', [hashtable]$Env = @{},
      [switch]$Cap, [switch]$Keep, [switch]$Shot, [int]$Settle = 25, [int[]]$Press = @(), [string]$Exe = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe',
      [string]$Character = 'Jarvis', [string]$Solution = 'scene_PS3Solution/Solution.chl',
      [string]$Mode = 'SinglePlayer', [string]$Character2 = '')
# -Mode MultiPlayer -Character2 <c>: a two-player level (the autorun's Character2= key; the game then reads the
# challenge's MPData)
# -Solution: the level's file under its challenge folder (Area51 has only scene_PS3Data/levelData.chl)
# -Character: the autorun's Character= key (the game loads Art/Characters/Models/<c>/<c>_PS3Data/<c>)
# -Press: pad masks sent (4 s apart) once the level script runs, before the screenshot (0x4000 = X)
$work = 'E:\GAMES\PainRecomp\work'; $out = "$work\auto760_$Name"
Remove-Item $out -Recurse -Force -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force "$out\cap" | Out-Null
$ar = 'E:\GAMES\PainRecomp\game\update760_install\autorun.txt'
$c2 = if ($Character2) { "Character2= $Character2`r`n" } else { '' }
"Theme= $Theme`r`nChallenge= $Challenge`r`nSolution= Themes/$Theme/Levels/$Mode/$Challenge/$Solution`r`nCharacter= $Character`r`n$c2" |
    Set-Content -NoNewline -Encoding ascii $ar
$pad = "$out\pad.txt"; '' | Set-Content -NoNewline $pad
# test windows open on the other monitor without taking the focus (the user may be playing on the main one)
$vars = @{ PAD_FILE = $pad; PS3_VERBOSE = '0'; PS3_HDD1_ROOT = 'E:/GAMES/PainRecomp/work/hdd1';
           PAIN_WINDOW_MONITOR = 'other'; PAIN_WINDOW_NOACTIVATE = '1'; REPAIN_SET_vsync = '0' }
if ($Cap) { $vars.RSX_CAP = 'go:2:1'; $vars.RSX_CAP_MINDRAWS = '1'; $vars.RSX_CAP_DIR = "$out\cap" }
foreach ($k in $Env.Keys) { $vars[$k] = $Env[$k] }
foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $vars[$k]) }
$p = Start-Process -FilePath $Exe -ArgumentList '"E:\GAMES\PainRecomp\game\EBOOT_0760.ELF"' `
     -WorkingDirectory $work -RedirectStandardOutput "$out\run.out" -RedirectStandardError "$out\run.err" -PassThru -NoNewWindow
$p.Id | Set-Content "$work\live.pid"
try {
    # any level script (Theme__SinglePlayer__X, Theme__MultiPlayer__X, ...): the module the game picks is its business
    $key = '\[pain-prx\] \w+__\w+__\w+ module_start'
    for ($i = 0; $i -lt 40; $i++) { Start-Sleep 5; if (Select-String -Path "$out\run.err" -Pattern $key -Quiet) { break } }
    Start-Sleep $Settle
    foreach ($m in $Press) { ('0x{0:X4} 12' -f $m) | Set-Content -NoNewline $pad; Start-Sleep 4 }
    # The level waits on its loading screen for X and only then starts its script ("[coro] start"). On a busy
    # machine the load outlasts -Settle and the X above lands on the loading itself, lost: this looked like a
    # lock-up ("level never shows"). Press X until the script runs.
    if ($Press -contains 0x4000) {
        for ($r = 0; $r -lt 10; $r++) {
            if (Select-String -Path "$out\run.err" -Pattern '[coro] start' -SimpleMatch -Quiet) { break }
            '0x4000 12' | Set-Content -NoNewline $pad; Start-Sleep 4 }
        if (-not (Select-String -Path "$out\run.err" -Pattern '[coro] start' -SimpleMatch -Quiet)) { 'level script never started' }
    }
    if ($Shot) { & "$work\shot.ps1" "$out\shot.png" }   # a DESKTOP capture: only on request
    if ($Cap) { '' | Set-Content "$out\cap\cap.go"; Start-Sleep 6 }
    $p.Refresh(); "title: $($p.MainWindowTitle)"
} finally {
    foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $null) }
    Remove-Item -Force $ar -ErrorAction SilentlyContinue
    if (-not $Keep -and -not $p.HasExited) { Stop-Process -Id $p.Id -Force }
}
