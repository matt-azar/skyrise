class_name P82Finds
extends Prop
## Things to come upon: a bell in the smoke that pushes it back while it sounds, a brazier with the last
## of the smoke, a bench at the edge, and a lark's nest. The lark goes up when the player comes near.

const SMOKE := preload("res://game/props/finale/purgatorio/p82_thread.gdshader")
const BELL := Vector3(3.75, 0, 8.4)
const BRAZIER := Vector3(-8.3, 0, -25.4)
const NEST := Vector3(7.35, 0.0, -40.1)
const BENCH := Vector3(5.6, 0, -37.6)
const STARTLED := 3.4
const UP_SECONDS := 26.0

var is_clear := false ## The brazier burns without smoke.

var _bell: Node3D
var _swing := 0.0
var _thread: MeshInstance3D
var _flame: MeshInstance3D
var _fire: OmniLight3D
var _blow: Interactable
var _lark: Node3D
var _wings: Array[Node3D] = []
var _song: AudioStreamPlayer3D
var _flown := -1.0
var _awake := false
var _time := 0.0


static func of(node: Node) -> P82Finds:
	return node.get_tree().get_first_node_in_group(&"p82_finds") as P82Finds


func capture() -> Dictionary:
	return {"clear": is_clear}


func restore(state: Dictionary) -> void:
	is_clear = state.get("clear", false)
	_burn()


func _ready() -> void:
	add_to_group(&"p82_finds")
	remember()
	_add_bell()
	_add_brazier()
	_add_bench()
	_add_nest()
	var smoke := P82Smoke.of(self)
	for node: Node in get_children():
		if node is Node3D and node != _lark:
			smoke.cover(node)
	for clear_: MeshInstance3D in [_thread, _flame]:
		clear_.material_overlay = null
	_burn()


## The smoke has gone.
func wake() -> void:
	_awake = true
	_burn()


func _shaped(mesh: Mesh, at: Vector3, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var node := part(mesh, at, parent)
	node.material_override = material
	node.visibility_range_end = 0.0
	return node


func _block(size: Vector3, at: Vector3, turn := 0.0) -> void:
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	solid.shape = shape
	solid.position = at
	solid.rotation.y = turn
	add_child(solid)


func _cut(size: Vector3) -> Mesh:
	return Blocks.rounded_mesh(size, minf(size.x, minf(size.y, size.z)) * 0.12, "#ffffff")


func _add_bell() -> void:
	var marble := P82People.marble()
	for side: float in [-1.0, 1.0]:
		_shaped(_cut(Vector3(0.30, 0.22, 0.42)), BELL + Vector3(0, 0.11, side * 0.62), marble)
		_shaped(_cut(Vector3(0.20, 2.1, 0.22)), BELL + Vector3(0, 1.2, side * 0.62), marble)
		_shaped(_cut(Vector3(0.29, 0.14, 0.32)), BELL + Vector3(0, 2.30, side * 0.62), marble)
		_block(Vector3(0.3, 2.4, 0.4), BELL + Vector3(0, 1.2, side * 0.62))
	_shaped(_cut(Vector3(0.30, 0.22, 1.86)), BELL + Vector3(0, 2.47, 0), marble)
	_shaped(_cut(Vector3(0.24, 0.13, 1.4)), BELL + Vector3(0, 2.64, 0), marble)
	_bell = pivot(BELL + Vector3(0, 2.36, 0))
	var bronze := FinaleFigures.stone(Color("#7c5a2c"), 0.36, 0.7, 0.05)
	bronze.set_shader_parameter(&"shine", 0.35)
	var outline: Array[Vector2] = [Vector2(0.255, -0.62), Vector2(0.275, -0.60), Vector2(0.262, -0.555), Vector2(0.215, -0.47), Vector2(0.185, -0.36), Vector2(0.172, -0.25), Vector2(0.155, -0.17), Vector2(0.10, -0.115), Vector2(0.0, -0.10)]
	_shaped(Shapes.lathe(PackedVector2Array(outline), null, 40), Vector3.ZERO, bronze, _bell)
	for band: Vector2 in [Vector2(0.176, -0.29), Vector2(0.222, -0.485)]:
		var torus := TorusMesh.new()
		torus.inner_radius = band.x - 0.004
		torus.outer_radius = band.x + 0.012
		torus.rings = 40
		torus.ring_segments = 8
		_shaped(torus, Vector3(0, band.y, 0), bronze, _bell)
	_shaped(Shapes.sphere(Vector3(0.09, 0.11, 0.09), null), Vector3(0, -0.63, 0), bronze, _bell)
	_shaped(Blocks.cylinder_mesh(Vector3(0.05, 0.12, 0.05), "#ffffff"), Vector3(0, -0.06, 0), bronze, _bell)
	var cord := FinaleFigures.stone(Color("#b79a66"), 0.9, 0.0, 0.0)
	_shaped(Blocks.cylinder_mesh(Vector3(0.018, 0.62, 0.018), "#ffffff"), Vector3(0, -0.98, 0), cord, _bell)
	_shaped(Shapes.sphere(Vector3(0.05, 0.07, 0.05), null), Vector3(0, -1.30, 0), cord, _bell)
	handle("Ring the bell", Vector3(0.6, 1.3, 0.6), BELL + Vector3(0, 1.45, 0), func(_who: Player) -> void: ring())


func ring() -> void:
	_swing = 1.0
	_time = 0.0
	sound("finale_p82_bell", BELL + Vector3.UP * 1.9, 0.0)
	P82Smoke.of(self).ring(BELL + Vector3.UP * 1.2)


func _add_brazier() -> void:
	var bronze := FinaleFigures.stone(Color("#6d5230"), 0.45, 0.6, 0.05)
	bronze.set_shader_parameter(&"shine", 0.25)
	var bowl: Array[Vector2] = [Vector2(0.0, 0.70), Vector2(0.12, 0.705), Vector2(0.24, 0.75), Vector2(0.34, 0.84), Vector2(0.38, 0.93), Vector2(0.42, 0.945), Vector2(0.42, 0.965), Vector2(0.36, 0.96), Vector2(0.31, 0.88), Vector2(0.0, 0.84)]
	_shaped(Shapes.lathe(PackedVector2Array(bowl), null, 40), BRAZIER, bronze)
	for i: int in 3:
		var a := TAU * i / 3.0
		var out := Vector3(cos(a), 0, sin(a))
		var path := PackedVector3Array([BRAZIER + out * 0.30 + Vector3.UP * 0.86, BRAZIER + out * 0.36 + Vector3.UP * 0.62, BRAZIER + out * 0.24 + Vector3.UP * 0.32, BRAZIER + out * 0.33 + Vector3.UP * 0.05, BRAZIER + out * 0.42 + Vector3.UP * 0.03])
		_shaped(Shapes.tube(path, 0.024, null), Vector3.ZERO, bronze)
	var coal := FinaleFigures.stone(Color("#181210"), 0.95, 0.0, 0.0, Color(0.10, 0.012, 0.002))
	var hot := FinaleFigures.stone(Color("#2a120a"), 0.95, 0.0, 0.0, Color(1.5, 0.30, 0.04))
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	for i: int in 26:
		var a := dice.randf() * TAU
		var r := sqrt(dice.randf()) * 0.28
		var lump := _shaped(Shapes.sphere(Vector3(dice.randf_range(0.07, 0.13), dice.randf_range(0.05, 0.09), dice.randf_range(0.07, 0.12)), null, 8), BRAZIER + Vector3(cos(a) * r, 0.90 + 0.05 * (1.0 - r / 0.28), sin(a) * r), hot if i % 3 == 0 else coal)
		lump.rotation = Vector3(dice.randf(), dice.randf() * 6.0, dice.randf())
	_block(Vector3(0.75, 1.0, 0.75), BRAZIER + Vector3.UP * 0.5)
	_thread = _card(Vector2(1.6, 6.5), BRAZIER + Vector3(0, 0.95, 0), false)
	_flame = _card(Vector2(0.62, 0.85), BRAZIER + Vector3(0, 0.90, 0), true)
	_fire = lamp(BRAZIER + Vector3.UP * 1.25, Color(1.0, 0.55, 0.22), 0.5, 4.0)
	_blow = handle("Blow on the embers", Vector3(0.9, 0.5, 0.9), BRAZIER + Vector3.UP * 0.95, func(_who: Player) -> void: _blow_on())


## A sheet that turns to the eye, for smoke or for flame.
func _card(size: Vector2, at: Vector3, burning: bool) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	quad.center_offset = Vector3(0, size.y / 2.0, 0)
	quad.subdivide_depth = 6
	var node := part(quad, at)
	node.visibility_range_end = 0.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = SMOKE
	material.set_shader_parameter(&"smoke_noise", P82Smoke.noise())
	material.set_shader_parameter(&"burning", 1.0 if burning else 0.0)
	node.material_override = material
	node.extra_cull_margin = 4.0
	return node


func _blow_on() -> void:
	sound("haunted_table_blow", BRAZIER + Vector3.UP, -4.0)
	is_clear = true
	_burn(true)


func _burn(slowly := false) -> void:
	_thread.visible = _awake or is_clear
	_blow.enabled = not is_clear
	_blow.collision_layer = 0 if is_clear else Interactable.LAYER
	var smoke := _thread.material_override as ShaderMaterial
	var fire := _flame.material_override as ShaderMaterial
	if slowly:
		var tween := create_tween().set_parallel()
		tween.tween_method(func(much: float) -> void: smoke.set_shader_parameter(&"strength", much), 1.0, 0.0, 2.5)
		tween.tween_method(func(much: float) -> void: fire.set_shader_parameter(&"strength", much), 0.0, 1.0, 1.6)
		tween.tween_property(_fire, "light_energy", 1.5, 1.2)
	else:
		smoke.set_shader_parameter(&"strength", 0.0 if is_clear else 1.0)
		fire.set_shader_parameter(&"strength", 1.0 if is_clear else 0.0)
		_fire.light_energy = 1.5 if is_clear else 0.5


func _add_bench() -> void:
	var marble := P82People.marble()
	marble.set_shader_parameter(&"color", Color("#8d8274"))
	var turn := deg_to_rad(38.0)
	var held := pivot(BENCH)
	held.rotation.y = PI + turn
	_shaped(_cut(Vector3(1.7, 0.12, 0.52)), Vector3(0, 0.42, 0), marble, held)
	for side: float in [-1.0, 1.0]:
		_shaped(_cut(Vector3(0.16, 0.36, 0.44)), Vector3(side * 0.62, 0.18, 0), marble, held)
		_shaped(_cut(Vector3(0.24, 0.07, 0.50)), Vector3(side * 0.62, 0.035, 0), marble, held)
		var seat := Seat.new()
		seat.size = Vector3(0.8, 0.9, 0.6)
		seat.position = Vector3(side * 0.42, 0.49, 0)
		held.add_child(seat)
	_block(Vector3(1.7, 0.48, 0.5), BENCH + Vector3.UP * 0.24, PI + turn)


func _add_nest() -> void:
	var straw := FinaleFigures.stone(Color("#a98a52"), 0.95, 0.0, 0.0)
	var dice := RandomNumberGenerator.new()
	dice.seed = 21
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 210:
		var a := dice.randf() * TAU
		var r := dice.randf_range(0.075, 0.125)
		var high := 0.015 + (r - 0.07) * 1.0 + dice.randf_range(0.0, 0.03)
		var at := Vector3(cos(a) * r, high, sin(a) * r)
		var along := Vector3(-sin(a), dice.randf_range(-0.25, 0.25), cos(a)) + Vector3(cos(a), 0, sin(a)) * dice.randf_range(-0.35, 0.35)
		along = along.normalized() * dice.randf_range(0.04, 0.085)
		var side := along.cross(Vector3.UP).normalized() * 0.0022
		var gray := dice.randf_range(0.45, 1.0)
		tool.set_color(Color(gray, gray, gray))
		tool.set_normal(Vector3(cos(a) * 0.3, 1, sin(a) * 0.3).normalized())
		for corner: Vector3 in [at - along - side, at + along - side, at + along + side, at - along - side, at + along + side, at - along + side] as Array[Vector3]:
			tool.add_vertex(corner)
	_shaped(tool.commit(), NEST, straw)
	_shaped(Shapes.sphere(Vector3(0.19, 0.05, 0.19), null), NEST + Vector3.UP * 0.005, FinaleFigures.stone(Color("#5a4526"), 0.95, 0.0, 0.0))
	for i: int in 4:
		var a := TAU * i / 4.0 + 0.4
		var egg := _shaped(Shapes.sphere(Vector3(0.027, 0.027, 0.036), null), NEST + Vector3(cos(a) * 0.026, 0.044, sin(a) * 0.026), FinaleFigures.stone(Color("#cdbf9e"), 0.5, 0.0, 1.0))
		egg.rotation = Vector3(0.5, -a, 0)
	_lark = pivot(NEST + Vector3(0, 0.07, 0))
	var brown := FinaleFigures.stone(Color("#8a6a44"), 0.9, 0.0, 0.5)
	var pale := FinaleFigures.stone(Color("#d8c8a4"), 0.9, 0.0, 0.0)
	_shaped(Shapes.sphere(Vector3(0.055, 0.05, 0.13), null), Vector3.ZERO, brown, _lark)
	_shaped(Shapes.sphere(Vector3(0.045, 0.035, 0.09), null), Vector3(0, -0.012, 0.015), pale, _lark)
	_shaped(Shapes.sphere(Vector3(0.038, 0.036, 0.042), null), Vector3(0, 0.024, 0.062), brown, _lark)
	_shaped(Shapes.sphere(Vector3(0.008, 0.008, 0.026), null), Vector3(0, 0.020, 0.090), pale, _lark)
	_shaped(Shapes.sphere(Vector3(0.026, 0.008, 0.08), null), Vector3(0, 0.0, -0.09), brown, _lark)
	for side: float in [-1.0, 1.0]:
		var wing := pivot(Vector3(side * 0.02, 0.014, 0.01), _lark)
		_shaped(Shapes.sphere(Vector3(0.13, 0.007, 0.062), null), Vector3(side * 0.068, 0, -0.006), brown, wing)
		_wings.append(wing)
	_song = loop("loop_finale_p82_lark", Vector3.ZERO, -5.0, 60.0, _lark)


func _process(delta: float) -> void:
	_time += delta
	if _swing > 0.0:
		_swing = maxf(_swing - delta * 0.16, 0.0)
		_bell.rotation.x = sin(_time * 3.6) * 0.34 * _swing
	if _flown < 0.0:
		_lark.visible = _awake
		for i: int in 2:
			_wings[i].rotation.z = (1.0 if i == 0 else -1.0) * 1.35 # Folded.
		var who := get_tree().get_first_node_in_group(&"player") as Player
		if _awake and who != null and to_local(who.global_position).distance_to(NEST) < STARTLED:
			_flown = 0.0
			_song.play()
			sound("cathedral_bells_flap", NEST, -10.0, 1.8)
		return
	_flown += delta
	# Up in widening turns, singing, then down again to the nest.
	var t := _flown / UP_SECONDS
	if t >= 2.0:
		_flown = -1.0
		_lark.position = NEST + Vector3(0, 0.07, 0)
		_song.stop()
		return
	var high := sin(minf(t, 2.0 - t) * PI / 2.0)
	var a := _flown * 0.9
	var there := NEST + Vector3(0.0, 0.07, 0.0) + Vector3(sin(a) * 2.4 * high + 3.0 * high, 17.0 * high * high + 2.0 * high, (1.0 - cos(a)) * 2.0 * high - 4.0 * high)
	var ahead := there - _lark.position
	if ahead.length() > 0.001:
		_lark.rotation.y = atan2(ahead.x, ahead.z)
	_lark.position = there
	for i: int in 2:
		_wings[i].rotation.z = (1.0 if i == 0 else -1.0) * sin(_time * 62.0) * 0.8
