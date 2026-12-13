# Join the couch Minecraft server.
#   Play.ps1            join from the home Wi-Fi
#   Play.ps1 -Remote    join from anywhere through Tailscale (a private network; the server is never opened to the internet)
param([switch]$Remote)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$py = Join-Path $root 'python\python.exe'
$game = Join-Path $root 'game'
$nameFile = Join-Path $root 'name.txt'
$serverFile = Join-Path $root 'server.txt'
$remoteFile = Join-Path $root 'remote.txt'

function Stop-Here($lines) {
    Write-Host ''
    foreach ($l in $lines) { Write-Host $l -ForegroundColor Yellow }
    Write-Host ''
    Read-Host 'Press Enter to close'
    exit 1
}

if (-not (Test-Path $py)) { Stop-Here @('Not installed yet - please double-click Install.cmd first.') }

$ServerHost = (Get-Content $serverFile | Select-Object -First 1).Trim()
$ServerPort = 25565

if (-not (Test-Path $nameFile)) {
    $n = Read-Host 'Pick your Minecraft name (letters and numbers, no spaces)'
    if (-not $n) { $n = 'Player' }
    Set-Content -Path $nameFile -Value $n.Trim()
}
$name = (Get-Content $nameFile | Select-Object -First 1).Trim()

if ($Remote) {
    # 1. Tailscale must be installed and signed in
    $ts = (Get-Command tailscale -ErrorAction SilentlyContinue).Source
    if (-not $ts) { $ts = 'C:\Program Files\Tailscale\tailscale.exe' }
    if (-not (Test-Path $ts)) {
        Write-Host 'Tailscale is not installed on this PC. It is a free app that makes a private link to the server.' -ForegroundColor Yellow
        $a = Read-Host 'Install it now with winget? (y/n)'
        if ($a -match '^[yY]') {
            winget install -e --id Tailscale.Tailscale --accept-source-agreements --accept-package-agreements
            $ts = 'C:\Program Files\Tailscale\tailscale.exe'
        }
        if (-not (Test-Path $ts)) { Stop-Here @('Install Tailscale from https://tailscale.com/download, sign in, then run this again.') }
    }
    $st = & $ts status 2>&1 | Out-String
    if ($st -match 'Logged out|NeedsLogin|not logged in|Tailscale is stopped') {
        Write-Host 'Signing in to Tailscale - a browser window opens. Sign in with any account (Google, Microsoft, Apple).' -ForegroundColor Cyan
        & $ts up
    }
    # 2. The server's private address (Colton sends it to you once)
    if (-not (Test-Path $remoteFile)) {
        $r = Read-Host 'Paste the server address Colton sent you (looks like name.tailXXXX.ts.net:25566)'
        if (-not $r) { Stop-Here @('No address given.') }
        Set-Content -Path $remoteFile -Value $r.Trim()
    }
    $addr = (Get-Content $remoteFile | Select-Object -First 1).Trim()
    if ($addr -match '^(.+):(\d+)$') { $ServerHost = $Matches[1]; $ServerPort = [int]$Matches[2] } else { $ServerHost = $addr }
}

# Is the server up? (It only runs while Minecraft is started from the TV.)
$ok = $false
try {
    $c = New-Object Net.Sockets.TcpClient
    $a = $c.BeginConnect($ServerHost, $ServerPort, $null, $null)
    $ok = $a.AsyncWaitHandle.WaitOne($(if ($Remote) { 6000 } else { 2500 })) -and $c.Connected
    $c.Close()
} catch { }
if (-not $ok) {
    if ($Remote) {
        Stop-Here @(
            "Can't reach the server at ${ServerHost}:${ServerPort}.",
            '- Is Minecraft running on the TV? The server only runs during a TV session.',
            "- Did you accept Colton's Tailscale share invite (the link he sent you)?",
            '- Is Tailscale connected? (Open the Tailscale icon near the clock and check it says Connected.)',
            '- Wrong address? Delete remote.txt in this folder and run this again.')
    } else {
        Stop-Here @(
            "The Minecraft server isn't running yet.",
            'Start Minecraft on the TV first, wait for the game to load, then try again.',
            '(Also make sure this laptop is on the home Wi-Fi and any VPN is turned off. Away from home? Use "Join Couch Minecraft (from anywhere)".)')
    }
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
& $py -m portablemc --main-dir $game start fabric:26.3 -u $name --join-server $ServerHost --join-server-port $ServerPort --jvm-arg=-Xmx3G
if ($LASTEXITCODE -ne 0) {
    Write-Host ''
    Write-Host "Minecraft stopped with an error (code $LASTEXITCODE)." -ForegroundColor Yellow
    Write-Host "If the game says you're not whitelisted, ask Colton to add your name."
    Read-Host 'Press Enter to close'
}
