class_name LibHallEcho
extends Prop
## A brass star in the gallery's floor. A clap here comes back from the far end of the
## room, 38 meters away, and again from this one, softer each time.

const FAR := Vector3(37, 2.0, -6) ## The far end of the room.
const NEAR := Vector3(-1.5, 2.0, 0)
const THERE_AND_BACK := 0.22 ## Seconds.

var _busy := false


func _ready() -> void:
	handle("Clap your hands", Vector3(0.9, 0.12, 0.9), Vector3(0, 0.04, 0), func(_player: Player) -> void: clap())


func clap() -> void:
	if _busy:
		return
	_busy = true
	sound("lib_hall_clap", Vector3(0, 1.3, 0), -4.0)
	for i: int in 4:
		await get_tree().create_timer(THERE_AND_BACK).timeout
		sound("lib_hall_clap", FAR if i % 2 == 0 else NEAR, -6.0 - i * 6.0, 0.98 - i * 0.02)
	_busy = false
