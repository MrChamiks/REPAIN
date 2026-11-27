# firstframe.ps1 -Tag x [-Runs 3] [-Theme Museum -Challenge FreePlay3 -Character Kenneth] [-Exe path] [-Env @{}]
# The first frame of a level: the FI-LATE line right after "[mark] level frame" (ms since the previous real frame,
# new textures, texture creation ms). One line per run.
param([string]$Tag = 'x', [int]$Runs = 3, [string]$Theme = 'Museum', [string]$Challenge = 'FreePlay3', [string]$Character = 'Kenneth',
      [string]$Exe = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe', [hashtable]$Env = @{})
$root = 'E:\GAMES\PainRecomp'
for ($i = 1; $i -le $Runs; $i++) {
    $e = @{ PERF = '1'; PAIN_FI_STATS = '1' }; foreach ($k in $Env.Keys) { $e[$k] = $Env[$k] }
    $n = "ff_${Tag}_$i"
    & "$root\work\autorun760.ps1" -Theme $Theme -Challenge $Challenge -Character $Character -Name $n -Settle 12 -Press 0x4000,0x0000 -Env $e -Exe $Exe | Out-Null
    $f = "$root\work\auto760_$n\run.err"
    $l = Get-Content $f; $m = ($l | Select-String -Pattern '\[mark\] level frame' | Select-Object -First 1)
    if (-not $m) { "$n : no level"; continue }
    $ln = $m.LineNumber
    $r = $l[$ln..($ln + 8)] | Where-Object { $_ -match '\[FI-LATE\]' } | Select-Object -First 2
    "$n : " + (($r | ForEach-Object { ($_ -replace 'after the previous real frame: ', '' -replace ' evicting', '') }) -join ' || ')
    ($l | Select-String -Pattern 'texture heap|texture upload ring' | ForEach-Object Line) -join ' ; '
}
