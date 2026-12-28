#!/usr/bin/env bash
# Takes pictures without a graphics card, by software rendering.
#   .claude/skills/cloud/picture.sh TEXT [DIR]   Views in data/views.json and data/finale/views with TEXT in their name
# TEXT may be several with commas between, which starts the game only once.
# DIR defaults to out/shots. SKYRISE_SIZE sets the size (default 960x540).
# SKYRISE_GRAPHICS=low draws them as that setting does.
set -euo pipefail
root="$(cd "$(dirname "$(readlink -f "$0")")/../../.." && pwd)"
[[ $# -ge 1 && "$1" != -* ]] || { echo "Usage: picture.sh TEXT [DIR]" >&2; exit 2; }
source "$root/scripts/common.sh"
isolate
import_project
out="$(realpath -m "${2:-$root/out/shots}")"
mkdir -p "$root/out" && touch "$root/out/.gdignore"
size="${SKYRISE_SIZE:-960x540}"
# Starting on the views' own floor saves rendering the lobby first.
read -r level finale <<<"$(python3 -c 'import glob, json, sys
every = json.load(open(sys.argv[1] + "/views.json"))["shots"] + [view for path in glob.glob(sys.argv[1] + "/finale/views/*.json") for view in json.load(open(path))]
views = [view for view in every if any(part in view["name"] for part in sys.argv[2].split(","))]
print(views[0]["level"] if views else 1, ("--finale" + (" --next" if views[0].get("next") else "")) if views and views[0].get("finale") else "")' "$root/data" "$1")"
status=0
log="$(mktemp)"
trap 'rm -f "$log" "$log.pid"' EXIT
# Only the game is ended, never xvfb-run, which then closes its screen. A game that
# is stuck, or left behind, would hold up whatever waits for the pictures.
trap 'kill -9 "$(cat "$log.pid" 2>/dev/null)" 2>/dev/null; wait; exit 143' TERM INT HUP
xvfb-run -a -s "-screen 0 ${size}x24" bash -c '
	log="$1"; shift
	"$@" >"$log" 2>&1 &
	game=$!
	echo "$game" >"$log.pid"
	saved=0
	while kill -0 "$game" 2>/dev/null; do
		sleep 1
		grep -q "^shots saved" "$log" && saved=$((saved + 1))
		if [[ $saved -ge 90 || $SECONDS -ge ${SKYRISE_PICTURE_LIMIT:-3600} ]]; then
			echo "picture.sh: the game was stuck and has been ended" >>"$log"
			kill -9 "$game"
			wait "$game" 2>/dev/null
			[[ $saved -gt 0 ]]
			exit
		fi
	done
	wait "$game"' _ "$log" \
	"$godot" --path "$root" --audio-driver Dummy --resolution "$size" \
	-- --new --level="$level" $finale --quick --shots="$out" --only="$1" ${SKYRISE_GRAPHICS:+--graphics="$SKYRISE_GRAPHICS"} &
wait $! || status=$?
grep -E '^shot |^shots:|^picture.sh:|SCRIPT ERROR|changed since' -A1 "$log" || true
[[ $status -eq 0 ]] || tail -20 "$log" >&2
exit "$status"
