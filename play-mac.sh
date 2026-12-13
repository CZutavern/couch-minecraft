#!/bin/bash
# Join the couch Minecraft server from a Mac.
#   play-mac.sh           join from the home Wi-Fi (server.txt)
#   play-mac.sh remote    join from anywhere through Tailscale (address in remote.txt, asked once)
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
PY="$ROOT/python/bin/python3"
GAME="$ROOT/game"
MODE="${1:-home}"

stop_here() { printf '\n'; for l in "$@"; do printf '%s\n' "$l"; done; printf '\n'; read -r -p "Press Return to close" _; exit 1; }

[ -x "$PY" ] || stop_here "Not installed yet - please double-click Install-Mac.command first."

HOST="$(head -n1 server.txt | tr -d '[:space:]')"
PORT=25565

if [ ! -f name.txt ]; then
  read -r -p "Pick your Minecraft name (letters and numbers, no spaces): " N
  printf '%s\n' "${N:-Player}" > name.txt
fi
NAME="$(head -n1 name.txt | tr -d '[:space:]')"

if [ "$MODE" = "remote" ]; then
  if [ ! -f remote.txt ]; then
    read -r -p "Paste the server address Colton sent you (like name.tailXXXX.ts.net:25566): " R
    [ -n "$R" ] || stop_here "No address given."
    printf '%s\n' "$R" > remote.txt
  fi
  ADDR="$(head -n1 remote.txt | tr -d '[:space:]')"
  case "$ADDR" in
    *:*) HOST="${ADDR%%:*}"; PORT="${ADDR##*:}" ;;
    *) HOST="$ADDR" ;;
  esac
fi

# Is the server up? (It only runs while Minecraft is started from the TV.)
if ! nc -z -G 6 "$HOST" "$PORT" >/dev/null 2>&1; then
  if [ "$MODE" = "remote" ]; then
    stop_here "Can't reach the server at $HOST:$PORT." \
      "- Is Minecraft running on the TV? The server only runs during a TV session." \
      "- Is Tailscale connected (menu bar icon), and did you accept Colton's invite?" \
      "- Wrong address? Delete remote.txt in this folder and try again."
  else
    stop_here "The Minecraft server isn't running yet." \
      "Start Minecraft on the TV first, wait for the game to load, then try again." \
      "(Make sure you are on the home Wi-Fi and any VPN is off. Away from home? Use the \"from anywhere\" shortcut.)"
  fi
fi

# Skip the first-run welcome screen and tutorial pop-ups so the auto-join isn't blocked.
mkdir -p "$GAME"
OPT="$GAME/options.txt"
if [ ! -f "$OPT" ]; then
  printf 'version:5023\nonboardAccessibility:false\ntutorialStep:none\nlang:en_us\n' > "$OPT"
else
  for kv in "onboardAccessibility:false" "tutorialStep:none"; do
    k="${kv%%:*}"
    if grep -q "^$k:" "$OPT"; then sed -i '' "s/^$k:.*/$kv/" "$OPT"; else printf '%s\n' "$kv" >> "$OPT"; fi
  done
fi

echo "Starting Minecraft as $NAME ..."
PYTHONPATH="$ROOT/lib" "$PY" -m portablemc --main-dir "$GAME" start fabric:26.3 -u "$NAME" \
  --join-server "$HOST" --join-server-port "$PORT" --jvm-arg=-Xmx3G
CODE=$?
if [ $CODE -ne 0 ]; then
  printf '\nMinecraft stopped with an error (code %s).\nIf the game says you are not whitelisted, ask Colton to add your name.\n' "$CODE"
  read -r -p "Press Return to close" _
fi
