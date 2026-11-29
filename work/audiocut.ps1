# audiocut.ps1 [-Mask 0xFF] [-Secs 60] [-Name x] [-Env @{}] -- audio underruns (the device ran dry: audible cuts) in a
# busy level on a CPU limited to the logical processors in -Mask (0xFF = 4 cores / 8 threads, like a laptop i5-10300H).
# Downtown free play, Jarvis launched every 6 s, sound muted (PS3_MUTE: the device still paces the mixer). Prints the
# underruns counted after the level starts (cellAudio's 30-s reports + AUDIO_RATE's running total).
param([long]$Mask = 0xFF, [int]$Secs = 60, [string]$Name = 'acut', [hashtable]$Env = @{})
$work = 'E:\GAMES\PainRecomp\work'
$e = @{ PS3_MUTE = '1'; AUDIO_RATE = '1' } + $Env
& "$work\autorun760.ps1" -Theme Downtown -Name $Name -Settle 1 -Keep -Env $e 2>$null | Out-Null
$p = Get-Process -Id (Get-Content "$work\live.pid") -ErrorAction SilentlyContinue
if (-not $p) { 'game not running'; return }
$p.ProcessorAffinity = [IntPtr]$Mask
$d = "$work\auto760_$Name"; $pad = "$d\pad.txt"
$t0 = Get-Date
$before = 0
$m = Select-String -Path "$d\run.err" -Pattern 'underruns (\d+)' -AllMatches | Select-Object -Last 1
if ($m) { $before = [long]$m.Matches[-1].Groups[1].Value }
while (((Get-Date) - $t0).TotalSeconds -lt $Secs) { '0x4000 12' | Set-Content -NoNewline $pad; Start-Sleep 6 }
Start-Sleep 6
$m = Select-String -Path "$d\run.err" -Pattern 'underruns (\d+)' -AllMatches | Select-Object -Last 1
$after = if ($m) { [long]$m.Matches[-1].Groups[1].Value } else { 0 }
$fps = Select-String -Path "$d\run.out", "$d\run.err" -Pattern 'FPS: ([0-9.]+)' -AllMatches -ErrorAction SilentlyContinue | Select-Object -Last 1
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
$buf = Select-String -Path "$d\run.out" -Pattern 'device buffer' | Select-Object -First 1
"{0}: mask 0x{1:X}  underruns in {2} s of play: {3}   ({4})" -f $Name, $Mask, $Secs, ($after - $before), $(if ($buf) { $buf.Line.Trim() } else { 'no buffer line' })
