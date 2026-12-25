extends Prop
## Washing on a pulley line across the lane. It is hauled in and out from the fire escape.

const NEAR := Vector3(14.7, 4.17, -6.46)
const FAR := Vector3(13.22, 4.3, -11.46)
## Kind, width, height, color. The dress is the only thing up here that is dry.
const WASH: Array[Array] = [[0, 0.82, 0.8, "d9d4c6"], [3, 0.42, 0.62, "cfc6b0"], [0, 0.82, 0.8, "b9c2cf"], [1, 0.62, 1.05, "24386e"], [2, 0.5, 0.42, "3a3634"], [0, 0.82, 0.8, "e2dccc"], [4, 0.4, 0.62, "e8e0d0"]]
const STOPS := 4

var pulled := 1

var _load: Node3D
var _wheels: Array[Node3D] = []
var _cloths: Array[ShaderMaterial] = []


func _ready() -> void:
	remember()
	var sky := LullAlley.plan(self)
	var way := (FAR - NEAR).normalized()
	for side: float in [-1.0, 1.0]:
		var off := Vector3(0, side * 0.035, 0)
		var sag := (NEAR + FAR) / 2.0 + off - Vector3(0, 0.07, 0)
		part(Shapes.tube(PackedVector3Array([NEAR + off, NEAR.lerp(sag, 0.5) - Vector3(0, 0.02, 0), sag, sag.lerp(FAR + off, 0.5) - Vector3(0, 0.02, 0), FAR + off]), 0.004, Blocks.material("#a08a63 r0.95"), 5), Vector3.ZERO, sky)
	for end: Vector3 in [NEAR, FAR]:
		var wheel := pivot(end, sky)
		wheel.rotation.y = atan2(way.x, way.z) + PI / 2.0
		var disc := cylinder(0.042, 0.018, Vector3.ZERO, "#6f7376 r0.5 m0.7", wheel)
		disc.rotation.x = PI / 2.0
		_wheels.append(wheel)
	box(Vector3(0.05, 0.16, 0.05), FAR + Vector3(-0.02, 0, 0.0), "#2b2a2b r0.55 m0.6", sky)
	_load = pivot(Vector3.ZERO, sky)
	var along := 1.5
	for i: int in WASH.size():
		var piece: Array = WASH[i]
		var cloth := ShaderMaterial.new()
		cloth.shader = load("res://game/props/jazz_club/alley/washing.gdshader")
		cloth.set_shader_parameter(&"kind", piece[0])
		cloth.set_shader_parameter(&"cloth", Color(piece[3] as String))
		cloth.set_shader_parameter(&"seed", i * 2.3)
		_cloths.append(cloth)
		var sheet := QuadMesh.new()
		sheet.size = Vector2(piece[1], piece[2])
		sheet.center_offset = Vector3(0, -float(piece[2]) / 2.0, 0)
		sheet.subdivide_width = 14
		sheet.subdivide_depth = 8
		sheet.material = cloth
		along += float(piece[1]) * 0.36
		var node := part(sheet, NEAR + way * along - Vector3(0, 0.07 + 0.07 * sin(PI * along / 5.2), 0), _load)
		node.visibility_range_end = 0.0
		node.rotation.y = atan2(way.x, way.z) + PI / 2.0
		for side: float in [-1.0, 1.0]:
			rounded(Vector3(0.012, 0.055, 0.02), 0.003, node.position + way * side * float(piece[1]) * 0.18 + Vector3(0, 0.005, 0), "#a88a5c r0.9", _load).visibility_range_end = 10.0
		along += float(piece[1]) * 0.36 + 0.03
	handle("Haul the line", Vector3(0.4, 0.4, 0.4), _near(), func(_by: Player) -> void: haul())
	_place(true)


## Where the near pulley is, from the prop.
func _near() -> Vector3:
	return transform.affine_inverse() * NEAR


func haul() -> void:
	pulled = (pulled + 1) % STOPS
	sound("jazz_alley_pulley", _near(), -7.0, randf_range(0.94, 1.06))
	_place(false)


func _place(instant: bool) -> void:
	var to := (FAR - NEAR).normalized() * (pulled * 0.42 - 0.9)
	if instant:
		_load.position = to
		return
	var move := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	move.tween_property(_load, ^"position", to, 1.3)
	for wheel: Node3D in _wheels:
		move.tween_property(wheel, ^"rotation:z", wheel.rotation.z + 8.0, 1.3)
	for cloth: ShaderMaterial in _cloths:
		cloth.set_shader_parameter(&"stir", 1.6)
		create_tween().tween_property(cloth, ^"shader_parameter/stir", 0.3, 4.0)


func capture() -> Variant:
	return pulled


func restore(state: Variant) -> void:
	pulled = int(state) % STOPS
	_place(true)
