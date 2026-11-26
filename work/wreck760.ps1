# wreck760.ps1 [-Name x] [-Theme Downtown] [-Throws 20] [-Env @{}] [-ProfSecs 0] -- the "map gets wrecked" slowdown:
# start the level, then press X every 5 s (each press fires or skips ahead) for -Throws presses so debris piles up,
# then measure 15 s on the standing view: PERF lines (fps, scene vertices, draws in the window title) and, with
# -ProfSecs > 0, a PAIN_PROF sample of every thread (work\auto760_<Name>\prof.txt; work\cpu_threads.py,
# work\prof_hang.py read it). The process is left running with -Keep.
param([string]$Name = 'wreck', [string]$Theme = 'Downtown', [int]$Throws = 20, [hashtable]$Env = @{},
      [int]$ProfSecs = 0, [switch]$Keep)
$dir = "E:\GAMES\PainRecomp\work\auto760_$Name"
$e = @{ PERF = '1' }
foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
$t0 = Get-Date
& E:\GAMES\PainRecomp\work\autorun760.ps1 -Theme $Theme -Challenge FreePlay -Name $Name -Settle 15 -Keep -Press 0x4000,0x0000,0x4000 -Env $e | Out-Null
$pad = "$dir\pad.txt"
foreach ($i in 1..$Throws) { '0x4000 12' | Set-Content -NoNewline $pad; Start-Sleep 1; '0x0000 12' | Set-Content -NoNewline $pad; Start-Sleep 4 }
Start-Sleep 6
$mark = (Select-String -Path "$dir\run.err" -Pattern '\[PERF\]').Count
if ($ProfSecs -gt 0) { '' | Set-Content "$dir\prof.txt.go" }
Start-Sleep 15
$p = Get-Process -Id (Get-Content E:\GAMES\PainRecomp\work\live.pid) -ErrorAction SilentlyContinue
"title: $($p.MainWindowTitle)"
$l = @(Select-String -Path "$dir\run.err" -Pattern '\[PERF\] ([\d.]+) fps.*?vtx [\d.]+s \(\d+%, (\d+)k verts\).*?render_frame ([\d.]+)s.*?guest ([\d.]+)s' | Select-Object -Skip $mark)
$l | ForEach-Object { '{0} fps {1}k verts render_frame {2}s guest {3}s' -f $_.Matches[0].Groups[1].Value, $_.Matches[0].Groups[2].Value, $_.Matches[0].Groups[3].Value, $_.Matches[0].Groups[4].Value } | Select-Object -Last 8
if ($ProfSecs -gt 0) { for ($t = 0; $t -lt 30; $t++) { if (Select-String -Path "$dir\run.err" -Pattern '\[prof\] wrote' -Quiet) { break }; Start-Sleep 2 } }
"elapsed $([int]((Get-Date) - $t0).TotalSeconds) s"
if (-not $Keep) { Stop-Process -Id (Get-Content E:\GAMES\PainRecomp\work\live.pid) -Force -ErrorAction SilentlyContinue }
