#!/usr/bin/env bash
# Pictures of the chase without loading the floor, by software rendering.
#   tools/moby/chase_pictures.sh whale [front,eye]   The whale alone
#   tools/moby/chase_pictures.sh sea [day1_beside]   Moments of the chase
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/../../scripts/common.sh"
isolate
import_project
export OUT="$root/out/chase"
mkdir -p "$OUT" && touch "$root/out/.gdignore"
[[ -z "${2:-}" ]] || export ONLY="$2"
xvfb-run -a -s "-screen 0 ${SKYRISE_SIZE:-960x540}x24" "$godot" --path "$root" --audio-driver Dummy --resolution "${SKYRISE_SIZE:-960x540}" \
	"res://tools/moby/chase_$1_pictures.tscn" 2>&1 | grep -vE '^$|^Godot|^Vulkan|llvmpipe' || true
