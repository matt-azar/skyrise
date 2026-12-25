# Shared by the scripts here. Source it; do not run it.
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
godot="${GODOT:-godot}"
if ! command -v "$godot" >/dev/null; then
	echo "Godot 4.7 is needed on PATH as 'godot', or set GODOT to its path." >&2
	exit 1
fi

source "$root/scripts/heavy"

# Stops an automated run when the disk is too full for it. A first import needs most.
# ./play never asks, so Matt can always play.
room() {
	local need=1
	[[ -e "$root/.godot/skyrise-imported" || -d "$root/.godot/imported" ]] || need=6
	"$root/scripts/disk" --need="$need" || exit 1
}

# Keeps automated runs away from the player's save, settings and shader cache.
isolate() {
	take_turn "$(basename "$0")"
	room
	export XDG_DATA_HOME="${SKYRISE_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/skyrise}/data"
	mkdir -p "$XDG_DATA_HOME"
}

# Runs a command on one processor. To unwrap a mesh, Godot starts a thread for each
# processor and stops them again, and now and then it waits forever for one to
# stop. With one processor that is very unlikely, and small meshes go as fast.
on_one_core() {
	local core=$((RANDOM % $(nproc)))
	if taskset -c "$core" true 2>/dev/null; then
		taskset -c "$core" "$@"
	else
		"$@"
	fi
}

# Registers classes and imports assets when a script, scene or asset is new.
# Godot reports a faulty model or picture once, imports the rest and still ends
# well. So errors that are gone when it looks again don't count.
# Returns 1 if Godot failed, and 2 if it finished but its errors stay.
import_project() {
	local stamp="$root/.godot/skyrise-imported" log="$root/.godot/skyrise-import.log"
	[[ ! -e "$stamp" || -n "$(find "$root" -path "$root/.godot" -prune -o -path "$root/.git" -prune -o \
			-type f \( -name '*.gd' -o -name '*.png' -o -name '*.jpg' -o -name '*.gltf' -o -name '*.glb' -o -name '*.ogg' -o -name '*.hdr' -o -name '*.exr' -o -name '*.lmbake' \
			-o -name '*.gdshader' -o -name '*.webp' -o -name project.godot \) -newer "$stamp" -print -quit)" ]] || return 0
	# Godot can leak a few things as it quits, which does no harm.
	local errors='^(SCRIPT )?ERROR(?!: (\d+ resources still in use|Pages in use exist|\d+ RID allocations of type .* leaked)( at exit)?)'
	local code try
	mkdir -p "$root/.godot"
	: >"$log"
	for try in 1 2; do
		code=0
		"$godot" --headless --path "$root" --import >"$log.part" 2>&1 || code=$?
		cat "$log.part" >>"$log"
		if ((code == 0)) && ! grep -qP "$errors" "$log.part"; then
			rm -f "$log.part"
			touch "$stamp"
			# Light was once imported for each floor, 2.5 GB in all. Godot never clears that.
			compgen -G "$root/floors/*/light.exr" >/dev/null || rm -f -- "$root"/.godot/imported/light.exr-*
			return 0
		fi
	done
	grep -P -A1 "$errors" "$log.part" >&2 || tail -n 20 "$log.part" >&2
	rm -f "$log.part"
	if ((code != 0)); then
		echo "Importing the game's files failed: Godot stopped with exit code $code. Everything it said is in $log" >&2
		return 1
	fi
	echo "Godot imported the game's files, but with the errors above. Everything it said is in $log" >&2
	return 2
}
