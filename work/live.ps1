# Drive the running game through PAD_FILE and snapshot the latest dumped frame.
# usage: live.ps1 [-Mask 0x4000] [-Polls 40] [-Wait 3]
#   masks: START 0x0008 UP 0x0010 DOWN 0x0040 LEFT 0x0080 RIGHT 0x0020 CROSS 0x4000 CIRCLE 0x2000
param([string]$Mask = '', [int]$Polls = 10, [int]$Wait = 3)
if ($Mask) { "$Mask $Polls" | Set-Content -NoNewline E:\GAMES\PainRecomp\work\pad.txt }
Start-Sleep -Seconds $Wait
$procId = Get-Content E:\GAMES\PainRecomp\work\live.pid
$alive = [bool](Get-Process -Id $procId -ErrorAction SilentlyContinue)
$last = Get-ChildItem E:\GAMES\PainRecomp\work\frames_live -Filter 'frame_*.bmp' | Sort-Object LastWriteTime | Select-Object -Last 1
Add-Type -AssemblyName System.Drawing
if ($last) {
    $img = [Drawing.Image]::FromFile($last.FullName)
    $bmp = New-Object Drawing.Bitmap 640, 360
    $g = [Drawing.Graphics]::FromImage($bmp); $g.DrawImage($img, 0, 0, 640, 360); $img.Dispose()
    $bmp.Save('E:\GAMES\PainRecomp\work\live_latest.png', [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
}
"alive=$alive frame=$($last.Name)"
