extends Prop
## Doors, drawers and lids on the plant's furniture, chosen by `look`.

const WOOD := "#6d482a r0.5"
const CREAM := "#d6c9a2 r0.45"
## Kind, middle of the front, size, color, and what is inside.
const PARTS: Dictionary[String, Array] = {
	"icebox": [["door", Vector3(0, 1.15, 0.315), Vector3(0.7, 0.5, 0.03), WOOD, "A block of ice. It has a coin frozen in it."], ["door", Vector3(0, 0.47, 0.315), Vector3(0.7, 0.7, 0.03), WOOD, "Milk, butter, and a pie marked NOT YOURS."]],
	"counter": [["door", Vector3(-0.88, 0.44, 0.31), Vector3(0.55, 0.6, 0.02), CREAM, "Soap flakes and a scrub brush."], ["door", Vector3(-0.29, 0.44, 0.31), Vector3(0.55, 0.6, 0.02), CREAM, "Pipes, and a bucket under them."], ["door", Vector3(0.3, 0.44, 0.31), Vector3(0.55, 0.6, 0.02), CREAM, "Rags, all folded the same way."], ["door", Vector3(0.89, 0.44, 0.31), Vector3(0.55, 0.6, 0.02), CREAM, "Eleven cups. The twelfth hook is worn too."]],
	"desk": [["drawer", Vector3(-0.65, 0.615, 0.415), Vector3(0.38, 0.19, 0.4), WOOD, "Pencils, all sharpened."], ["drawer", Vector3(-0.65, 0.395, 0.415), Vector3(0.38, 0.19, 0.4), WOOD, "Pay slips. One is for \"Shaft 6\"."], ["drawer", Vector3(0.65, 0.615, 0.415), Vector3(0.38, 0.19, 0.4), WOOD, "A slide rule and a pipe."], ["drawer", Vector3(0.65, 0.395, 0.415), Vector3(0.38, 0.19, 0.4), WOOD, "Letters to the owners. None were sent."]],
	"footlocker": [["lid", Vector3(0, 0.42, -0.22), Vector3(0.8, 0.04, 0.44), "#3c4a35 r0.7", "Folded clothes and a letter from home."]],
	"chest": [["drawer", Vector3(0, 0.698, 0.455), Vector3(1.2, 0.1, 0.7), WOOD, "Drawings of the tower. Eighty-one floors."], ["drawer", Vector3(0, 0.462, 0.455), Vector3(1.2, 0.1, 0.7), WOOD, "Drawings of the basement. Nine levels."], ["drawer", Vector3(0, 0.226, 0.455), Vector3(1.2, 0.1, 0.7), WOOD, "Drawings of what is under that. The paper is blank, and heavily erased."]],
	"files": [["drawer", Vector3(0, 1.13, 0.31), Vector3(0.44, 0.27, 0.5), "#2a4a3c r0.4", "Steam, A to M."], ["drawer", Vector3(0, 0.83, 0.31), Vector3(0.44, 0.27, 0.5), "#2a4a3c r0.4", "Steam, N to Z."], ["drawer", Vector3(0, 0.53, 0.31), Vector3(0.44, 0.27, 0.5), "#2a4a3c r0.4", "Accidents. One folder, and it is empty."], ["drawer", Vector3(0, 0.23, 0.31), Vector3(0.44, 0.27, 0.5), "#2a4a3c r0.4", "Complaints about the noise, all from below."]],
	"stove": [["door", Vector3(0, 0.62, 0.29), Vector3(0.26, 0.22, 0.03), "#1c1d1c r0.5 m0.4", "Good coals. Somebody banked it an hour ago."]],
}

@export_enum("icebox", "counter", "desk", "footlocker", "chest", "files", "stove") var look := "counter"

var _open: Array[bool] = []
var _movers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	var parts: Array = PARTS[look]
	for i: int in parts.size():
		var one: Array = parts[i]
		var at: Vector3 = one[1]
		var size: Vector3 = one[2]
		var mover: Node3D
		var middle := Vector3.ZERO
		var made := BowlingAssembly.new()
		match String(one[0]):
			"door":
				mover = pivot(at - Vector3(size.x / 2.0, 0, 0))
				middle = Vector3(size.x / 2.0, 0, 0)
				made.rounded(size, 0.008, middle, one[3])
				made.cylinder(0.012, 0.09, Vector3(size.x - 0.05, 0, 0.03), PlantKit.BRASS)
			"drawer":
				mover = pivot(at)
				made.box(Vector3(size.x, size.y, 0.02), Vector3.ZERO, one[3])
				made.box(Vector3(0.1, 0.02, 0.02), Vector3(0, 0, 0.02), PlantKit.BRASS)
				for side: float in [-1.0, 1.0]:
					made.box(Vector3(0.012, size.y * 0.8, size.z), Vector3(side * (size.x / 2.0 - 0.03), 0, -size.z / 2.0), "#4a3220 r0.8")
				made.box(Vector3(size.x - 0.06, size.y * 0.45, size.z), Vector3(0, -size.y * 0.15, -size.z / 2.0), "#cfc6ac r0.9")
			"lid":
				mover = pivot(at)
				middle = Vector3(0, 0, size.z / 2.0)
				made.rounded(size, 0.01, middle, one[3])
				made.box(Vector3(size.x - 0.1, 0.004, size.z - 0.08), middle + Vector3(0, -0.021, 0), "#c9c0a4 r0.9")
		part(made.build(), Vector3.ZERO, mover).visibility_range_end = 20.0
		if String(one[0]) != "drawer":
			var dark := "#ff7a2c r0.6 g1.4" if look == "stove" else "#17120d r0.9"
			var lid := String(one[0]) == "lid"
			part(Blocks.box_mesh(Vector3(size.x - 0.03, 0.002 if lid else size.y - 0.03, size.z - 0.03 if lid else 0.004), dark), at + (Vector3(0, -0.012, size.z / 2.0) if lid else Vector3(0, 0, -0.012))).visibility_range_end = 20.0
		_movers.append(mover)
		_open.append(false)
		var reach := Vector3(size.x, size.y, 0.06) if String(one[0]) != "lid" else Vector3(size.x, 0.1, size.z)
		_handles.append(handle(_prompt(i, false), reach, middle, func(_player: Player) -> void: _swing(i, not _open[i]), mover))


func capture() -> Variant:
	return _open.duplicate()


func restore(state: Variant) -> void:
	for i: int in mini(_open.size(), (state as Array).size()):
		if state[i]:
			_swing(i, true, true)


func _prompt(i: int, now: bool) -> String:
	var noun := {"door": "door", "drawer": "drawer", "lid": "footlocker"}[String(PARTS[look][i][0])] as String
	return ("Close the " if now else "Open the ") + ("stove" if look == "stove" else noun)


func _swing(i: int, now: bool, quietly := false) -> void:
	_open[i] = now
	_handles[i].prompt = _prompt(i, now)
	var one: Array = PARTS[look][i]
	var what := "position:z" if one[0] == "drawer" else ("rotation:x" if one[0] == "lid" else "rotation:y")
	var to := 0.0
	match String(one[0]):
		"drawer":
			to = (one[1] as Vector3).z + (0.3 if now else 0.0)
		"door":
			to = -1.8 if now else 0.0
		"lid":
			to = -1.4 if now else 0.0
	if quietly:
		_movers[i].set_indexed(what, to)
		return
	create_tween().tween_property(_movers[i], what, to, 0.35).set_trans(Tween.TRANS_SINE)
	if look == "stove":
		sound("plant_door_open" if now else "plant_door_close", one[1], -14.0, 1.5)
	elif one[0] == "drawer":
		sound("drawer_open" if now else "drawer_close", one[1], -8.0)
	else:
		sound("bowling_locker_open" if now else "bowling_locker_close", one[1], -14.0, 0.85)
	if now:
		Captions.say(self, one[4])
