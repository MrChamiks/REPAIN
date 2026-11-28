# pgo_train.ps1 [-Exe <instrumented exe>] [-Out work\pgo] -- the training half of a PGO cycle (NOTES "PGO").
#   1. build the instrumented exe:   cmake -S port -B port/build760_pgogen -G Ninja ... -DPAIN_PGO=GEN
#   2. this script:                  runs the instrumented exe through the training scenes, each one writes a .profraw
#                                    (PAIN_PGO_DUMP watcher thread, see port\pain_prof.cpp), then llvm-profdata merges them
#                                    into <Out>\merged.profdata
#   3. build the optimised exe:      cmake -S port -B port/build760 ... -DPAIN_PGO=USE -DPAIN_PGO_PROFILE=<Out>\merged.profdata
# After the merge: copy <Out>\merged.profdata to port\pgo\pain760.profdata (the default PGO profile of the build).
# Scenes: Museum FreePlay3 with aimed throws (Havok at its heaviest), Downtown FreePlay start view (the other heavy
# view), the boot + front end are in both. Needs a quiet machine (the instrumented exe is ~30 FPS-capable anyway).
param([string]$Exe = 'E:\GAMES\PainRecomp\port\build760_pgogen\PainRecomp.exe', [string]$Out = 'E:\GAMES\PainRecomp\work\pgo',
      [int]$Secs = 45)
$root = 'E:\GAMES\PainRecomp'
if (Get-Process | Where-Object { $_.ProcessName -match 'League' }) { 'League of Legends is running: not training'; return }
New-Item -ItemType Directory -Force $Out | Out-Null
Get-ChildItem "$Out\*.profraw" -ErrorAction SilentlyContinue | ForEach-Object { Remove-Item $_.FullName -Force }
$e1 = @{ LLVM_PROFILE_FILE = "$Out\museum_%p.profraw"; PAIN_PGO_DUMP = "$Out\dump1" }
& "$root\work\musprof.ps1" -Name pgo_museum -Secs $Secs -Env $e1 -PgoDump "$Out\dump1" -Exe $Exe *> "$Out\museum.log"
$e2 = @{ LLVM_PROFILE_FILE = "$Out\downtown_%p.profraw"; PAIN_PGO_DUMP = "$Out\dump2" }
& "$root\work\cpuprof760.ps1" -Name pgo_downtown -Secs $Secs -Env $e2 -PgoDump "$Out\dump2" -Exe $Exe *> "$Out\downtown.log"
$raw = (Get-ChildItem "$Out\*.profraw").FullName
& "$root\tools\llvm\bin\llvm-profdata.exe" merge -o "$Out\merged.profdata" $raw
Get-Item "$Out\merged.profdata" | Select-Object Name, Length
