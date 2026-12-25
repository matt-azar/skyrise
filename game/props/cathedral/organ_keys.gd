class_name CathedralOrganKeys
extends Node3D
## One keyboard of the great organ: a manual of 61 keys, or the pedalboard of 32. The origin is the middle of
## its front edge, level with the naturals' tops. The player is on +Z.

const LOW := 36
const PITCH := 0.0236 # From one natural to the next.
const NATURAL := Vector3(0.0223, 0.018, 0.14)
const SHARP := Vector3(0.0116, 0.018, 0.09)
const PEDAL_PITCH := 0.0625
const PEDAL_NATURAL := Vector3(0.026, 0.03, 0.56)
const PEDAL_SHARP := Vector3(0.026, 0.045, 0.17)
const DIP := 0.06 # Radians.
const PEDAL_DIP := 0.032
const SPEED := 17.0

## The pedalboard's row, laid out like the keys but for feet.
@export var feet := false

var high := 96

var _naturals: MultiMesh
var _sharps: MultiMesh
var _places: Array[Vector3] = [] # x, how far back, and the number in its own row.
var _angles := PackedFloat32Array()
var _down: Dictionary[int, bool] = {}


func _init(for_feet := false) -> void:
	feet = for_feet
	high = 67 if feet else 96


func _ready() -> void:
	var naturals := 0
	for note: int in range(LOW, high + 1):
		naturals += int(not PianoKeys.is_black(note))
	_naturals = _row(natural(), "#8a6a45 r0.55" if feet else "#e9e0c8 r0.3", naturals)
	_sharps = _row(sharp(), "#1d1512 r0.4" if feet else "#120e0c r0.35", high - LOW + 1 - naturals)
	_angles.resize(high - LOW + 1)
	var pitch := PEDAL_PITCH if feet else PITCH
	var left := -naturals * pitch / 2.0
	var white := 0
	var black := 0
	for note: int in range(LOW, high + 1):
		if PianoKeys.is_black(note):
			_places.append(Vector3(left + white * pitch, 0, black))
			black += 1
		else:
			_places.append(Vector3(left + (white + 0.5) * pitch, 0, white))
			white += 1
	for note: int in range(LOW, high + 1):
		_place(note)
	set_process(false)


func natural() -> Vector3:
	return PEDAL_NATURAL if feet else NATURAL


func sharp() -> Vector3:
	return PEDAL_SHARP if feet else SHARP


func _row(size: Vector3, paint: String, count: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Blocks.rounded_mesh(size, 0.005 if feet else 0.0015, paint)
	many.instance_count = count
	many.custom_aabb = AABB(Vector3(-0.62, -0.1, -0.7), Vector3(1.24, 0.2, 0.8)) if feet else AABB(Vector3(-0.44, -0.05, -0.17), Vector3(0.88, 0.09, 0.19))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 12.0
	add_child(node)
	return many


func _place(note: int) -> void:
	(_sharps if PianoKeys.is_black(note) else _naturals).set_instance_transform(int(_places[note - LOW].z), at(note))


## The middle of a key as it is now, in this node's space.
func at(note: int) -> Transform3D:
	var i := note - LOW
	var black := PianoKeys.is_black(note)
	var size := sharp() if black else natural()
	var turn := Basis(Vector3.RIGHT, _angles[i])
	var hinge := Vector3(_places[i].x, (0.03 if feet else 0.0105) - size.y / 2.0 if black else -size.y / 2.0, -natural().z - 0.05)
	return Transform3D(turn, hinge + turn * Vector3(0, 0, 0.05 + size.z / 2.0))


## The top of a key, a little behind the front of it. For lights and letters.
func top(note: int, back := 0.03) -> Vector3:
	var size := sharp() if PianoKeys.is_black(note) else natural()
	return at(note) * Vector3(0, size.y / 2.0 + 0.0006, size.z / 2.0 - back)


func set_down(note: int, down: bool) -> void:
	if note < LOW or note > high or _down.has(note) == down:
		return
	if down:
		_down[note] = true
	else:
		_down.erase(note)
	set_process(true)


func is_down(note: int) -> bool:
	return _down.has(note)


func _process(delta: float) -> void:
	var dip := PEDAL_DIP if feet else DIP
	var moving := false
	for i: int in _angles.size():
		var wanted := dip if _down.has(i + LOW) else 0.0
		if not is_equal_approx(_angles[i], wanted):
			_angles[i] = move_toward(_angles[i], wanted, dip * SPEED * delta)
			_place(i + LOW)
			moving = true
	if not moving:
		set_process(false)


## The key under a point in this node's space, or -1.
func note_at(point: Vector3) -> int:
	if point.z > 0.012 or point.z < -natural().z:
		return -1
	var pitch := PEDAL_PITCH if feet else PITCH
	var found := -1
	for i: int in _places.size():
		var away := absf(point.x - _places[i].x)
		if PianoKeys.is_black(i + LOW):
			if away < sharp().x / 2.0 + 0.001 and point.z < sharp().z - natural().z:
				return i + LOW
		elif away <= pitch / 2.0:
			found = i + LOW
	return found
