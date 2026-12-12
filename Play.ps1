# Join the couch Minecraft server.
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$py = Join-Path $root 'python\python.exe'
$game = Join-Path $root 'game'
$nameFile = Join-Path $root 'name.txt'
$serverFile = Join-Path $root 'server.txt'

if (-not (Test-Path $py)) {
    Write-Host 'Not installed yet - please double-click Install.cmd first.' -ForegroundColor Yellow
    Read-Host 'Press Enter to close'
    exit 1
}
$ServerHost = (Get-Content $serverFile | Select-Object -First 1).Trim()
$ServerPort = 25565

if (-not (Test-Path $nameFile)) {
    $n = Read-Host 'Pick your Minecraft name (letters and numbers, no spaces)'
    if (-not $n) { $n = 'Player' }
    Set-Content -Path $nameFile -Value $n.Trim()
}
$name = (Get-Content $nameFile | Select-Object -First 1).Trim()

# Is the server up? (It only runs while Minecraft is started from the TV.)
$ok = $false
try {
    $c = New-Object Net.Sockets.TcpClient
    $a = $c.BeginConnect($ServerHost, $ServerPort, $null, $null)
    $ok = $a.AsyncWaitHandle.WaitOne(2500) -and $c.Connected
    $c.Close()
} catch { }
if (-not $ok) {
    Write-Host ''
    Write-Host "The Minecraft server isn't running yet." -ForegroundColor Yellow
    Write-Host 'Start Minecraft on the TV first, wait for the game to load, then try again.'
    Write-Host '(Also make sure this laptop is on the home Wi-Fi and any VPN is turned off.)'
    Write-Host ''
    Read-Host 'Press Enter to close'
    exit 1
}

# First launch of a fresh game folder shows a "Welcome / Narrator" screen that blocks the auto-join until someone
# clicks Continue. Turn it (and the tutorial pop-ups) off in the settings file before launching.
$opt = Join-Path $game 'options.txt'
New-Item -ItemType Directory -Force -Path $game | Out-Null
if (-not (Test-Path $opt)) {
    Set-Content -Path $opt -Value @('version:5023', 'onboardAccessibility:false', 'tutorialStep:none', 'lang:en_us')
} else {
    $txt = Get-Content $opt -Raw
    foreach ($kv in @(@('onboardAccessibility', 'false'), @('tutorialStep', 'none'))) {
        if ($txt -match "(?m)^$($kv[0]):") { $txt = [regex]::Replace($txt, "(?m)^$($kv[0]):.*$", "$($kv[0]):$($kv[1])") }
        else { $txt = $txt.TrimEnd() + "`r`n$($kv[0]):$($kv[1])`r`n" }
    }
    Set-Content -Path $opt -Value $txt -NoNewline
}

Write-Host "Starting Minecraft as $name ..."
& $py -m portablemc --main-dir $game start fabric:26.3 -u $name --join-server $ServerHost --jvm-arg=-Xmx3G
if ($LASTEXITCODE -ne 0) {
    Write-Host ''
    Write-Host "Minecraft stopped with an error (code $LASTEXITCODE)." -ForegroundColor Yellow
    Read-Host 'Press Enter to close'
}
