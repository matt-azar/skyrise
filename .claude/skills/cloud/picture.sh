#!/usr/bin/env bash
# Takes pictures without a graphics card, by software rendering.
#   .claude/skills/cloud/picture.sh TEXT [DIR]   Views in data/views.json with TEXT in their name
# TEXT may be several with commas between, which starts the game only once.
# DIR defaults to out/shots. SKYRISE_SIZE sets the size (default 960x540).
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
level="$(python3 -c 'import json, sys
views = [view for view in json.load(open(sys.argv[1]))["shots"] if any(part in view["name"] for part in sys.argv[2].split(","))]
print(views[0]["level"] if views else 1)' "$root/data/views.json" "$1")"
status=0
log="$(xvfb-run -a -s "-screen 0 ${size}x24" "$godot" --path "$root" --audio-driver Dummy --resolution "$size" \
	-- --new --level="$level" --quick --shots="$out" --only="$1" 2>&1)" || status=$?
grep -E '^shot|^shots:|SCRIPT ERROR|changed since' -A1 <<<"$log" || true
[[ $status -eq 0 ]] || tail -20 <<<"$log" >&2
exit "$status"
