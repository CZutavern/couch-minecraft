# Couch Minecraft

Join the home couch Minecraft game (Minecraft Java 26.3) from a Windows laptop. One download, one double-click.
Everything is installed inside this folder: no admin rights, no Java, no Python, no Microsoft account needed.

## Set up (once)
1. Click the green **Code** button, then **Download ZIP**, and unzip it somewhere (for example `C:\CouchMinecraft`, not Program Files).
2. Double-click **`Install.cmd`**. It downloads about 500 MB (Minecraft, Java and the mods), asks for a player name,
   and puts two shortcuts on your desktop: **Play Minecraft at home** and **Play Minecraft away from home**. This takes a few minutes the first time.

## Play
1. Someone starts **Minecraft on the TV** first (the server only runs while the TV game is running).
2. Double-click **Play Minecraft at home** on your desktop. It joins automatically.

On the home Wi-Fi, turn any VPN off. Every player needs a different name; yours is saved in `name.txt`.

## Mac
The Mac version works the same way and needs no admin password. In Terminal (or after downloading the ZIP):
1. Unzip the repo, open the folder, and double-click **`Install-Mac.command`** (if macOS blocks it, right-click it, choose Open, then Open again).
   It downloads a private Python and Minecraft (about 800 MB) into the same folder.
2. Start Minecraft on the TV, then double-click **Play Minecraft at home** on your Desktop (the installer puts it there).
   Away from home, use **Play Minecraft away from home** (needs Tailscale, see above).
Works on Apple silicon and Intel Macs.

## Play from anywhere (Tailscale)
The server is never opened to the internet. Away from home, you connect through [Tailscale](https://tailscale.com), a free private network:
1. Install Tailscale on your PC (the launcher offers to do it with winget) and sign in with any Google, Microsoft or Apple account.
2. Colton shares the server computer with you from his Tailscale admin page. Open his invite link once and accept it.
3. Colton sends you the server address (looks like `name.tailXXXX.ts.net:25566`).
4. Double-click **Play Minecraft away from home**. The first time it asks for the address and saves it in `remote.txt`.

The server only runs while Minecraft is started from the TV, and it only lets in names Colton has whitelisted.

## What it installs
- Minecraft Java **26.3** with the **Fabric** loader, downloaded by [PortableMC](https://github.com/mindstorm38/portablemc) from Mojang and Fabric.
- Mods: **Sodium, Lithium, FerriteCore, ImmediatelyFast, Entity Culling** (speed), **Xaero's Minimap + World Map, Jade, AppleSkin** (map and info), plus Fabric API, downloaded from Modrinth and
  checked against the hashes in `mods.lock.json`.
- A private copy of Python (needed by the launcher), checked against a pinned hash.
- This repository contains only scripts and a download list. No Minecraft files or mods are stored here.

## Offline names
The home server runs in offline mode, so no Microsoft account is needed and any unused name works. This only works for the home server.
Minecraft is a trademark of Mojang AB. This project is not affiliated with Mojang or Microsoft.

## Troubleshooting
- **"The server isn't running yet"**: start Minecraft on the TV first, wait until it has loaded, then try again.
- **Can't connect though the TV game is running**: at home, check you're on the home Wi-Fi and any VPN is off. Away from home, use the **from anywhere** shortcut and check Tailscale says Connected and you accepted the invite.
- **Kicked with "not whitelisted"**: ask Colton to add your name.
- **Windows asks about the firewall**: allow it on private networks.
- **Install failed**: check your internet connection and run `Install.cmd` again; it keeps what it already downloaded.
- To change the server address, edit `server.txt`.
