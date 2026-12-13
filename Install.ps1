# Couch Minecraft installer. Everything is downloaded from the official sources and installed INSIDE THIS FOLDER
# (no admin rights, nothing is installed system-wide). Re-running it is safe.
param(
    [string]$Name = '',
    [switch]$NoShortcut,
    [switch]$NoPause
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root = $PSScriptRoot
$lock = Get-Content (Join-Path $root 'mods.lock.json') -Raw | ConvertFrom-Json

function Step($m) { Write-Host ''; Write-Host "== $m" -ForegroundColor Cyan }
function Get-Verified($url, $dest, $algo, $hash) {
    Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing -Headers @{ 'User-Agent' = 'couch-minecraft-installer' }
    $got = (Get-FileHash -Path $dest -Algorithm $algo).Hash
    if ($got -ne $hash.ToUpper()) { Remove-Item $dest -Force; throw "Checksum mismatch for $url" }
}
function Unzip($zip, $to) {
    if (Test-Path $to) { Remove-Item $to -Recurse -Force }
    [IO.Compression.ZipFile]::ExtractToDirectory($zip, $to)
}

$tmp = Join-Path $root '_download'
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

# 1. Private copy of Python (so nothing needs to be installed on this PC)
$py = Join-Path $root 'python\python.exe'
if (-not (Test-Path $py)) {
    Step 'Downloading Python (private copy, about 10 MB)'
    $z = Join-Path $tmp 'python.zip'
    Get-Verified $lock.python.url $z 'SHA256' $lock.python.sha256
    Unzip $z (Join-Path $root 'python')
    # let it find the launcher library in ..\lib
    $pth = Get-ChildItem (Join-Path $root 'python') -Filter 'python*._pth' | Select-Object -First 1
    $zipName = $pth.BaseName + '.zip'
    Set-Content -Path $pth.FullName -Value @($zipName, '.', '..\lib', 'import site')
}

# 2. The launcher (PortableMC)
$lib = Join-Path $root 'lib'
if (-not (Test-Path (Join-Path $lib 'portablemc'))) {
    Step 'Downloading the Minecraft launcher library'
    $w = Join-Path $tmp 'portablemc.whl'
    Get-Verified $lock.portablemc.url $w 'SHA256' $lock.portablemc.sha256
    Unzip $w $lib
}

# 3. Performance mods (checked against known hashes)
Step 'Downloading performance mods (Sodium, Lithium, FerriteCore, ImmediatelyFast, Entity Culling)'
$mods = Join-Path $root 'game\mods'
New-Item -ItemType Directory -Force -Path $mods | Out-Null
foreach ($m in $lock.mods) {
    $f = Join-Path $mods $m.file
    $ok = (Test-Path $f) -and ((Get-FileHash $f -Algorithm SHA512).Hash -eq $m.sha512.ToUpper())
    if ($ok) { Write-Host "   have  $($m.file)" } else { Get-Verified $m.url $f 'SHA512' $m.sha512; Write-Host "   got   $($m.file)" }
}

# 4. Minecraft itself + the Fabric loader + Java (downloaded by the launcher from Mojang / Fabric)
Step 'Downloading Minecraft (about 500 MB, one time) - this takes a few minutes'
& $py -m portablemc --main-dir (Join-Path $root 'game') start --dry "$($lock.loader):$($lock.minecraft)" -u Player
if ($LASTEXITCODE -ne 0) { throw 'Minecraft download failed. Check your internet connection and run Install.cmd again.' }

# 5. Player name + shortcut
$nameFile = Join-Path $root 'name.txt'
if ($Name) { Set-Content -Path $nameFile -Value $Name.Trim() }
elseif (-not (Test-Path $nameFile)) {
    $n = Read-Host 'Pick your Minecraft name (letters and numbers, no spaces)'
    if (-not $n) { $n = 'Player' }
    Set-Content -Path $nameFile -Value $n.Trim()
}
if (-not $NoShortcut) {
    $d = [Environment]::GetFolderPath('Desktop')
    $s = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $d 'Join Couch Minecraft.lnk'))
    $s.TargetPath = Join-Path $root 'Join Couch Minecraft.cmd'
    $s.WorkingDirectory = $root
    $s.IconLocation = "$env:SystemRoot\System32\shell32.dll,13"
    $s.Description = 'Join the couch Minecraft game'
    $s.Save()
    Write-Host "Shortcut created: $($s.FullName)"
    $s2 = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $d 'Join Couch Minecraft (from anywhere).lnk'))
    $s2.TargetPath = Join-Path $root 'Join Couch Minecraft (from anywhere).cmd'
    $s2.WorkingDirectory = $root
    $s2.IconLocation = "$env:SystemRoot\System32\shell32.dll,14"
    $s2.Description = 'Join the couch Minecraft game from outside the home network (needs Tailscale)'
    $s2.Save()
    Write-Host "Shortcut created: $($s2.FullName)"
}
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ''
Write-Host 'All done. Double-click "Join Couch Minecraft" on your desktop to play.' -ForegroundColor Green
Write-Host '(Start Minecraft on the TV first - the server only runs while the TV game is running.)'
Write-Host 'Not on the home Wi-Fi? Use "Join Couch Minecraft (from anywhere)" - see the README for the one-time Tailscale setup.'
if (-not $NoPause) { Read-Host 'Press Enter to close' }
