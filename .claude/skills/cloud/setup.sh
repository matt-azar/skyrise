#!/usr/bin/env bash
# Gets a cloud container ready: Godot 4.7.2, a software Vulkan driver, and the
# first import. Safe to run again. Never needed on dellpc.
#   .claude/skills/cloud/setup.sh
set -euo pipefail
root="$(cd "$(dirname "$(readlink -f "$0")")/../../.." && pwd)"
version=4.7.2-stable
if ! command -v godot >/dev/null; then
	folder="$HOME/.local/share/godot-$version"
	name="Godot_v${version}_linux.x86_64"
	mkdir -p "$folder"
	curl -fsSL -o "$folder/godot.zip" "https://github.com/godotengine/godot/releases/download/$version/$name.zip"
	unzip -qo "$folder/godot.zip" -d "$folder"
	rm "$folder/godot.zip"
	ln -sf "$folder/$name" /usr/local/bin/godot
fi
if ! ls /usr/share/vulkan/icd.d/lvp_icd*.json >/dev/null 2>&1 || ! command -v xvfb-run >/dev/null; then
	apt-get update -qq
	apt-get install -y -qq mesa-vulkan-drivers xvfb >/dev/null
fi
source "$root/scripts/common.sh"
isolate
import_project
echo "Ready: Godot $(godot --version)"
