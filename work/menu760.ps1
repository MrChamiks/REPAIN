# menu760.ps1 [-Name s] [-Env @{}] -- start the 07.60 build to its menus (no autorun) and leave it running, driven by
# work\auto760_<Name>\pad.txt (PAD_FILE). Then: press760.ps1 <mask> [polls] [-Wait ms] -> presses and grabs the window.
param([string]$Name = 's', [hashtable]$Env = @{})
$work = 'E:\GAMES\PainRecomp\work'; $out = "$work\auto760_$Name"
Remove-Item $out -Recurse -Force -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force $out | Out-Null
Remove-Item -Force 'E:\GAMES\PainRecomp\game\update760_install\autorun.txt' -ErrorAction SilentlyContinue
$pad = "$out\pad.txt"; '' | Set-Content -NoNewline $pad
$vars = @{ PAD_FILE = $pad; PS3_VERBOSE = '0'; PS3_HDD1_ROOT = 'E:/GAMES/PainRecomp/work/hdd1';
           PAIN_WINDOW_MONITOR = 'other'; PAIN_WINDOW_NOACTIVATE = '1' }
foreach ($k in $Env.Keys) { $vars[$k] = $Env[$k] }
foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $vars[$k]) }
$p = Start-Process -FilePath 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe' -ArgumentList '"E:\GAMES\PainRecomp\game\EBOOT_0760.ELF"' `
     -WorkingDirectory $work -RedirectStandardOutput "$out\run.out" -RedirectStandardError "$out\run.err" -PassThru -NoNewWindow
foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $null) }
$p.Id | Set-Content "$work\live.pid"
$Name | Set-Content "$work\live.session"
"started pid $($p.Id), session $Name"
