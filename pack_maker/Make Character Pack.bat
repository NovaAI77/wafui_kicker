@echo off
title Waifu Strikers - Character Pack Maker
set "SELF=%~f0"
powershell -NoProfile -STA -ExecutionPolicy Bypass -Command "try { $t=[IO.File]::ReadAllText($env:SELF); & ([scriptblock]::Create($t.Substring($t.LastIndexOf('#PS'+'#')+4))) } catch { Write-Host ''; Write-Host ('  ' + $_.Exception.Message) -ForegroundColor Red }"
echo.
pause
exit /b
#PS#
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$forms = $true
try { Add-Type -AssemblyName System.Windows.Forms; Add-Type -AssemblyName System.Drawing } catch { $forms = $false }

function Clean($p) { if ($p) { $p.Trim().Trim('"').Trim("'") } else { '' } }

function Pick-File($title, $optional) {
    if ($forms) {
        $d = New-Object System.Windows.Forms.OpenFileDialog
        $d.Title = $title
        $d.Filter = '3D models (*.fbx;*.glb)|*.fbx;*.glb'
        if ($d.ShowDialog() -eq 'OK') { return $d.FileName }
        return ''
    }
    return Clean (Read-Host $title)
}

function Pick-Folder($title) {
    if ($forms) {
        $d = New-Object System.Windows.Forms.FolderBrowserDialog
        $d.Description = $title
        if ($d.ShowDialog() -eq 'OK') { return $d.SelectedPath }
        return ''
    }
    return Clean (Read-Host $title)
}

function Ask-Color($what, $default) {
    # the normal Windows color picker; Cancel keeps the color shown
    if ($forms) {
        $d = New-Object System.Windows.Forms.ColorDialog
        $d.FullOpen = $true
        $d.Color = [System.Drawing.ColorTranslator]::FromHtml($default)
        $d.CustomColors = @($script:used | Select-Object -Last 16)
        Write-Host "    $what : pick a color (Cancel keeps $default)" -NoNewline
        if ($d.ShowDialog() -eq 'OK') { $c = '#{0:x2}{1:x2}{2:x2}' -f $d.Color.R, $d.Color.G, $d.Color.B } else { $c = $default }
        $k = [System.Drawing.ColorTranslator]::FromHtml($c)
        $script:used += [int]($k.R + 256 * $k.G + 65536 * $k.B)
        Write-Host "  ->  $c" -ForegroundColor Cyan
        return $c
    }
    while ($true) {
        $c = Clean (Read-Host "    $what (like $default, Enter to keep it)")
        if (-not $c) { return $default }
        if ($c -notmatch '^#') { $c = '#' + $c }
        if ($c -match '^#[0-9a-fA-F]{6}$') { return $c.ToLower() }
        Write-Host '  Colors look like #ff3388. Try again.' -ForegroundColor Yellow
    }
}
$script:used = @()

function Has-Rig($path) {
    # the bone names are stored as plain text in both file types
    $fs = [IO.File]::OpenRead($path)
    try {
        $buf = New-Object byte[] 4194304
        $tail = ''
        while (($n = $fs.Read($buf, 0, $buf.Length)) -gt 0) {
            $t = $tail + [Text.Encoding]::ASCII.GetString($buf, 0, $n)
            if ($t.Contains('mixamorig')) { return $true }
            $tail = $t.Substring([Math]::Max(0, $t.Length - 16))
        }
    } finally { $fs.Close() }
    return $false
}

Write-Host ''
Write-Host '  WAIFU STRIKERS - CHARACTER PACK MAKER' -ForegroundColor Magenta
Write-Host '  ------------------------------------'
Write-Host ''

$name = ''
while (-not $name) {
    $name = Clean (Read-Host '  Her name, as players will see it')
    if ($name.Length -gt 14) { Write-Host '  Keep it to 14 letters or fewer.' -ForegroundColor Yellow; $name = '' }
}
$id = ($name.ToLower() -replace '[^a-z0-9]+', '_').Trim('_')
if (-not $id) { $id = Clean (Read-Host '  File name for the pack (letters and numbers only)'); $id = ($id.ToLower() -replace '[^a-z0-9]+', '_').Trim('_') }
if (-not $id) { throw 'The pack needs a file name with letters or numbers in it.' }
if (@('alley') -contains $id) { throw "$name is already built into the game. Pick a different name." }

Write-Host ''
Write-Host '  1. Choose the PLAYER model (cartoon, rigged)'
$player = Pick-File '  Player model file'
if (-not $player -or -not (Test-Path -LiteralPath $player)) { throw 'A pack needs a player model. Nothing was made.' }
if (-not (Has-Rig $player)) {
    Write-Host '  WARNING: no Mixamo-style bones found in that file, so the game will probably reject it.' -ForegroundColor Yellow
    if ((Read-Host '  Carry on anyway? (y/n)') -ne 'y') { throw 'Stopped. Nothing was made.' }
}
Write-Host '  2. Choose the LOCKER ROOM model (Cancel to skip)'
$locker = Pick-File '  Locker room model file (Enter to skip)'
$poses = @()
while ($locker -and $poses.Count -lt 7) {
    if ((Read-Host "  Add another locker room pose? She has $($poses.Count + 1) (y/n)") -ne 'y') { break }
    $more = Pick-File '  Next pose model file'
    if ($more -and (Test-Path -LiteralPath $more)) { $poses += $more }
}
$props = @()
while ($props.Count -lt 6) {
    if ((Read-Host "  Add a 3D prop beside her? She has $($props.Count) (y/n)") -ne 'y') { break }
    $more = Pick-File '  Prop model file'
    if ($more -and (Test-Path -LiteralPath $more)) { $props += $more }
}
Write-Host '  3. Choose the folder with her GALLERY pictures (Cancel to skip)'
$gallery = Pick-Folder '  Gallery pictures folder (Enter to skip)'

Write-Host ''
Write-Host '  4. Her BALL colors'
$c1 = Ask-Color 'Panels' '#d9266e'
$c2 = Ask-Color 'Lines ' '#1a0833'
$c3 = Ask-Color 'Shine ' '#ffd0ec'

Write-Host ''
Write-Host '  5. Her PIN colors'
$pins = $null
if ((Read-Host '  Give her pins their own colors? n keeps the normal pink and blue (y/n)') -eq 'y') {
    $pins = @(
        (Ask-Color 'Body  ' '#eeedf2'),
        (Ask-Color 'Panels' $c1),
        (Ask-Color 'Stripe' '#0a99ba'),
        (Ask-Color 'Crown ' '#e69e12')
    )
}

Write-Host ''
Write-Host '  6. FACE'
Write-Host '    1 = normal, the face is on the model'
Write-Host '    2 = plain skin, the player makes a face in the game'
Write-Host '    3 = plain black, for a light-up LED face'
$kind = Clean (Read-Host '  Which one? (1/2/3, Enter for 1)')
$led = $null
$facePics = @()
if ($kind -eq '3') {
    $led = @{
        colors = @(
            (Ask-Color 'Face lights       ' '#4fd0ff'),
            (Ask-Color 'Hearts and cheeks ' '#ff3d8b'),
            (Ask-Color 'Star eyes         ' '#ffb726')
        )
        glow = $null
    }
    if ((Read-Host '  Should one color on the clothes or hair glow too? (y/n)') -eq 'y') {
        $led.glow = Ask-Color 'The color to light up' '#1552d8'
    }
    if ((Read-Host '  Do you have your own face pictures, like face_happy.png? (y/n)') -eq 'y') {
        $faceDir = Pick-Folder '  Folder with the face pictures'
        if ($faceDir -and (Test-Path -LiteralPath $faceDir)) {
            $facePics = @(Get-ChildItem -LiteralPath $faceDir -File | Where-Object { $_.Name -match '^(face_[a-z]+|glow_player|glow_locker)\.png$' })
            Write-Host "    Found $($facePics.Count) face and glow pictures" -ForegroundColor Cyan
        }
    }
}

$outDir = Split-Path -Parent $env:SELF
$packs = Join-Path $outDir 'packs'
if (Test-Path -LiteralPath $packs) { $outDir = $packs }
$out = Join-Path $outDir "$id.zip"
if (Test-Path -LiteralPath $out) {
    if ((Read-Host "  $id.zip already exists. Replace it? (y/n)") -ne 'y') { throw 'Stopped. The old pack was left alone.' }
}

# build beside the target first, so a failure never damages an existing pack
$tmp = "$out.part"
if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp }
Write-Host ''
Write-Host '  Packing...'
$pics = @()
if ($gallery -and (Test-Path -LiteralPath $gallery)) {
    $pics = @(Get-ChildItem -LiteralPath $gallery -File | Where-Object { @('.png', '.jpg', '.jpeg', '.webp') -contains $_.Extension.ToLower() } | Sort-Object Name)
}
$zip = [IO.Compression.ZipFile]::Open($tmp, 'Create')
try {
    $fast = [IO.Compression.CompressionLevel]::Fastest
    $ext = [IO.Path]::GetExtension($player).ToLower()
    [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $player, "player$ext", $fast)
    if ($locker -and (Test-Path -LiteralPath $locker)) {
        $ext = [IO.Path]::GetExtension($locker).ToLower()
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $locker, "locker$ext", $fast)
    }
    for ($i = 0; $i -lt $poses.Count; $i++) {
        $ext = [IO.Path]::GetExtension($poses[$i]).ToLower()
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $poses[$i], "locker$($i + 2)$ext", $fast)
    }
    for ($i = 0; $i -lt $props.Count; $i++) {
        $ext = [IO.Path]::GetExtension($props[$i]).ToLower()
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $props[$i], "prop$($i + 1)$ext", $fast)
    }
    foreach ($p in $facePics) { [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $p.FullName, $p.Name.ToLower(), $fast) }
    foreach ($p in $pics) { [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $p.FullName, "gallery/$($p.Name)", $fast) }
    $w = New-Object IO.StreamWriter($zip.CreateEntry('pack.json').Open(), (New-Object Text.UTF8Encoding($false)))
    $info = @{ name = $name; ball = @($c1, $c2, $c3) }
    if ($pins) { $info.pins = $pins }
    if ($kind -eq '2') { $info.face = 'blank' }
    if ($led) {
        $info.face = 'led'
        $info.face_colors = $led.colors
        if ($led.glow) { $info.glow = $led.glow }
    }
    $w.Write(($info | ConvertTo-Json -Compress))
    $w.Close()
} finally { $zip.Dispose() }
Move-Item -LiteralPath $tmp -Destination $out -Force

$mb = [Math]::Round((Get-Item -LiteralPath $out).Length / 1MB, 1)
Write-Host ''
Write-Host "  Done: $out ($mb MB, $($pics.Count) gallery pictures)" -ForegroundColor Green
if ($outDir -eq $packs) { Write-Host "  It is in the game's packs folder. Restart the game to see $name." }
else { Write-Host '  In the game: Settings, ADD PACK, then choose this file.' }
