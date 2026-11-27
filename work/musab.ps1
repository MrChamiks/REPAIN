# musab.ps1 -Configs @{base=@{}; x=@{VAR='v'}} [-Rounds 2] [-Secs 20] -- interleaved A/B on Museum FreePlay3 (Kenneth) with aimed throws:
# frames > 34 / > 44 ms and mean frame from the FTRACE FLIP_REQ instants (work\ft_frames.py), one line per run.
param([hashtable]$Configs, [int]$Rounds = 2, [int]$Secs = 20, [string]$Challenge = 'FreePlay3', [string]$Character = 'Kenneth',
      [string]$Exe = 'E:\GAMES\PainRecomp\port\build760\PainRecomp.exe')
$root = 'E:\GAMES\PainRecomp'
for ($r = 1; $r -le $Rounds; $r++) { foreach ($n in $Configs.Keys) {
    $name = "musab_${n}_$r"
    & "$root\work\musprof.ps1" -Name $name -Secs $Secs -Trace -Challenge $Challenge -Character $Character -Env $Configs[$n] -Exe $Exe | Out-Null
    $t = "$root\work\auto760_$name\trace.txt"
    if (Test-Path $t) {
        $o = & "$root\tools\python\python.exe" -I "$root\work\ft_frames.py" $t 44
        $line = ($o | Where-Object { $_ -match 'all   mean|missed' }) -join ' | '
        "{0,-14} {1}" -f $name, $line
        Remove-Item $t -Force
    } else { "$name : no trace" }
} }
