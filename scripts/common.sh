# Shared by the scripts here. Source it; do not run it.
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
godot="${GODOT:-godot}"
if ! command -v "$godot" >/dev/null; then
	echo "Godot 4.7 is needed on PATH as 'godot', or set GODOT to its path." >&2
	exit 1
fi

# Keeps automated runs away from the player's save, settings and shader cache.
isolate() {
	export XDG_DATA_HOME="${SKYRISE_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/skyrise}/data"
	mkdir -p "$XDG_DATA_HOME"
}

# Registers classes and imports assets when a script, scene or asset is new.
import_project() {
	local stamp="$root/.godot/skyrise-imported"
	if [[ ! -e "$stamp" || -n "$(find "$root" -path "$root/.godot" -prune -o -path "$root/.git" -prune -o \
			-type f \( -name '*.gd' -o -name '*.png' -o -name '*.jpg' -o -name '*.gltf' -o -name '*.glb' -o -name '*.ogg' -o -name '*.hdr' \
			-o -name '*.gdshader' -o -name project.godot \) -newer "$stamp" -print -quit)" ]]; then
		local log
		# Godot can leak a few things as it quits, which does no harm.
		local errors='^(SCRIPT )?ERROR(?!: (\d+ resources still in use|Pages in use exist)( at exit)?)'
		if ! log="$("$godot" --headless --path "$root" --import 2>&1)" || grep -qP "$errors" <<<"$log"; then
			grep -P -A2 "$errors" <<<"$log" >&2 || echo "$log" >&2
			return 1
		fi
		touch "$stamp"
	fi
}
