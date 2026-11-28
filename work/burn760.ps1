# burn760.ps1 [-Count 6] | -Stop -- CPU-hungry background processes for the LOADED bench (Steam-Deck-like pressure):
# -Count busy loops (one thread each, normal priority) started hidden, their pids in work\burn.pids; -Stop kills them.
# Always stop them again after a series (also stops any left over from a crashed one).
param([int]$Count = 6, [switch]$Stop)
$pf = 'E:\GAMES\PainRecomp\work\burn.pids'
if (Test-Path $pf) { foreach ($i in (Get-Content $pf)) { Stop-Process -Id ([int]$i) -Force -ErrorAction SilentlyContinue }; Remove-Item $pf -Force }
if ($Stop) { 'burners stopped'; return }
$ids = 1..$Count | ForEach-Object { (Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-Command', 'while($true){}' -WindowStyle Hidden -PassThru).Id }
$ids | Set-Content $pf
"$Count burners: $($ids -join ',')"
