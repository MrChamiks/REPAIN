# One rsxcap run with a PAIN_FP_EXPR probe; prints backbuffer stats and saves a PNG.
# usage: fpprobe.ps1 <name> <fp_hex_or_empty> <hlsl expr> [frame]
param([string]$Name, [string]$Fp, [string]$Expr, [int]$Frame = 1200, [int]$WaitSec = 80)
$cd = "E:\GAMES\PainRecomp\work\probe_$Name"; New-Item -ItemType Directory -Force $cd | Out-Null
$env:RSX_CAP = "${Frame}:1:1"; $env:RSX_CAP_DIR = $cd
if ($Expr) { $env:PAIN_FP_EXPR = $Expr } else { Remove-Item Env:PAIN_FP_EXPR -ErrorAction SilentlyContinue }
if ($Fp) { $env:FP_TEX_FP = $Fp } else { Remove-Item Env:FP_TEX_FP -ErrorAction SilentlyContinue }
$u = 'E:\GAMES\PainRecomp\game\disc\PS3_GAME\USRDIR'
$p = Start-Process -FilePath E:\GAMES\PainRecomp\port\build\PainRecomp.exe -ArgumentList "`"$u\EBOOT.elf`"" `
     -WorkingDirectory E:\GAMES\PainRecomp\work -RedirectStandardOutput "$cd\run.out" -RedirectStandardError "$cd\run.err" -PassThru -NoNewWindow
if (-not $p.WaitForExit($WaitSec * 1000)) { Stop-Process -Id $p.Id -Force }
Add-Type -AssemblyName System.Drawing
$f = "$cd\frame_00\backbuffer.bmp"
if (-not (Test-Path $f)) { "$Name : no capture"; return }
$b = [Drawing.Bitmap]::FromFile($f); $max = 0; $nz = 0
for ($y = 0; $y -lt $b.Height; $y += 8) { for ($x = 0; $x -lt $b.Width; $x += 8) {
    $c = $b.GetPixel($x, $y); $v = [Math]::Max($c.R, [Math]::Max($c.G, $c.B))
    if ($v -gt $max) { $max = $v }; if ($v -gt 0) { $nz++ } } }
$b.Save("$cd\bb.png", [Drawing.Imaging.ImageFormat]::Png); $b.Dispose()
"$Name : max=$max nonzero=$nz/14400"
