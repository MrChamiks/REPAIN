# install_pain.ps1 [-Source <iso | zip | folder>] [-Root <REPAIN folder>] [-NoPause]
# Builds REPAIN's game\disc from YOUR copy of PAIN (Europe, BCES00548): a decrypted disc image (.iso), a .zip that
# holds one, or a folder dump (with PS3_GAME inside). Every file is checked against installer\disc_manifest.txt.
# Nothing is installed on Windows: the ISO is mounted read-only, copied, then unmounted.
# Windows PowerShell 5.1, no other tool needed. ASCII only (PowerShell 5.1 reads scripts as ANSI).
param([string]$Source = '', [string]$Root = '', [switch]$NoPause)
$ErrorActionPreference = 'Stop'
if (-not $Root) { $Root = Split-Path -Parent $PSScriptRoot }
$disc = Join-Path $Root 'game\disc'
$manifest = Join-Path $PSScriptRoot 'disc_manifest.txt'
$tmpIso = $null; $mounted = $null

function Say([string]$t, [string]$c = 'Gray') { Write-Host $t -ForegroundColor $c }
function Fail([string]$t) {
    Say ''; Say "ERROR: $t" 'Red'
    if (-not $NoPause) { Read-Host 'Press Enter to close' | Out-Null }
    exit 1
}

Say ''
Say '  REPAIN - game files installer' 'Yellow'
Say '  Builds the game from your own copy of PAIN (Europe, BCES00548).' 'Yellow'
Say ''

if (-not (Test-Path $manifest)) { Fail "installer\disc_manifest.txt is missing: extract REPAIN-760-1-programme.zip again." }

# 1. pick the copy
if (-not $Source) {
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = 'Select your PAIN disc image (.iso), or a .zip that contains it'
    $dlg.Filter = 'PAIN disc image (*.iso;*.zip)|*.iso;*.zip|All files (*.*)|*.*'
    if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) {
        Say 'No file selected. You can also pass a folder dump:  InstallPain.cmd "D:\PAIN"'
        Fail 'nothing to install.'
    }
    $Source = $dlg.FileName
}
if (-not (Test-Path -LiteralPath $Source)) { Fail "not found: $Source" }
Say "Source: $Source"

try {
    $item = Get-Item -LiteralPath $Source
    $iso = $null; $from = $null
    if ($item.PSIsContainer) {
        # a folder dump: PS3_GAME directly inside, or one level below
        if (Test-Path (Join-Path $item.FullName 'PS3_GAME')) { $from = $item.FullName }
        else {
            $sub = Get-ChildItem -LiteralPath $item.FullName -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'PS3_GAME') } | Select-Object -First 1
            if (-not $sub) { Fail 'this folder has no PS3_GAME folder: it is not a PS3 disc dump.' }
            $from = $sub.FullName
        }
    } elseif ($item.Extension -ieq '.zip') {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $z = [System.IO.Compression.ZipFile]::OpenRead($item.FullName)
        try {
            $e = $z.Entries | Where-Object { $_.Name -match '\.iso$' } | Select-Object -First 1
            if (-not $e) { Fail 'this .zip does not contain a .iso file.' }
            New-Item -ItemType Directory -Force (Join-Path $Root 'game') | Out-Null
            $tmpIso = Join-Path $Root 'game\_pain_tmp.iso'
            Say "Extracting $($e.Name) from the zip ($([math]::Round($e.Length / 1GB, 2)) GB)..."
            [System.IO.Compression.ZipFileExtensions]::ExtractToFile($e, $tmpIso, $true)
            $iso = $tmpIso
        } finally { $z.Dispose() }
    } elseif ($item.Extension -ieq '.iso') {
        $iso = $item.FullName
    } else { Fail 'expected a .iso, a .zip or a folder.' }

    # 2. mount the image (read-only) and take its drive
    if ($iso) {
        Say 'Mounting the disc image...'
        try { $img = Mount-DiskImage -ImagePath $iso -Access ReadOnly -PassThru }
        catch { Fail "Windows could not mount the image ($($_.Exception.Message)). Right-click the .iso > Mount, then run:  InstallPain.cmd X:\   (X = the new drive)" }
        $mounted = $iso
        $drv = $null
        for ($i = 0; $i -lt 20 -and -not $drv; $i++) { $drv = ($img | Get-Volume -ErrorAction SilentlyContinue).DriveLetter; if (-not $drv) { Start-Sleep -Milliseconds 500 } }
        if (-not $drv) { Fail 'the image was mounted but got no drive letter.' }
        $from = "${drv}:\"
    }

    # 3. is it PAIN (Europe)?
    $sfo = Join-Path $from 'PS3_GAME\PARAM.SFO'
    if (-not (Test-Path $sfo)) { Fail 'no PS3_GAME\PARAM.SFO: this is not a PS3 game disc.' }
    $sfoText = [System.Text.Encoding]::ASCII.GetString([System.IO.File]::ReadAllBytes($sfo))
    if ($sfoText -notmatch 'BCES00548') {
        $id = [regex]::Match($sfoText, 'B[CL][EUJA][SM]\d{5}|NP[EUJAH][A-Z]\d{5}').Value
        Fail "this is not PAIN (Europe, BCES00548)$(if ($id) { " but $id" }). REPAIN needs the European disc version."
    }
    $eboot = Join-Path $from 'PS3_GAME\USRDIR\EBOOT.BIN'
    if (Test-Path $eboot) {
        $fs = [System.IO.File]::OpenRead($eboot); $hd = New-Object byte[] 4; [void]$fs.Read($hd, 0, 4); $fs.Close()
        if ([System.Text.Encoding]::ASCII.GetString($hd, 0, 3) -ne 'SCE') {
            Fail 'this disc image is ENCRYPTED (a raw Redump dump). REPAIN needs a DECRYPTED image (or a folder dump).'
        }
    }
    Say 'PAIN (Europe, BCES00548) found.' 'Green'

    # 4. copy (the PS3 firmware update on the disc is not needed)
    Say "Copying the game files to $disc ..."
    New-Item -ItemType Directory -Force $disc | Out-Null
    & robocopy $from $disc /MIR /XD PS3_UPDATE '$RECYCLE.BIN' 'System Volume Information' /NFL /NDL /NJH /NJS /NP /R:1 /W:1 | Out-Null
    if ($LASTEXITCODE -ge 8) { Fail "the copy failed (robocopy code $LASTEXITCODE). Is there enough free space (1.2 GB)?" }
} finally {
    if ($mounted) { Dismount-DiskImage -ImagePath $mounted -ErrorAction SilentlyContinue | Out-Null }
    if ($tmpIso -and (Test-Path $tmpIso)) { Remove-Item -Force $tmpIso -ErrorAction SilentlyContinue }
}

# 5. check every file against the manifest
Say 'Checking the files...'
$lines = Get-Content $manifest | Where-Object { $_ -and -not $_.StartsWith('#') }
$bad = @(); $n = 0
foreach ($l in $lines) {
    $p = $l.Split(' ', 3); $sha = $p[0]; $size = [int64]$p[1]; $rel = $p[2]
    $n++
    Write-Progress -Activity 'Checking the game files' -Status $rel -PercentComplete ([int](100 * $n / $lines.Count))
    $f = Join-Path $disc ($rel -replace '/', '\')
    if (-not (Test-Path -LiteralPath $f)) { $bad += "missing: $rel"; continue }
    if ((Get-Item -LiteralPath $f).Length -ne $size) { $bad += "wrong size: $rel"; continue }
    if ((Get-FileHash -LiteralPath $f -Algorithm SHA1).Hash -ne $sha.ToUpper()) { $bad += "different content: $rel" }
}
Write-Progress -Activity 'Checking the game files' -Completed
if ($bad.Count) {
    $bad | Select-Object -First 10 | ForEach-Object { Say "  $_" 'Red' }
    if ($bad.Count -gt 10) { Say "  ... and $($bad.Count - 10) more" 'Red' }
    Fail "$($bad.Count) of $($lines.Count) files do not match a clean PAIN (Europe) disc. Use another dump of the game."
}
Say "All $($lines.Count) files are correct." 'Green'

# 6. the folders the game writes to at run time
New-Item -ItemType Directory -Force (Join-Path $Root 'game\update760_install') | Out-Null
if (-not (Test-Path (Join-Path $Root 'game\update760\USRDIR'))) {
    Say ''; Say 'Warning: game\update760 is missing. Extract REPAIN-760-2-update.zip into this folder too.' 'Yellow'
}
Say ''
Say 'Done! Run PlayPain760.cmd to play.' 'Green'
Say 'The first launch installs the game data from the disc (a few minutes, only once): let it finish.'
if (-not $NoPause) { Read-Host 'Press Enter to close' | Out-Null }
exit 0
