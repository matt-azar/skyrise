#!/usr/bin/env bash
# Pictures of the wharf by software rendering, in out/town: places, or with ONLY=used its things in use.
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/../../scripts/common.sh"
isolate
import_project
export OUT="$root/out/town"
mkdir -p "$OUT" && touch "$root/out/.gdignore"
xvfb-run -a -s "-screen 0 960x540x24" "$godot" --path "$root" --audio-driver Dummy --resolution 960x540 \
	res://tools/moby/town_states.tscn -- --save-dir="$OUT/save" 2>&1 | grep -E 'shot|FAIL|ERROR' -A2 || true
