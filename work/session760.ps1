# session760.ps1 [-Name x] [-SlowFps 26] [-Env @{}] -- a play session by the user, instrumented: the game started like
# PlayPain760.cmd (working directory work\: their saves, their settings, their pad), plus PERF (one line a second: fps,
# scene vertices, where the RSX thread's time went) and PAIN_PROF_SLOW (a 4 s sample of every thread whenever a scene
# drops under -SlowFps for 2 s; three at most). Logs and profiles end up in work\session_<Name>\. Returns when the game
# is closed.
param([string]$Name = (Get-Date -Format 'MMdd_HHmm'), [int]$SlowFps = 26, [hashtable]$Env = @{})
$work = 'E:\GAMES\PainRecomp\work'; $out = "$work\session_$Name"
New-Item -ItemType Directory -Force $out | Out-Null
Remove-Item "$work\slow_prof_*.txt", "$work\stall_prof_*.txt" -ErrorAction SilentlyContinue
$vars = @{ PS3_VERBOSE = '0'; PERF = '1'; PAIN_PROF_SLOW = "$SlowFps" }
foreach ($k in $Env.Keys) { $vars[$k] = $Env[$k] }
foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $vars[$k]) }
try {
    $p = Start-Process -FilePath 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe' -ArgumentList '"E:\GAMES\PainRecomp\game\EBOOT_0760.ELF"' `
         -WorkingDirectory $work -RedirectStandardOutput "$out\run.out" -RedirectStandardError "$out\run.err" -PassThru
    $p.Id | Set-Content "$out\pid.txt"
    "session started: pid $($p.Id), logs in $out"
    $p.WaitForExit()
    "session ended: exit code $($p.ExitCode)"
} finally {
    foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $null) }
    Move-Item "$work\slow_prof_*.txt", "$work\stall_prof_*.txt" $out -ErrorAction SilentlyContinue
}
