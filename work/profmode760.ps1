# profmode760.ps1 -Scenario 'Theme/Challenge[/Character[/solution]]' [-Fps 30] [-At 15] [-Secs 8] [-Depth 8] [-Tag p]
# One modes760 run with the PAIN_PROF sampler armed (start = <prof>.go): the .go file is created -At seconds after
# the level script started, the sampler records -Secs seconds into work\auto760_md_<Tag>_1\prof.txt.
# Read it with the exe's map: python work\prof_split.py <prof> port\build760\PainRecomp.map
param([string]$Scenario, [int]$Fps = 30, [int]$At = 15, [int]$Secs = 8, [int]$Depth = 8, [string]$Tag = 'p',
      [hashtable]$Env = @{})
$work = 'E:\GAMES\PainRecomp\work'
$out = "$work\auto760_md_${Tag}_1"; $prof = "$work\prof_$Tag.txt"
Remove-Item "$prof*" -Force -ErrorAction SilentlyContinue
$job = Start-Job -ArgumentList $out, $prof, $At -ScriptBlock {
    param($out, $prof, $At)
    for ($i = 0; $i -lt 600; $i++) {
        Start-Sleep 1
        if ((Test-Path "$out\run.err") -and (Select-String -Path "$out\run.err" -Pattern '[coro] start' -SimpleMatch -Quiet)) {
            Start-Sleep $At; '' | Set-Content "$prof.go"; return 'armed'
        }
    }
}
$e = @{ PAIN_PROF = "-1:${Secs}:$prof"; PAIN_PROF_DEPTH = "$Depth" }
foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
& "$work\modes760.ps1" -Scenarios $Scenario -Fps $Fps -Secs ($At + $Secs + 8) -Tag $Tag -Env $e
Receive-Job $job -Wait; Remove-Job $job
if (Test-Path $prof) { "profile: $prof" } else { 'no profile written' }
