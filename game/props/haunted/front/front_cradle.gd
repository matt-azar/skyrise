class_name HauntedFrontCradle
extends HauntedProp
## A hooded cradle that rocks by itself until somebody comes near. Rocked by
## hand, a voice upstairs hushes it. The blanket is warm.

const NEAR := 2.7
const CURVE := 0.5

var _bed: Node3D
var _voice: Voice
var _size := 0.0
var _phase := 0.0
var _was := 0.0


func _ready() -> void:
	_bed = pivot(Vector3.ZERO)
	var wood := "haunted_wood"
	for end: float in [-1.0, 1.0]:
		var rocker: Array[Vector3] = []
		for i: int in 13:
			var turn := lerpf(-0.62, 0.62, i / 12.0)
			rocker.append(Vector3(sin(turn) * CURVE, CURVE - cos(turn) * CURVE + 0.016, end * 0.33))
		tube(rocker, 0.017, wood, _bed)
		var high := 0.32 if end > 0.0 else 0.52
		part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.17, 0.1), Vector2(0.17, 0.1), Vector2(0.24, 0.1 + high * 0.8), Vector2(0.12, 0.1 + high), Vector2(-0.12, 0.1 + high), Vector2(-0.24, 0.1 + high * 0.8)]), 0.022, Blocks.material(wood)), Vector3(0, 0, end * 0.4), _bed)
	for side: float in [-1.0, 1.0]:
		var wall := box(Vector3(0.018, 0.3, 0.8), Vector3(side * 0.205, 0.24, 0), wood, _bed)
		wall.rotation.z = -side * 0.22
		rounded(Vector3(0.035, 0.03, 0.84), 0.01, Vector3(side * 0.238, 0.395, 0), wood, _bed)
		var hood := box(Vector3(0.018, 0.26, 0.3), Vector3(side * 0.19, 0.53, -0.27), wood, _bed)
		hood.rotation.z = side * 0.42
	box(Vector3(0.28, 0.018, 0.32), Vector3(0, 0.63, -0.27), wood, _bed)
	box(Vector3(0.34, 0.02, 0.78), Vector3(0, 0.11, 0), wood, _bed)
	rounded(Vector3(0.36, 0.11, 0.74), 0.05, Vector3(0, 0.22, 0.01), "dust_sheet", _bed)
	rounded(Vector3(0.24, 0.08, 0.16), 0.035, Vector3(0, 0.29, -0.26), "dust_sheet", _bed)
	rounded(Vector3(0.39, 0.09, 0.46), 0.04, Vector3(0, 0.27, 0.13), "haunted_velvet_plum", _bed)
	_voice = Voice.add_to(self, Vector3(0, 0.8, 0), -4.0)
	handle("Rock the cradle", Vector3(0.6, 0.6, 0.95), Vector3(0, 0.4, 0), rock)


func rock(_by: Player = null) -> void:
	_size = 0.17
	if not _voice.is_speaking():
		_voice.speak("haunted_front/lullaby")


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null:
		return
	var away := house.distance(global_position)
	if away > 12.0:
		return
	var alone := away > NEAR and house.player_place() == "gallery" and not house.is_at_peace()
	_size = move_toward(_size, 0.07 if alone else 0.0, delta * 0.045)
	if _size <= 0.001:
		return
	_phase += delta * 2.7
	var turn := sin(_phase) * _size
	_bed.rotation.z = turn
	_bed.position = Vector3(-turn * CURVE, 0, 0) # It rolls on its rockers.
	if signf(turn) != signf(_was) and _size > 0.03:
		sound("haunted_front_creak", Vector3(0, 0.1, 0), -25.0, 1.6 if turn > 0.0 else 1.45)
	_was = turn
