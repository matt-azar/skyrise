extends Prop
## Four doors in a row against a wall. None of them leads anywhere.

const STEP := 1.02
const SIZE := Vector2(0.84, 2.02)
const PAINT := "#dfe4dc r0.45"
const KNOCKS: Array[int] = [1, 3, 2]

var _leaves: Array[Node3D] = []
var _open: Array[bool] = [false, false, false, false]
var _handles: Array[Interactable] = []
var _inner: Array[Node3D] = []
var _depth := 0
var _knocked := 0
var _busy := false


func _ready() -> void:
	for i: int in 4:
		var x := (i - 1.5) * STEP
		var leaf := pivot(Vector3(x - SIZE.x / 2.0, 0.03, 0.09))
		if i == 2: # Hung by its top edge.
			leaf.position = Vector3(x, 0.03 + SIZE.y, 0.09)
		_leaves.append(leaf)
		var middle := Vector3(SIZE.x / 2.0, SIZE.y / 2.0, 0) if i != 2 else Vector3(0, -SIZE.y / 2.0, 0)
		_door(SIZE, middle, leaf)
		if i == 1:
			_nest(x)
		_handles.append(handle("", Vector3(SIZE.x, SIZE.y, 0.08), Vector3(x, SIZE.y / 2.0 + 0.03, 0.1), func(_player: Player) -> void: _use(i)))
		_handles[i].name = "Door%d" % (i + 1)
	_name()


func _door(size: Vector2, middle: Vector3, on: Node3D) -> void:
	rounded(Vector3(size.x, size.y, 0.036), 0.005, middle, PAINT, on)
	for y: float in [-0.23, 0.22]:
		rounded(Vector3(size.x * 0.66, size.y * 0.36, 0.044), 0.012, middle + Vector3(0, y * size.y, 0), "#cfd6cd r0.5", on)
	var knob := middle + Vector3(size.x * 0.42, -size.y * 0.02, 0.05)
	ball(0.026 * minf(1.0, size.y), knob, WhiteRoomKit.GOLD, on)
	cylinder(0.009 * minf(1.0, size.y), 0.035, knob - Vector3(0, 0, 0.018), WhiteRoomKit.GOLD, on).rotation.x = PI / 2.0


## Behind the second door is a smaller door, and so on.
func _nest(x: float) -> void:
	var size := SIZE
	for k: int in 3:
		size *= 0.68
		box(Vector3(size.x + 0.06, size.y + 0.05, 0.01), Vector3(x, 0.03 + size.y / 2.0, 0.017 + k * 0.003), "#b9c2ba r0.6")
		var leaf := pivot(Vector3(x - size.x / 2.0, 0.03, 0.057 - k * 0.011))
		var flat := pivot(Vector3.ZERO, leaf)
		flat.scale.z = 0.2
		_door(size, Vector3(size.x / 2.0, size.y / 2.0, 0), flat)
		_inner.append(leaf)


func _name() -> void:
	_handles[0].prompt = "Close the door" if _open[0] else "Open the door"
	_handles[1].prompt = "Open the door" if _depth == 0 else "Close the doors" if _depth > 3 else "Open the door behind the door"
	_handles[2].prompt = "Let the door down" if _open[2] else "Open the door"
	_handles[3].prompt = "Knock"


func _use(i: int) -> void:
	if _busy:
		return
	match i:
		0:
			_swing(0, not _open[0])
			if _open[0]:
				Captions.say(self, "Wall. The door is very well made.", 3.5)
		1:
			_deeper()
		2:
			_open[2] = not _open[2]
			sound("creak", Vector3(0.5, 1.8, 0.1), -12.0, 0.8)
			_leaves[2].create_tween().tween_property(_leaves[2], "rotation:x", -1.35 if _open[2] else 0.0, 0.9).set_trans(Tween.TRANS_SINE)
			if _open[2]:
				Captions.say(self, "The hinges are along the top. It is a very tall cat's door.", 4.0)
		3:
			_knock()
	_name()


func _swing(i: int, to: bool) -> void:
	_open[i] = to
	sound("door_open" if to else "door_close", _leaves[i].position + Vector3(0.4, 1, 0), -8.0)
	_leaves[i].create_tween().tween_property(_leaves[i], "rotation:y", -1.75 if to else 0.0, 0.8).set_trans(Tween.TRANS_SINE)


func _deeper() -> void:
	_depth += 1
	if _depth == 1:
		_swing(1, true)
	elif _depth <= 4:
		var leaf := _inner[_depth - 2]
		sound("door_open", leaf.position + Vector3(0.2, 0.5, 0), -10.0, 1.0 + _depth * 0.22)
		leaf.create_tween().tween_property(leaf, "rotation:y", -1.75 - _depth * 0.03, 0.6).set_trans(Tween.TRANS_SINE)
		if _depth == 4:
			Captions.say(self, "They stopped when their tools were too big.", 4.0)
	else:
		_depth = 0
		for leaf: Node3D in _inner:
			leaf.create_tween().tween_property(leaf, "rotation:y", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
		_swing(1, false)


## Something behind the wall answers, politely, with one more or one less.
func _knock() -> void:
	_busy = true
	var at := Vector3(1.5 * STEP, 1.4, 0.1)
	for k: int in 2:
		sound("hotel_knock", at, -8.0, 1.1)
		await get_tree().create_timer(0.55, false).timeout
	await get_tree().create_timer(1.8, false).timeout
	for k: int in KNOCKS[_knocked % KNOCKS.size()]:
		sound("hotel_knock", at + Vector3(0, 0, -0.6), -17.0, 0.78)
		await get_tree().create_timer(0.6, false).timeout
	if _knocked == 0:
		Captions.say(self, "There is nothing behind this door but the street, twenty floors down.", 5.0)
	fact("white_room_knock")
	_knocked += 1
	_busy = false
