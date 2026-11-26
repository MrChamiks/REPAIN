# fiflight760.ps1 -Name x [-Env @{}] [-Every 3] [-Count 20] [-Theme Downtown] -- eval dumps (PAIN_FI_DUMP) of a launch:
# the level is started (autorun760.ps1), then the throw (X) and the dump trigger (<dir>\go) go out together, so two runs
# dump the same moments of the flight. Dumps in <scratch>\<Name>, PNGs by work\fi_dump.py.
param([string]$Name = 'fiflight', [string]$Theme = 'Downtown', [hashtable]$Env = @{}, [int]$Every = 3, [int]$Count = 20,
      [string]$Dir = '')
if (-not $Dir) { $Dir = "E:\GAMES\PainRecomp\work\fiflight_$Name" }
Remove-Item -Recurse -Force $Dir -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force $Dir | Out-Null
$e = @{ PAIN_INTERP = '1'; PAIN_FI_EVAL = '1'; PAIN_FI_DUMP = "$Dir`:$Every`:$Count`:go" }
foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
& E:\GAMES\PainRecomp\work\autorun760.ps1 -Theme $Theme -Challenge FreePlay -Name $Name -Settle 15 -Keep -Press 0x4000,0x0000,0x4000 -Env $e | Out-Null
Start-Sleep 3
$pad = "E:\GAMES\PainRecomp\work\auto760_$Name\pad.txt"
'0x4000 12' | Set-Content -NoNewline $pad; '' | Set-Content "$Dir\go"
Start-Sleep 1; '0x0000 12' | Set-Content -NoNewline $pad
Start-Sleep 12
Stop-Process -Id (Get-Content E:\GAMES\PainRecomp\work\live.pid) -Force -ErrorAction SilentlyContinue
& E:\GAMES\PainRecomp\tools\python\python.exe E:\GAMES\PainRecomp\work\fi_dump.py $Dir 4
