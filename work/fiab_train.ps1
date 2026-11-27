# fiab_train.ps1 -- interpolation error (fieval760) old exe vs new exe, interleaved, Downtown and Gym.
$w = 'E:\GAMES\PainRecomp\work'
foreach ($r in 1..2) { foreach ($t in 'Downtown','Gym') { foreach ($v in 'old','new') {
    $x = if ($v -eq 'old') { "$w\PainRecomp_before_texpool.exe" } else { "$w\PainRecomp_after_fi.exe" }
    & "$w\fieval760.ps1" -Name "fe_${t}_${v}_$r" -Theme $t -Exe $x | Select-String 'n=' | ForEach-Object { "$t $v r$r : $($_.Line)" }
} } }
