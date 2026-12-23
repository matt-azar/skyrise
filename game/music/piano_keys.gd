class_name PianoKeys
extends Node3D
## Eighty-eight keys that go down. The origin is the middle of the keyboard, at
## the front edge and level with the white keys' tops. The player sits on +Z.

const WHITE := Vector3(0.0225, 0.02, 0.15)
const BLACK := Vector3(0.0115, 0.02, 0.095)
const PITCH := 0.0236 # From one white key to the next.
const LIFT := 0.011 # How far black keys stand up.
const WIDE := 52 * PITCH
const DIP := 0.062 # Radians a pressed key turns.
const SPEED := 16.0

signal struck(note: int, force: float)
signal released(note: int)

var _whites: MultiMesh
var _blacks: MultiMesh
var _angles := PackedFloat32Array()
var _down: Dictionary[int, bool] = {}
var _places: Array[Vector3] = []


static func is_black(note: int) -> bool:
	return (note % 12) in [1, 3, 6, 8, 10]


func _ready() -> void:
	_whites = _keys(WHITE, "#efe9da r0.28", 52)
	_blacks = _keys(BLACK, "#0c0b0b r0.32", 36)
	_angles.resize(88)
	var white := 0
	var black := 0
	for note: int in range(PianoVoice.LOW, PianoVoice.HIGH + 1):
		if is_black(note):
			_places.append(Vector3(-WIDE / 2.0 + white * PITCH, LIFT, black))
			black += 1
		else:
			_places.append(Vector3(-WIDE / 2.0 + (white + 0.5) * PITCH, 0, white))
			white += 1
	for note: int in range(PianoVoice.LOW, PianoVoice.HIGH + 1):
		_place(note)
	set_process(false)


func _keys(size: Vector3, paint: String, count: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Blocks.rounded_mesh(size, 0.0016, paint)
	many.instance_count = count
	many.custom_aabb = AABB(Vector3(-WIDE / 2.0, -0.06, -0.17), Vector3(WIDE, 0.1, 0.19))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	return many


## Keys turn about a point behind their backs, out of sight.
func _place(note: int) -> void:
	var i := note - PianoVoice.LOW
	var place := _places[i]
	var size := BLACK if is_black(note) else WHITE
	var turn := Basis(Vector3.RIGHT, _angles[i])
	var hinge := Vector3(place.x, place.y - size.y / 2.0, -WHITE.z - 0.05)
	var middle := Vector3(0, 0, 0.05 + size.z / 2.0)
	var many := _blacks if is_black(note) else _whites
	many.set_instance_transform(int(place.z), Transform3D(turn, hinge + turn * middle))


func press(note: int, force := 0.6) -> void:
	if note < PianoVoice.LOW or note > PianoVoice.HIGH:
		return
	_down[note] = true
	set_process(true)
	struck.emit(note, force)


func release(note: int) -> void:
	if _down.erase(note):
		set_process(true)
		released.emit(note)


func release_all() -> void:
	for note: int in _down.keys():
		release(note)


func is_down(note: int) -> bool:
	return _down.has(note)


## How far a key has moved, from 0 to 1.
func depth(note: int) -> float:
	return _angles[note - PianoVoice.LOW] / DIP


func _process(delta: float) -> void:
	var moving := false
	for i: int in 88:
		var wanted := DIP if _down.has(i + PianoVoice.LOW) else 0.0
		if not is_equal_approx(_angles[i], wanted):
			_angles[i] = move_toward(_angles[i], wanted, DIP * SPEED * delta)
			_place(i + PianoVoice.LOW)
			moving = moving or not is_equal_approx(_angles[i], wanted)
	if not moving:
		set_process(false)


## The key under a point in this node's space, or -1.
func note_at(point: Vector3) -> int:
	if absf(point.x) > WIDE / 2.0 or point.z > 0.01 or point.z < -WHITE.z:
		return -1
	if point.z < BLACK.z - WHITE.z:
		for i: int in 88:
			if is_black(i + PianoVoice.LOW) and absf(point.x - _places[i].x) < BLACK.x / 2.0 + 0.001:
				return i + PianoVoice.LOW
	var white := clampi(int((point.x + WIDE / 2.0) / PITCH), 0, 51)
	for i: int in 88:
		if not is_black(i + PianoVoice.LOW) and int(_places[i].z) == white:
			return i + PianoVoice.LOW
	return -1
