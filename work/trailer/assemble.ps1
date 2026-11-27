# assemble.ps1 [-Out repain_trailer.mp4] [-Preview] -- the REPAIN trailer from work\trailer: title cards (cards\*.png,
# make_cards.ps1) turned into 60 FPS clips, the gameplay clips (record_clips.ps1) cut to their best seconds, joined
# with an mpv EDL and set to the main menu music (OhSnapV1.mp3), fade in / fade out. Everything is mpv (portable).
# -Preview: libx264 ultrafast at a lower quality, for a quick look.
param([string]$Out = 'E:\GAMES\PainRecomp\work\trailer\repain_trailer.mp4', [switch]$Preview,
      [string[]]$Extra = @())   # extra "file,start,length" segments inserted before the end card (e.g. Free Roam)
$tr = 'E:\GAMES\PainRecomp\work\trailer'; $mpv = 'E:\TOOLS\mpv\mpv.com'
$music = 'E:\GAMES\PainRecomp\game\disc\PS3_GAME\USRDIR\Audio\Music\Front_End\OhSnapV1.mp3'
# card -> short clip (same format as the gameplay clips: 1280x720, 60 FPS, H.264)
function Card-Clip([string]$name, [double]$secs) {
    $png = "$tr\cards\$name.png"; $mp4 = "$tr\cards\$name.mp4"
    if (-not (Test-Path $mp4) -or (Get-Item $png).LastWriteTime -gt (Get-Item $mp4).LastWriteTime) {
        python "$tr\card_clip.py" "$png" $secs "$mp4" $mpv | Out-Null   # raw frames -> constant 60 FPS
    }
    "cards\$name.mp4,0,$secs"
}
$seg = @()
$seg += Card-Clip 'c01_intro' 4.0
$seg += "clip_menu.mp4,54.2,3.3"     # title screen
$seg += "clip_menu.mp4,59.5,2.5"     # main menu
$seg += "clip_menu.mp4,70.5,5.5"     # theme select, browsing
$seg += "clip_Downtown.mp4,34,7"
$seg += Card-Clip 'c02_dx12' 2.5
$seg += "clip_MovieLot.mp4,41,8"
$seg += Card-Clip 'c03_60fps' 2.5
$seg += "clip_AmusementPark.mp4,34,8"
$seg += Card-Clip 'c04_res' 2.5
$seg += "clip_Gym.mp4,35,8"
$seg += Card-Clip 'c05_content' 2.5
$seg += "clip_Axe.mp4,33,8"
$seg += "clip_SkiArea.mp4,35,7"
$seg += Card-Clip 'c06_extras' 2.5
$seg += "clip_Museum.mp4,43,7"
$seg += "clip_Area51.mp4,34,8"
$seg += $Extra
$seg += Card-Clip 'c07_end' 5.0
$total = 0.0; foreach ($s in $seg) { $total += [double]($s -split ',')[-1] }
$edl = "$tr\trailer.edl"
# entries relative to the EDL's folder, the file name length-prefixed (%n%) so nothing in it is parsed
$lines = foreach ($s in $seg) { $p = $s -split ','; $f = ($p[0..($p.Count - 3)] -join ','); "%$($f.Length)%$f,$($p[-2]),$($p[-1])" }
$edlurl = 'edl://' + ($lines -join ';')   # inline: mpv did not take the same lines as an .edl file
$edlurl | Set-Content -Encoding ascii $edl
$fo = [math]::Round($total - 2.0, 2); $afo = [math]::Round($total - 4.0, 2)
$ovc = if ($Preview) { '--ovc=libx264', '--ovcopts=preset=ultrafast,crf=26' } else { '--ovc=libx264', '--ovcopts=preset=slow,crf=17,profile=high' }
Push-Location $tr
& $mpv --no-config --really-quiet "$edlurl" --audio-file="$music" --length=$total `
    --vf="lavfi=[fade=t=in:st=0:d=1,fade=t=out:st=${fo}:d=2],format=yuv420p" `
    --af="lavfi=[afade=t=in:st=0:d=0.5,afade=t=out:st=${afo}:d=4]" `
    @ovc --oac=aac --oacopts=b=192k --o="$Out" | Out-Null
Pop-Location
if (Test-Path $Out) { "trailer: $Out ($([math]::Round((Get-Item $Out).Length / 1MB, 1)) MB, $total s)" } else { 'no output' }
