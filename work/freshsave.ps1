# freshsave.ps1 [-Runs 2] [-Keep] -- a new player's first launches: the game runs from an EMPTY working folder
# (E:\GAMES\PainRecomp\worktest: no saves, no cache, no settings), pressing START until the main menu ("LOAD complete").
# Run 1 creates the save, run 2 loads it. Reports per run whether the main menu was reached; logs in worktest\runN.*.
param([int]$Runs = 2, [switch]$Fresh, [int]$Timeout = 150, [hashtable]$Env = @{}, [switch]$Cap)
$wt = 'E:\GAMES\PainRecomp\worktest'
if ($Fresh) { Remove-Item $wt -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Force $wt | Out-Null
$pad = "$wt\pad.txt"
$exe = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe'; $eboot = 'E:\GAMES\PainRecomp\game\EBOOT_0760.ELF'
Remove-Item -Force 'E:\GAMES\PainRecomp\game\update760_install\autorun.txt' -ErrorAction SilentlyContinue
for ($r = 1; $r -le $Runs; $r++) {
    '' | Set-Content -NoNewline $pad
    $vars = @{ PAD_FILE = $pad; PS3_VERBOSE = '0'; PS3_HDD1_ROOT = '../worktest/hdd1';
               PAIN_WINDOW_MONITOR = 'other'; PAIN_WINDOW_NOACTIVATE = '1' } + $Env
    if ($Cap) { $vars.RSX_CAP = 'go:2:1'; $vars.RSX_CAP_MINDRAWS = '1'; $vars.RSX_CAP_DIR = "$wt\cap$r"; New-Item -ItemType Directory -Force "$wt\cap$r" | Out-Null }
    foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $vars[$k]) }
    $out = "$wt\run$r.out"; $err = "$wt\run$r.err"
    $p = Start-Process -FilePath $exe -ArgumentList "`"$eboot`"" -WorkingDirectory $wt `
         -RedirectStandardOutput $out -RedirectStandardError $err -PassThru -NoNewWindow
    foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $null) }
    $p.Id | Set-Content 'E:\GAMES\PainRecomp\work\live.pid'
    $t0 = Get-Date; $ok = $false
    for ($i = 0; $i -lt $Timeout -and -not $p.HasExited; $i++) {
        if (Select-String -Path $out -Pattern 'LOAD complete' -SimpleMatch -Quiet -ErrorAction SilentlyContinue) { $ok = $true; break }
        if ($i % 3 -eq 0) { $(if (($i / 3) % 2) { '0x4000 12' } else { '0x0008 12' }) | Set-Content -NoNewline $pad }   # START, X, START...
        Start-Sleep 1
    }
    "run ${r}: main menu $(if ($ok) { 'REACHED' } else { 'NOT reached' }) after $([int]((Get-Date) - $t0).TotalSeconds) s (exited: $($p.HasExited))"
    if ($ok) { Start-Sleep 15 }   # let the autosave settle
    if ($Cap -and -not $p.HasExited) { '' | Set-Content "$wt\cap$r\cap.go"; Start-Sleep 5 }
    Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue   # HasExited can be stale
    Start-Sleep 3
    Get-ChildItem -Recurse -File "$wt\gamedata" -ErrorAction SilentlyContinue | ForEach-Object { "   save: $($_.FullName.Substring($wt.Length)) $($_.Length)" } | Select-Object -First 8
}
