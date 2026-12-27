extends MoonSuitsProp
## Four lockers for what is worn under a suit. The third was left open.

const WIDE := 0.32
const WORN: Array[Array] = [["liner", "f2efe4"], ["jacket", "8d9c86"], ["liner_2", "e6e2d2"], ["jacket_2", "6b4326"]]
const OPEN := deg_to_rad(-112.0)

var is_open: Array[bool] = [false, false, true, false]

var _doors: Array[Node3D] = []
var _clothes: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in 4:
		var x := (i - 1.5) * WIDE
		var hung := MoonSuitsModels.add(self, WORN[i][0] as String, Vector3(x, 1.47, 0.22), null, Color(WORN[i][1] as String))
		hung.rotation.y = PI / 2.0
		hung.scale = Vector3(0.48, 0.8, 0.7)
		_clothes.append(hung)
		var door := pivot(Vector3(x - 0.153, 0.078, 0.424))
		MoonSuitsModels.piece(self, MoonSuitsModels.ROOM % "locker_door", "Door", Vector3.ZERO, door)
		_doors.append(door)
		_handles.append(handle("", Vector3(0.30, 1.86, 0.05), Vector3(0.153, 0.93, 0.01), func(_player: Player) -> void: _swing(i, not is_open[i]), door))
		_swing(i, is_open[i], true)
	remember()


func _swing(which: int, now: bool, instant := false) -> void:
	is_open[which] = now
	_handles[which].prompt = "Close the locker" if now else "Open the locker"
	if now:
		_clothes[which].show()
	if instant:
		_clothes[which].visible = now
		_doors[which].rotation.y = OPEN if now else 0.0
		return
	sound("door_open" if now else "door_close", _doors[which].position + Vector3.UP, -14.0, 1.4)
	var turn := turn_to(_doors[which], "rotation:y", OPEN if now else 0.0, 0.45)
	if not now:
		turn.tween_callback(func() -> void: _clothes[which].visible = is_open[which])


func capture() -> Array:
	return is_open


func restore(state: Array) -> void:
	for i: int in mini(state.size(), 4):
		_swing(i, bool(state[i]), true)
