# bench.ps1 -- boot PAIN, reach the tutorial level as fast as the game allows,
# then measure. Every step waits on a log marker instead of a fixed sleep.
#
#   bench.ps1 [-Seconds 20] [-Cap] [-Prof] [-Name x] [-Env @{VAR='v'}] [-Keep]
#     -Cap   rsxcap of the first level frame -> work\bench_<Name>\cap
#     -Prof  PAIN_PROF sampling for the measurement window -> work\bench_<Name>\prof.txt
#     -Keep  leave the game running afterwards
#     -Menu  go through title + main menu instead of the game's own autorun.txt
#            (work\autorun_tutorial.txt is copied to USRDIR for the run: Theme=/Challenge=/Solution=)
# Prints the time of each phase, the [PERF] lines of the window and the paths.
param([int]$Seconds = 20, [switch]$Cap, [switch]$Prof, [string]$Name = 'last',
      [hashtable]$Env = @{}, [switch]$Keep, [switch]$Menu, [string[]]$Actions = @(),
      [string]$Exe = 'E:\GAMES\PainRecomp\port\build\PainRecomp.exe')

$work = 'E:\GAMES\PainRecomp\work'
$out  = "$work\bench_$Name"
Remove-Item $out -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $out | Out-Null
$log = "$out\run.err"; $sout = "$out\run.out"; $pad = "$out\pad.txt"
'' | Set-Content -NoNewline $pad

$vars = @{ PAD_FILE = $pad; PS3_VERBOSE = '0'; PERF = '1'; PS3_HDD1_ROOT = 'E:/GAMES/PainRecomp/work/hdd1' }
if ($Cap)  { $vars.RSX_CAP = '1:1:1'; $vars.RSX_CAP_MINDRAWS = '1500'; $vars.RSX_CAP_DIR = "$out\cap" }
# Actions run once the level is on screen, before the measurement window:
#   press:<mask>:<polls>  sleep:<ms>  cap (capture the next 2 frames, see RSX_CAP=go)
#   masks: START 0x0008 UP 0x0010 RIGHT 0x0020 DOWN 0x0040 LEFT 0x0080 CROSS 0x4000 CIRCLE 0x2000
if ($Actions -contains 'cap') { $vars.RSX_CAP = 'go:2:10'; $vars.RSX_CAP_MINDRAWS = '1'; $vars.RSX_CAP_DIR = "$out\cap"
                                New-Item -ItemType Directory -Force "$out\cap" | Out-Null }
if ($Prof) { $vars.PAIN_PROF = "-1:${Seconds}:$out\prof.txt" }
foreach ($k in $Env.Keys) { $vars[$k] = $Env[$k] }
$saved = @{}
foreach ($k in $vars.Keys) { $saved[$k] = [Environment]::GetEnvironmentVariable($k); [Environment]::SetEnvironmentVariable($k, $vars[$k]) }

$t0 = Get-Date
function Stamp($what) { '{0,6:N1}s  {1}' -f ((Get-Date) - $t0).TotalSeconds, $what }
function Press($mask, $polls = 6) { "$mask $polls" | Set-Content -NoNewline $pad }
function Seen($file, $pat) { [bool](Select-String -Path $file -Pattern $pat -SimpleMatch -Quiet -ErrorAction SilentlyContinue) }
function Count($file, $pat) { @(Select-String -Path $file -Pattern $pat -SimpleMatch -ErrorAction SilentlyContinue).Count }

$autorun = 'E:\GAMES\PainRecomp\game\disc\PS3_GAME\USRDIR\autorun.txt'
if (-not $Menu) { Copy-Item -Force "$work\autorun_tutorial.txt" $autorun } else { Remove-Item -Force $autorun -ErrorAction SilentlyContinue }
$p = Start-Process -FilePath $Exe `
     -ArgumentList "`"E:\GAMES\PainRecomp\game\disc\PS3_GAME\USRDIR\EBOOT.elf`"" `
     -WorkingDirectory $work -RedirectStandardOutput $sout -RedirectStandardError $log -PassThru -NoNewWindow
$p.Id | Set-Content "$work\live.pid"
try {
    if (-not $Menu) { Stamp 'autorun.txt: skipping title and menus' } else {
    # 1. Title screen -> main menu: START until the save is loaded.
    $ok = $false
    for ($i = 0; $i -lt 120 -and -not $p.HasExited; $i++) {
        if (Seen $sout 'LOAD complete') { $ok = $true; break }
        if ($i % 3 -eq 0) { Press 0x0008 12 }
        Start-Sleep -Milliseconds 1000
    }
    if (-not $ok) { Stamp 'FAILED: main menu never reached'; return }
    Stamp 'main menu (save loaded)'
    # The save loads while the title screen can still be up, waiting for START
    # (24 Oct: 3 menu runs failed that way, with or without VBLANK_THREAD). One
    # more START once things settle; on the main menu it does nothing.
    Start-Sleep 4; Press 0x0008 12
    Start-Sleep 8
    # 2. UP x3 selects "Parcours Crash" (tutorial), CROSS starts it.
    foreach ($i in 1..3) { Press 0x0010 4; Start-Sleep 2 }
    Press 0x4000 12
    }
    $ok = $false
    for ($i = 0; $i -lt 300 -and -not $p.HasExited; $i++) {
        if (Seen $log 'module_start') { $ok = $true; break }
        if ($i % 8 -eq 7) { Press 0x4000 6 }          # the first CROSS can be eaten by a menu transition
        Start-Sleep -Milliseconds 500
    }
    if (-not $ok) { Stamp 'FAILED: level module never started'; return }
    Stamp 'level script module_start'
    # 3. Loading -> "X CONTINUER": CROSS until a full 3D frame is drawn.
    $ok = $false
    for ($i = 0; $i -lt 400 -and -not $p.HasExited; $i++) {
        if (Seen $log '[mark] level frame') { $ok = $true; break }
        # short taps: a 6-poll CROSS reaching the level holds the slingshot and launches Jarvis
        if ($i % 6 -eq 5) { Press 0x4000 2 }
        Start-Sleep -Milliseconds 500
    }
    if (-not $ok) { Stamp 'FAILED: no level frame'; return }
    # Release the pad at once: a CROSS still being fed when the level appears
    # pulls the slingshot and the measurement drifts into Jarvis' flight
    # (verts drop from ~21M to 4-11M per 20 frames).
    Press 0x0000 1
    Stamp 'level on screen'
    foreach ($a in $Actions) {
        $f = $a.Split(':')
        switch ($f[0]) {
            'press' { Press $f[1] $f[2]; Stamp "press $($f[1]) x$($f[2])" }
            'sleep' { Start-Sleep -Milliseconds ([int]$f[1]) }
            'cap'   { '' | Set-Content "$out\cap\cap.go"; Stamp 'capture armed' }
        }
    }
    # 4. Measurement window.
    $perf0 = Count $log '[PERF]'
    if ($Prof) { '' | Set-Content "$out\prof.txt.go" }
    Start-Sleep $Seconds
    Stamp "measured $Seconds s"
    @(Select-String -Path $log -Pattern '[PERF]' -SimpleMatch) | Select-Object -Skip $perf0 |
        ForEach-Object { $_.Line -replace ' \[srv.*\]', '' }
    if ($Prof) {
        for ($i = 0; $i -lt 120 -and -not (Seen $log '[prof] wrote'); $i++) { Start-Sleep -Milliseconds 500 }
    }
} finally {
    Remove-Item -Force $autorun -ErrorAction SilentlyContinue
    if (-not $Keep) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
    foreach ($k in $saved.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k]) }
}
if (Test-Path "$out\cap\frame_00\backbuffer.bmp") {
    Add-Type -AssemblyName System.Drawing
    Get-ChildItem "$out\cap" -Recurse -Filter *.bmp | ForEach-Object {
        $b = [Drawing.Bitmap]::FromFile($_.FullName)
        $b.Save(($_.FullName -replace '\.bmp$', '.png'), [Drawing.Imaging.ImageFormat]::Png); $b.Dispose() }
    Get-ChildItem "$out\cap" -Directory | ForEach-Object { "capture: $($_.FullName)\backbuffer.png" }
}
if ($Prof -and (Test-Path "$out\prof.txt")) {
    & E:\GAMES\PainRecomp\tools\python\python.exe -I $work\prof_report.py "$out\prof.txt" ([IO.Path]::ChangeExtension($Exe, '.map')) 12 > "$out\prof_report.txt"
    "profile: $out\prof_report.txt"
}


