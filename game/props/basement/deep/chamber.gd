class_name DeepChamber
extends Prop
## The chamber at the bottom. It has the tower's own plan, windows and doorway, cut
## in stone that is older than any of it. The slab in the doorway sinks when all the
## cornerstones have been read. Behind it is a stone cab with one worn button.
## The origin is on the chamber's floor, under the elevator.

const SLAB := Vector3(1.2, 2.2, 0.22)
const RIDE := 8.0
const YEARS: Array[String] = ["1609", "1664", "1791", "1846", "1931", "2091"]

var open := false
var dawn := 0.0
var wanted := 0.0 # What dawn moves toward.
var riding := false
var rides := 0

var _slab: AnimatableBody3D
var _dates: Array[Label3D] = []
var _panes: ShaderMaterial
var _film: ShaderMaterial
var _motes: MultiMeshInstance3D
var _air: ShaderMaterial
var _lights: Array[OmniLight3D] = []
var _cab: OmniLight3D
var _hum: AudioStreamPlayer3D
var _ripples := PackedVector4Array()
var _next := 0
var _clock := 0.0
var _last_step := Vector2.ZERO
var _pass := -60.0
var _since := 0.0


func _ready() -> void:
	remember()
	_build_windows()
	_build_film()
	_build_doorway()
	_build_motes()
	for at: Vector3 in [Vector3(-17, 2.6, 5), Vector3(17, 2.6, 5), Vector3(-11, 2.6, 12.5), Vector3(11, 2.6, 12.5)]:
		var light := lamp(at, Color("cfd6c4"), 0.0, 13.0)
		light.distance_fade_begin = 45.0
		_lights.append(light)
	_hum = loop("loop_deep_chamber", Vector3(0, 2.2, 8), -10.0, 40.0)
	_show()


func _build_windows() -> void:
	_panes = ShaderMaterial.new()
	_panes.shader = load("res://game/props/basement/deep/panes.gdshader") as Shader
	_panes.set_shader_parameter(&"floor_height", global_position.y)
	for x: float in [-15.85, -11.75, -7.65, 7.65, 11.75, 15.85]:
		_pane(Vector3(x, 1.95, 15.28), PI)
	for z: float in [-1.15, 2.95, 7.05, 11.15]:
		_pane(Vector3(-20.28, 1.95, z), PI / 2.0)
		_pane(Vector3(20.28, 1.95, z), -PI / 2.0)


func _pane(at: Vector3, turn: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(3.6, 3.52)
	quad.material = _panes
	var node := part(quad, at)
	node.rotation.y = turn
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# Stone bars, as the lobby has bronze ones.
	var bar := pivot(at)
	bar.rotation.y = turn
	box(Vector3(0.1, 3.5, 0.16), Vector3(0, 0, 0.12), "deep_dressed", bar)


func _build_film() -> void:
	_film = ShaderMaterial.new()
	_film.shader = load("res://game/props/basement/deep/water.gdshader") as Shader
	_film.set_shader_parameter(&"stones", load("res://art/textures/deep_ashlar/color.jpg"))
	_film.set_shader_parameter(&"stone_scale", 0.33)
	_film.set_shader_parameter(&"stone_tint", Color(1.0, 0.98, 0.92))
	_film.set_shader_parameter(&"box_min", global_position + Vector3(-20, 0, -15))
	_film.set_shader_parameter(&"box_max", global_position + Vector3(20, 4.6, 15))
	_film.set_shader_parameter(&"chamber", true)
	_film.set_shader_parameter(&"calm", 0.16)
	_film.set_shader_parameter(&"murk", 0.6)
	var lamps := PackedVector4Array()
	for x: float in [-1.5, 1.5]:
		lamps.append(Vector4(global_position.x + x, global_position.y + 1.92, global_position.z + 1.98, 0.55))
	_film.set_shader_parameter(&"lamp_count", lamps.size())
	lamps.resize(16)
	_film.set_shader_parameter(&"lamps", lamps)
	for i: int in 16:
		_ripples.append(Vector4(0, 0, -100, 0))
	var plane := PlaneMesh.new()
	plane.size = Vector2(39.2, 29.2)
	plane.material = _film
	var node := part(plane, Vector3(0, 0.03, 0))
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


func _build_doorway() -> void:
	_slab = AnimatableBody3D.new()
	_slab.sync_to_physics = false
	_slab.position = Vector3(0, SLAB.y / 2.0, 1.16)
	add_child(_slab)
	Blocks.add_box(_slab, "Slab", SLAB, Vector3.ZERO, "#8f8a7c r0.62")
	for i: int in YEARS.size():
		_dates.append(words(YEARS[i], 0.17, Vector3(0, 0.78 - i * 0.27, SLAB.z / 2.0 + 0.004), Color("171512"), "serif_bold", _slab))
	var push := handle("Push the stone", Vector3(1.2, 2.2, 0.1), Vector3(0, 0, SLAB.z / 2.0 + 0.05), _on_push, _slab)
	push.name = "Push"
	words("B 10", 0.2, Vector3(0, 2.62, 1.306), Color("2a2723"), "serif_bold")
	# The cab: rails, a panel and its buttons, all of stone.
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.06, 0.08, 1.6), Vector3(side * 1.17, 0.95, -0.15), "deep_dressed")
	box(Vector3(2.2, 0.08, 0.06), Vector3(0, 0.95, -1.27), "deep_dressed")
	rounded(Vector3(0.05, 1.0, 0.36), 0.012, Vector3(1.17, 1.4, 0.58), "deep_dressed")
	for row: int in 13:
		for column: int in 4:
			if row == 12 and column in [1, 2]:
				continue
			var knob := cylinder(0.021, 0.02, Vector3(1.14, 1.83 - row * 0.068, 0.7 - column * 0.075), "#6f6a5f r0.9")
			knob.rotation.z = PI / 2.0
	var worn := cylinder(0.034, 0.03, Vector3(1.14, 1.0, 0.587), "#d6d0be r0.25")
	worn.rotation.z = PI / 2.0
	handle("Press the worn button", Vector3(0.2, 0.3, 0.3), Vector3(1.1, 1.02, 0.587), _on_button)
	_cab = lamp(Vector3(0, 2.35, -0.1), Color("ffd9a0"), 0.0, 3.6)


func _build_motes() -> void:
	_air = ShaderMaterial.new()
	_air.shader = load("res://game/props/basement/deep/motes.gdshader") as Shader
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.035
	quad.material = _air
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = quad
	many.instance_count = 170
	var dice := RandomNumberGenerator.new()
	dice.seed = 1609
	for i: int in many.instance_count:
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(dice.randf_range(-19, 19), dice.randf_range(0, 4.4), dice.randf_range(1.8, 14))))
	_motes = MultiMeshInstance3D.new()
	_motes.multimesh = many
	_motes.custom_aabb = AABB(Vector3(-20, 0, 1), Vector3(40, 5, 14))
	_motes.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)


func _on_push(_player: Player) -> void:
	var read := DeepWaters.of(self).count("stone:")
	if open or riding:
		return
	if read >= DeepCornerstone.ALL:
		_open()
	else:
		sound("deep_tap", Vector3(0, 1.2, 1.3), -8.0, 0.6)
		Captions.say(self, "Six years are cut in it. %s sharp. The rest are too faint to read." % ["None is", "One is", "Two are", "Three are", "Four are", "Five are"][read])


func _open() -> void:
	if open:
		return
	open = true
	fact("deep_doorway")
	_slide(-SLAB.y / 2.0 - 0.02, 5.0)


func _slide(to: float, seconds: float) -> void:
	sound("deep_slab", Vector3(0, 0.6, 1.2), -2.0)
	create_tween().set_trans(Tween.TRANS_SINE).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(_slab, ^"position:y", to, seconds)


func _on_button(player: Player) -> void:
	if riding:
		return
	var at := to_local(player.global_position)
	if absf(at.x) > 1.1 or at.z > 0.72:
		Captions.say(self, "It would close without you.")
		return
	riding = true
	rides += 1
	fact("deep_ride")
	sound("deep_tap", Vector3(1.1, 1.0, 0.6), -6.0)
	create_tween().tween_property(_cab, ^"light_energy", 1.1, 1.5)
	_slide(SLAB.y / 2.0, 3.0)
	await _wait(3.4)
	if not is_inside_tree():
		return
	var rumble := loop("loop_ride", Vector3(0, 0.5, 0), -4.0, 12.0)
	rumble.play()
	player.rumble = 0.004
	await _wait(RIDE)
	if is_instance_valid(player):
		player.rumble = 0.0
	if not is_inside_tree():
		return
	rumble.queue_free()
	wanted = 0.0 if wanted > 0.5 else 1.0
	dawn = wanted * 0.7
	_since = 0.0
	sound("elevator_ding", Vector3(0, 2.2, 0.6), -8.0, 0.72)
	await _wait(0.9)
	if not is_inside_tree():
		return
	_slide(-SLAB.y / 2.0 - 0.02, 3.4)
	create_tween().tween_property(_cab, ^"light_energy", 0.0, 4.0)
	DeepWaters.of(self).note("ride", rides)
	await _wait(3.4)
	riding = false


func _exit_tree() -> void:
	if riding:
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player != null:
			player.rumble = 0.0


func _wait(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	await tween.finished


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var at := to_local(get_viewport().get_camera_3d().global_position)
	var here := at.y < 5.0 and at.y > -2.0 and absf(at.x) < 24.0 and absf(at.z) < 22.0
	_motes.visible = here and dawn > 0.01
	if here != _hum.playing:
		_hum.playing = here
	if not here:
		return
	_clock += delta
	_since += delta
	dawn = move_toward(dawn, wanted, delta * 0.05)
	if wanted > 0.5 and _since > 9.0:
		_pass += delta * 3.2
		if _pass > 60.0:
			_pass = -60.0
			_since = -50.0
	var stepped := Vector2(player.global_position.x, player.global_position.z)
	if stepped.distance_to(_last_step) > 0.8 and to_local(player.global_position).y < 0.3:
		_last_step = stepped
		_ripples[_next] = Vector4(stepped.x, stepped.y, _clock, 0.35)
		_next = (_next + 1) % 16
		_film.set_shader_parameter(&"ripples", _ripples)
		if player.station == null:
			sound("deep_wade", to_local(player.global_position), -26.0, 1.5)
	_film.set_shader_parameter(&"now", _clock)
	_light()


func _light() -> void:
	var color := Color(0.010, 0.016, 0.016).lerp(Color(0.62, 0.62, 0.5), dawn * dawn)
	_panes.set_shader_parameter(&"dawn", dawn)
	_panes.set_shader_parameter(&"passing", _pass)
	_film.set_shader_parameter(&"window_glow", Vector3(color.r, color.g, color.b))
	_air.set_shader_parameter(&"shown", dawn)
	for light: OmniLight3D in _lights:
		light.light_energy = dawn * 1.5
		light.visible = dawn > 0.01


func _show() -> void:
	_slab.position.y = -SLAB.y / 2.0 - 0.02 if open else SLAB.y / 2.0
	var waters := DeepWaters.of(self)
	for i: int in YEARS.size():
		_dates[i].modulate = Color("171512") if waters.done.has("stone:" + YEARS[i]) else Color(0.09, 0.08, 0.07, 0.16)
	_light()


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % 30 != 0:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or to_local(player.global_position).y > 3.0 or to_local(player.global_position).y < -2.0:
		return
	if not open:
		_show()
		var at := to_local(player.global_position)
		if at.z > 1.4 and at.z < 11.0 and absf(at.x) < 10.0 and DeepWaters.of(self).count("stone:") >= DeepCornerstone.ALL:
			_open()


func capture() -> Dictionary:
	return {"open": open, "dawn": wanted, "rides": rides}


func restore(state: Dictionary) -> void:
	open = state.open
	wanted = state.dawn
	dawn = wanted
	rides = int(state.rides)
	_show()
