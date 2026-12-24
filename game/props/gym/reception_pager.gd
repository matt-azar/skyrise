extends Prop
## Pager lamps. Press a name and it lights here and on the panel in the lounge,
## so that whoever it is knows to come to the desk.

const GROUP := &"gym_pagers"
const NAMES: Array[String] = ["OTIS", "COACH", "NADIA", "ROOSTER", "TOMI", "ABEL"]
const COLORS: Array[String] = ["#f1ece0", "#e4572e", "#1f57b8", "#d8407a", "#f2b632", "#3f8f5f"]

var on: Array = [false, false, false, false, false, false]

var _lamps: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	var plate := BowlingAssembly.new()
	plate.text("WANTED AT THE DESK", 0.02, Vector3(0, 0.166, 0.032 if not _on_wall() else 0.0415), GymClub.INK, "round")
	for i: int in NAMES.size():
		plate.text(NAMES[i], 0.0165, _at(i) + Vector3(0, -0.034, 0), GymClub.INK, "bold")
	part(plate.build(), Vector3.ZERO)
	for i: int in NAMES.size():
		_lamps.append(rounded(Vector3(0.075, 0.034, 0.016), 0.006, _at(i), COLORS[i] + " r0.3"))
		_handles.append(handle("", Vector3(0.12, 0.066, 0.04), _at(i) + Vector3(0, -0.008, 0.01), func(_player: Player) -> void: page(i)))
	_show()


func _on_wall() -> bool:
	return String(scene_file_path).contains("wall")


func _at(i: int) -> Vector3:
	return Vector3(-0.128 + (i % 3) * 0.128, 0.126 - (i / 3) * 0.066, 0.0325 if not _on_wall() else 0.042)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = (state as Array).duplicate()
	_show()


func page(i: int) -> void:
	var now: bool = not on[i]
	sound("switch", _at(i), -8.0, 1.2)
	if now:
		sound("pager_buzz", _at(i), -18.0)
	get_tree().call_group(GROUP, &"set_lamp", i, now)
	GymClub.tell(self, &"paged", {"who": NAMES[i], "on": now})


func set_lamp(i: int, now: bool) -> void:
	on[i] = now
	_show()


func _show() -> void:
	for i: int in NAMES.size():
		_lamps[i].material_override = Blocks.paint(COLORS[i] + " r0.3 g2.2") if on[i] else null
		_handles[i].prompt = ("Stop paging " if on[i] else "Page ") + NAMES[i].capitalize()
