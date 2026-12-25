class_name D93Spring
extends Prop
## The spring in the hermit's cell. Water runs from the jackdaw's beak into a shell. A wooden
## bowl stands on the edge: fill it, drink, and set it down again.

const WATER := preload("res://game/props/finale/paradiso/d93_water.gdshader")
const EDGE := Vector3(0.62, 0.0, 0.42)

var full := false

var _bowl: Node3D
var _in_bowl: MeshInstance3D
var _paint: ShaderMaterial
var _use: Interactable
var _busy := false
var _home: Vector3


func _ready() -> void:
	var hall := D93Hall.of(self)
	var stone := hall.metal(0.30, Color("#efe2c8"), 0.6)
	stone.set_shader_parameter(&"under", 1.0)
	part(D93Hall.model("basin"), Vector3.ZERO).material_override = stone
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.58
	shape.height = 0.9
	solid.shape = shape
	solid.position = Vector3(0, 0.45, 0.1)
	add_child(solid)
	_paint = _water(0)
	var pool := part(_disc(0.545), Vector3(0, 0.80, 0.12))
	pool.material_override = _paint
	var stream := part(_disc(1.0), Vector3(0, 0.80, 0.0))
	var fall := CylinderMesh.new()
	fall.top_radius = 0.011
	fall.bottom_radius = 0.016
	fall.height = 0.46
	fall.radial_segments = 10
	fall.cap_top = false
	fall.cap_bottom = false
	stream.mesh = fall
	stream.position = Vector3(0, 1.03, 0.035)
	stream.material_override = _water(1)
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The hermit's stool, a block of the same stone, with his bowl.
	_home = Vector3(0.78, 0.62, 0.35)
	_bowl = pivot(_home)
	var wood := part(D93Hall.model("bowl"), Vector3.ZERO, _bowl)
	wood.visibility_range_end = 0.0
	var olive := hall.metal(0.0, Color("#8a6236"), 0.0)
	olive.set_shader_parameter(&"under", 1.0)
	wood.material_override = olive
	_in_bowl = part(_disc(0.098), Vector3(0, 0.058, 0), _bowl)
	_in_bowl.material_override = _water(0)
	_in_bowl.visibility_range_end = 0.0
	_in_bowl.hide()
	var outline: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.21, 0.0), Vector2(0.21, 0.07), Vector2(0.185, 0.085), Vector2(0.185, 0.11), Vector2(0.15, 0.16), Vector2(0.125, 0.30), Vector2(0.135, 0.44), Vector2(0.165, 0.50),
			Vector2(0.165, 0.52), Vector2(0.195, 0.535), Vector2(0.20, 0.60), Vector2(0.185, 0.62), Vector2(0.0, 0.62)]
	var block := lathe(outline, _home - Vector3.UP * 0.62, "#cdbb98 r0.8")
	var plain := hall.metal(0.0, Color("#cdbb98"), 0.0)
	plain.set_shader_parameter(&"under", 1.0)
	block.material_override = plain
	loop("loop_d93_water", Vector3(0, 0.8, 0), -26.0, 7.0).play()
	_use = handle("Fill the bowl", Vector3(0.34, 0.24, 0.34), _home + Vector3.UP * 0.06, func(player: Player) -> void: _on_used(player))


func _disc(radius: float) -> Mesh:
	var made := PlaneMesh.new()
	made.size = Vector2.ONE * radius * 2.0
	return made


func _water(kind: int) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = WATER
	made.set_shader_parameter(&"kind", kind)
	return made


func _on_used(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var move := create_tween()
	if not full:
		var under := Vector3(0.0, 0.80, 0.05)
		move.tween_property(_bowl, "position", _home + Vector3(-0.2, 0.42, 0.05), 0.4).set_trans(Tween.TRANS_SINE)
		move.tween_property(_bowl, "position", under, 0.45).set_trans(Tween.TRANS_SINE)
		move.tween_callback(func() -> void:
			_in_bowl.show()
			_in_bowl.position.y = 0.02
			sound("d93_fill", under, -16.0))
		move.tween_property(_in_bowl, "position:y", 0.058, 1.3)
		move.tween_property(_bowl, "position", _home + Vector3(-0.2, 0.36, 0.05), 0.5).set_trans(Tween.TRANS_SINE)
		move.tween_property(_bowl, "position", _home, 0.4).set_trans(Tween.TRANS_SINE)
	else:
		var lips := to_local(player.camera.global_position - player.camera.global_basis.z * 0.24) - Vector3.UP * 0.16
		move.tween_property(_bowl, "position", lips, 0.8).set_trans(Tween.TRANS_SINE)
		move.tween_callback(func() -> void: sound("d93_drink", lips, -16.0))
		move.tween_property(_in_bowl, "position:y", 0.02, 1.2)
		move.tween_callback(_in_bowl.hide)
		move.tween_property(_bowl, "position", _home, 0.8).set_trans(Tween.TRANS_SINE)
	move.tween_callback(func() -> void:
		full = not full
		_use.prompt = "Drink" if full else "Fill the bowl"
		_busy = false)
