#!/bin/bash
# Couch Minecraft installer for Mac. Everything is downloaded from the official sources and installed INSIDE THIS FOLDER
# (no admin password, nothing is installed system-wide). Re-running it is safe.
# Usage: double-click, or  ./Install-Mac.command [PlayerName]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
NAME="${1:-}"

step() { printf '\n== %s\n' "$1"; }
fail() { printf '\nERROR: %s\n' "$1" >&2; exit 1; }

case "$(uname -m)" in
  arm64) ARCH=arm64 ;;
  x86_64) ARCH=x86_64 ;;
  *) fail "Unsupported Mac processor: $(uname -m)" ;;
esac

TMP="$ROOT/_download"
mkdir -p "$TMP"

# download <url> <dest> <algo: 256|512> <expected hash>
download() {
  curl -fL --retry 3 -sS -o "$2" "$1"
  local got
  got="$(shasum -a "$3" "$2" | awk '{print $1}')"
  if [ "$got" != "$(echo "$4" | tr 'A-F' 'a-f')" ]; then rm -f "$2"; fail "Checksum mismatch for $1"; fi
}
# read a value out of a lock file without needing Python yet
json_get() { /usr/bin/plutil -extract "$2" raw -o - "$1"; }

PY="$ROOT/python/bin/python3"

step "1/5 Private copy of Python (about 20 MB)"
if [ ! -x "$PY" ]; then
  URL="$(json_get mac.lock.json "python.$ARCH.url")"
  SHA="$(json_get mac.lock.json "python.$ARCH.sha256")"
  download "$URL" "$TMP/python.tar.gz" 256 "$SHA"
  rm -rf "$ROOT/python"
  tar -xzf "$TMP/python.tar.gz" -C "$ROOT"
fi
echo "   $("$PY" --version)"

step "2/5 The Minecraft launcher library"
if [ ! -d "$ROOT/lib/portablemc" ]; then
  FILE="$(json_get mac.lock.json "portablemc.$ARCH.file")"
  URL="$(json_get mac.lock.json "portablemc.$ARCH.url")"
  SHA="$(json_get mac.lock.json "portablemc.$ARCH.sha256")"
  download "$URL" "$TMP/$FILE" 256 "$SHA"
  rm -rf "$ROOT/lib"; mkdir -p "$ROOT/lib"
  unzip -q "$TMP/$FILE" -d "$ROOT/lib"
fi

step "3/5 Performance mods (checked against known hashes)"
mkdir -p "$ROOT/game/mods"
"$PY" - <<'PYEOF'
import hashlib, json, os, sys, urllib.request
root = os.getcwd()
lock = json.load(open(os.path.join(root, 'mods.lock.json')))
for m in lock['mods']:
    dest = os.path.join(root, 'game', 'mods', m['file'])
    if os.path.exists(dest) and hashlib.sha512(open(dest, 'rb').read()).hexdigest() == m['sha512'].lower():
        print('   have ', m['file']); continue
    req = urllib.request.Request(m['url'], headers={'User-Agent': 'couch-minecraft-installer'})
    data = urllib.request.urlopen(req, timeout=120).read()
    if hashlib.sha512(data).hexdigest() != m['sha512'].lower():
        sys.exit('Checksum mismatch for ' + m['file'])
    open(dest, 'wb').write(data); print('   got  ', m['file'])
PYEOF

step "4/5 Minecraft itself + the Fabric loader + Java (downloaded by the launcher from Mojang / Fabric, about 500 MB)"
MC="$("$PY" -c "import json; l=json.load(open('mods.lock.json')); print(l['loader']+':'+l['minecraft'])")"
PYTHONPATH="$ROOT/lib" "$PY" -m portablemc --main-dir "$ROOT/game" start --dry "$MC" -u Player || fail "Minecraft download failed. Check the internet connection and run this again."

step "5/5 Player name"
if [ -n "$NAME" ]; then printf '%s\n' "$NAME" > name.txt
elif [ ! -f name.txt ]; then
  read -r -p "Pick your Minecraft name (letters and numbers, no spaces): " N
  printf '%s\n' "${N:-Player}" > name.txt
fi
chmod +x "$ROOT"/*.command "$ROOT"/play-mac.sh 2>/dev/null || true
rm -rf "$TMP"

step "Desktop launchers (with icons)"
make_launcher() {  # <desktop name> <mode> <icon png>
  local f="$HOME/Desktop/$1.command"
  printf '#!/bin/bash\nexec "%s/play-mac.sh" %s\n' "$ROOT" "$2" > "$f" 2>/dev/null && chmod +x "$f" || { echo "   (could not write to the Desktop; use the .command files in this folder instead)"; return 0; }
  if [ -f "$ROOT/icons/$3" ]; then
    /usr/bin/osascript -l JavaScript -e "ObjC.import('AppKit'); var img=\$.NSImage.alloc.initWithContentsOfFile('$ROOT/icons/$3'); \$.NSWorkspace.sharedWorkspace.setIconForFileOptions(img, '$f', 0); \$.NSFileManager.defaultManager.setAttributesOfItemAtPathError(\$({NSFileExtensionHidden: true}), '$f', \$());" >/dev/null 2>&1 || true
  fi
  echo "   $f"
}
make_launcher "Play Minecraft at home" home couch-home.png
make_launcher "Play Minecraft away from home" remote couch-anywhere.png
printf '\nAll done. Double-click "Play Minecraft at home" on your Desktop to play.\n'
printf '(Start Minecraft on the TV first - the server only runs while the TV game is running.)\n'
