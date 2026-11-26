# Boot the port, drive it to Parcours Crash (tutorial) and press X when loading ends.
param([int]$AfterX = 30)
$fd = 'E:\GAMES\PainRecomp\work\frames_live'; Get-ChildItem $fd -Filter *.bmp | Remove-Item -Force
'' | Set-Content -NoNewline E:\GAMES\PainRecomp\work\pad.txt
$env:PS3_HDD1_ROOT = 'E:/GAMES/PainRecomp/work/hdd1'   # persistent cache partition: the HDD install survives reboots
$env:PAD_FILE = 'E:\GAMES\PainRecomp\work\pad.txt';$env:CELLMARK_DUMP = '5000'; $env:CELLMARK_DUMP_DIR = $fd
$env:CELLMARK_DUMP_MINDRAWS = '1'; $env:CELLMARK_DUMP_EVERY = '90'
$p = Start-Process -FilePath E:\GAMES\PainRecomp\port\build\PainRecomp.exe -ArgumentList "`"E:\GAMES\PainRecomp\game\disc\PS3_GAME\USRDIR\EBOOT.elf`"" `
     -WorkingDirectory E:\GAMES\PainRecomp\work -RedirectStandardOutput E:\GAMES\PainRecomp\work\live.out -RedirectStandardError E:\GAMES\PainRecomp\work\live.err -PassThru -NoNewWindow
$p.Id | Set-Content E:\GAMES\PainRecomp\work\live.pid
& E:\GAMES\PainRecomp\work\live.ps1 -Wait 60 | Out-Null
# The save-string table is opened once at boot and again when START loads the
# save (= main menu): wait for an occurrence beyond the boot-time count.
$boot = @(Select-String -Path E:\GAMES\PainRecomp\work\live.err -Pattern 'eSaveDataStringConversion').Count
for ($t = 0; $t -lt 20; $t++) {                                         # START until the save loads (= main menu)
    & E:\GAMES\PainRecomp\work\live.ps1 -Mask 0x0008 -Wait 6 | Out-Null
    # stderr is unbuffered; stdout (where "LOAD complete" goes) lags behind the game
    if (@(Select-String -Path E:\GAMES\PainRecomp\work\live.err -Pattern 'eSaveDataStringConversion').Count -gt $boot) { break }
}
Start-Sleep 8
foreach ($i in 1..3) { & E:\GAMES\PainRecomp\work\live.ps1 -Mask 0x0010 -Polls 4 -Wait 2 | Out-Null }   # UP x3
& E:\GAMES\PainRecomp\work\live.ps1 -Mask 0x4000 -Polls 6 -Wait 5 | Out-Null  # select Parcours Crash
for ($t = 0; $t -lt 180; $t += 10) {                                    # wait for the module + loading
    Start-Sleep 10
    if (Select-String -Path E:\GAMES\PainRecomp\work\live.err -Pattern 'module_start' -Quiet) { break }
}
Start-Sleep 25
& E:\GAMES\PainRecomp\work\live.ps1 -Mask 0x4000 -Polls 6 -Wait $AfterX       # X CONTINUER
