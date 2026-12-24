class_name MuseumDiorama
extends Prop
## A habitat behind glass. The case comes from data; this builds the curved
## painting, the ground, the hidden lamps and the three controls on the ledge.
##
## Subclasses set the values in `_init`, build their scene in `_scene`, move it
## in `_live` and answer their own button in `_act`.

## Only the diorama's own lamps reach things on this layer, and nothing else.
const LAYER := 1 << 9
const FOLDER := "res://art/textures/museum_dioramas/"
const NEAR := 13.0
const GROUND := 0.35

## Inside width and depth, set in floor data's prop.
@export var wide := 4.4
@export var deep := 2.1

var title := ""
var painting := ""
## How far down the painting its horizon is. It hangs at eye height, where it looks straight.
var horizon := 0.55
var loop_id := ""
var loop_db := -8.0
var act_label := ""
var act_prompt := ""
## Each hour: name, painting level, how blue, lamp strength, lamp tint.
var hours: Array[Array] = [
	["Evening", 1.0, 0.0, 1.0, Color.WHITE], ["Night", 0.9, 0.85, 0.28, Color("7f9fe0")], ["Off", 0.02, 0.5, 0.0, Color.WHITE],
]
var hour := 0
var lamps: Array[Light3D] = []
var time := 0.0

var _strengths: Array[float] = []
var _colors: Array[Color] = []
var _backdrop: ShaderMaterial
var _dial: Node3D
var _speaker: AudioStreamPlayer3D
var _dimming: Tween
var _acted := 0.0
var _look := 0.0

static var _pieces: Dictionary[String, Mesh] = {}


func _ready() -> void:
	remember()
	add_to_group(&"museum_dioramas")
	if not painting.is_empty():
		_paint_backdrop()
		await FloorManager.breathe(self)
	await _scene()
	await FloorManager.breathe(self)
	_controls()
	await FloorManager.breathe(self)
	words(title, 0.15, Vector3(0, 3.33, 0.075), Color("d8b878"), "deco")
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		if not node is Label3D:
			(node as VisualInstance3D).layers = 1 | LAYER
	for light: Light3D in lamps:
		light.light_cull_mask = LAYER
		_strengths.append(light.light_energy)
		_colors.append(light.light_color)
	_light(1.0, hours[hour], hours[hour])


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		var camera := get_viewport().get_camera_3d()
		visible_things(camera != null and camera.global_position.distance_to(global_position) < NEAR)
	if _awake:
		time += delta
		_live(delta)


var _awake := false


## Whatever moves rests while nobody is near.
func visible_things(awake: bool) -> void:
	if awake == _awake:
		return
	_awake = awake
	for node: Node in find_children("*", "GPUParticles3D", true, false):
		(node as GPUParticles3D).speed_scale = 1.0 if awake else 0.0


func capture() -> Dictionary:
	return {"hour": hour}


func restore(state: Dictionary) -> void:
	hour = int(state.get("hour", 0)) % hours.size()
	_light(1.0, hours[hour], hours[hour])
	_hour_changed()


## Turns the lamp dial to its next place.
func turn_dial(_player: Player = null) -> void:
	var before := hours[hour]
	hour = (hour + 1) % hours.size()
	sound("click", Vector3(-0.5, 0.8, 0.15), -6.0)
	if _dimming != null:
		_dimming.kill()
	_dimming = create_tween()
	_dimming.tween_method(_light.bind(before, hours[hour]), 0.0, 1.0, 1.4)
	_dimming.parallel().tween_property(_dial, "rotation:y", -hour * TAU / 5.0, 0.2)
	_hour_changed()
	fact("museum/diorama_lamp")


func play_sound(_player: Player = null) -> void:
	sound("click", Vector3(-0.1, 0.8, 0.15), -6.0)
	if _speaker.playing:
		_speaker.stop()
	else:
		_speaker.play()
		get_tree().create_timer(28.0, false).timeout.connect(_speaker.stop)


func act(_player: Player = null) -> void:
	if time < _acted:
		return
	_acted = time + 1.0
	sound("click", Vector3(0.3, 0.8, 0.15), -6.0)
	_act()


func _scene() -> void:
	await FloorManager.breathe(self)


func _live(_delta: float) -> void:
	pass


func _act() -> void:
	pass


func _hour_changed() -> void:
	pass


func _light(part: float, from: Array, to: Array) -> void:
	for i: int in lamps.size():
		lamps[i].light_energy = _strengths[i] * lerpf(from[3], to[3], part)
		lamps[i].light_color = _colors[i] * (from[4] as Color).lerp(to[4], part)
		lamps[i].visible = lamps[i].light_energy > 0.01
	if _backdrop != null:
		_backdrop.set_shader_parameter(&"level", lerpf(from[1], to[1], part))
		_backdrop.set_shader_parameter(&"night", lerpf(from[2], to[2], part))


## A lamp hidden behind the frame, dimmed by the dial.
func hidden_lamp(at: Vector3, color: String, energy: float, reach := 4.5) -> OmniLight3D:
	var light := lamp(at, Color(color), energy, reach)
	light.light_specular = 0.1
	lamps.append(light)
	return light


func _controls() -> void:
	var at := Vector3(-0.62, 0.755, 0.13)
	rounded(Vector3(1.0, 0.022, 0.13), 0.008, at + Vector3(0.4, 0.011, 0), "museum_brass")
	_dial = pivot(at + Vector3(0, 0.022, 0))
	cylinder(0.032, 0.022, Vector3(0, 0.011, 0), "#1a1815 r0.35", _dial)
	box(Vector3(0.006, 0.004, 0.026), Vector3(0, 0.024, -0.016), "#e6dcc0", _dial)
	handle("Turn lamp dial", Vector3(0.18, 0.12, 0.16), at + Vector3(0, 0.05, 0), turn_dial)
	_button(at + Vector3(0.4, 0, 0), "#2f5f8a r0.3", "Listen", play_sound)
	_button(at + Vector3(0.8, 0, 0), "#8a2a22 r0.3", act_prompt, act)
	for i: int in 3:
		var label := words(["LAMPS", "SOUND", act_label][i], 0.03, at + Vector3(i * 0.4, 0.024, 0.05), Color("2a1c0c"), "sign")
		label.rotation_degrees.x = -90
	if not loop_id.is_empty():
		_speaker = loop(loop_id, Vector3(0, 0.6, 0.1), loop_db, 16.0)


func _button(at: Vector3, color: String, prompt: String, action: Callable) -> void:
	cylinder(0.026, 0.008, at + Vector3(0, 0.026, 0), "#1a1815 r0.4")
	lathe([Vector2(0.02, 0), Vector2(0.02, 0.01), Vector2(0.014, 0.016), Vector2(0, 0.018)], at + Vector3(0, 0.028, 0), color)
	handle(prompt, Vector3(0.18, 0.12, 0.16), at + Vector3(0, 0.05, 0), action)


## Where the painting stands: from the left front corner round to the right.
func _curve(part: float) -> Vector2:
	var angle := PI * (1.0 - part)
	return Vector2(signf(cos(angle)) * pow(absf(cos(angle)), 0.55) * wide / 2.0, -pow(absf(sin(angle)), 0.55) * (deep - 0.06))


func _paint_backdrop() -> void:
	const COLUMNS := 48
	var line: Array[Vector2] = []
	var along: Array[float] = [0.0]
	for i: int in COLUMNS + 1:
		line.append(_curve(float(i) / COLUMNS))
		if i > 0:
			along.append(along[i - 1] + line[i].distance_to(line[i - 1]))
	# Upright to above head height, then bent forward over the top like a dome.
	var rows: Array[Vector3] = [Vector3(GROUND - 0.3, 1.0, 1.0), Vector3(1.62, 1.0, horizon), Vector3(2.55, 1.0, horizon * 0.5)] # Height, depth, picture.
	for i: int in range(1, 10):
		var up := sin(PI / 2.0 * i / 9.0)
		rows.append(Vector3(2.55 + up * 0.97, pow(maxf(1.0 - pow(up, 3.5), 0.0), 0.4), horizon * (0.5 - 0.5 * i / 9.0)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in rows.size() - 1:
		for i: int in COLUMNS:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var level := rows[row + step.y]
				var spot := line[i + step.x]
				tool.set_normal(Vector3.BACK)
				tool.set_uv(Vector2(along[i + step.x] / along[COLUMNS], level.z))
				tool.add_vertex(Vector3(spot.x, level.x, spot.y * level.y))
	_backdrop = ShaderMaterial.new()
	_backdrop.shader = load("res://game/props/museum/dioramas/backdrop.gdshader")
	_backdrop.set_shader_parameter(&"painting", load(FOLDER + painting + ".jpg"))
	tool.set_material(_backdrop)
	part(tool.commit(), Vector3.ZERO)


## Ground from `height` of (x, z), in one mesh. Its corners hide behind the painting.
func terrain(height: Callable, material: Material, cell := 0.1) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns := ceili(wide / cell)
	var rows := ceili((deep - 0.04) / cell)
	for row: int in rows + 1:
		for column: int in columns + 1:
			var x := (float(column) / columns - 0.5) * wide
			var z := -0.02 - float(row) / rows * (deep - 0.06)
			var rise: float = height.call(x, z)
			tool.set_normal(Vector3(height.call(x - 0.03, z) - height.call(x + 0.03, z), 0.06,
					height.call(x, z - 0.03) - height.call(x, z + 0.03)).normalized())
			tool.set_uv(Vector2(x, z))
			tool.add_vertex(Vector3(x, GROUND + rise, z))
	for row: int in rows:
		for column: int in columns:
			var a := row * (columns + 1) + column
			for index: int in [a, a + columns + 1, a + 1, a + 1, a + columns + 1, a + columns + 2]:
				tool.add_index(index)
	tool.set_material(material)
	part(tool.commit(), Vector3.ZERO)


## One part of a downloaded model.
func piece(model: String, id: String, at: Vector3, yaw := 0.0, scale_by := 1.0, tilt := Vector2.ZERO) -> MeshInstance3D:
	var key := model + "/" + id
	if not _pieces.has(key):
		var scene := (load("res://art/models/%s/%s.gltf" % [model, model]) as PackedScene).instantiate()
		_pieces[key] = (scene.find_child(id, true, false) as MeshInstance3D).mesh
		scene.free()
	var made := part(_pieces[key], at + Vector3.UP * GROUND)
	made.rotation_degrees = Vector3(tilt.x, yaw, tilt.y)
	made.scale = Vector3.ONE * scale_by
	return made


## A tree trunk or root: a bar along a path, thinning from `low` to `high`, a little uneven.
func trunk(path: Array[Vector3], low: float, high: float, material: Material, sides := 14) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rough := FastNoiseLite.new()
	rough.frequency = 3.0
	const STEPS := 9
	var rings := (path.size() - 1) * STEPS
	var way := (path[path.size() - 1] - path[0]).normalized()
	var across := way.cross(Vector3.FORWARD if absf(way.z) < 0.9 else Vector3.RIGHT).normalized()
	var other := way.cross(across)
	for ring: int in rings + 1:
		var spot := float(ring) / STEPS
		var leg := mini(int(spot), path.size() - 2)
		var middle := path[leg].lerp(path[leg + 1], spot - leg)
		var thick := lerpf(low, high, float(ring) / rings) * (1.0 + 0.5 * exp(-ring * 0.9))
		for side: int in sides:
			var angle := TAU * side / sides
			var out := across * cos(angle) + other * sin(angle)
			var point := middle + out * thick
			tool.set_normal(out)
			tool.add_vertex(point + out * rough.get_noise_3dv(point * 3.0) * thick * 0.16)
	for ring: int in rings:
		for side: int in sides:
			var a := ring * sides + side
			var b := ring * sides + (side + 1) % sides
			for index: int in [a, b, a + sides, b, b + sides, a + sides]:
				tool.add_index(index)
	tool.generate_normals()
	tool.set_material(material)
	part(tool.commit(), Vector3.UP * GROUND)


## Tufts of grass where `where` of (x, z) gives a height above the ground, or NAN for none.
func grass(count: int, tall: float, color: String, where: Callable, seed_by := 5) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_by
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade: int in 13:
		var out := Vector3.FORWARD.rotated(Vector3.UP, random.randf() * TAU)
		var side := out.cross(Vector3.UP) * 0.006
		var foot := out * random.randf() * 0.05
		var high := tall * random.randf_range(0.55, 1.0)
		var knee := foot + out * high * 0.18 + Vector3.UP * high * 0.6
		var tip := foot + out * high * random.randf_range(0.35, 0.7) + Vector3.UP * high
		for point: Vector3 in [foot - side, knee - side * 0.8, foot + side, foot + side, knee - side * 0.8, knee + side * 0.8, knee - side * 0.8, tip, knee + side * 0.8]:
			tool.set_normal((Vector3.UP + out * 0.4).normalized())
			tool.set_color(Color.WHITE.darkened(0.45 * (1.0 - point.y / tall)))
			tool.add_vertex(point)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(color)
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.9
	tool.set_material(paint)
	var places: Array[Transform3D] = []
	for i: int in count:
		var x := random.randf_range(-0.5, 0.5) * wide * 0.96
		var z := -0.06 - random.randf() * (deep - 0.25)
		var rise: float = where.call(x, z)
		var turned := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.6, 1.25))
		if not is_nan(rise):
			places.append(Transform3D(turned, Vector3(x, GROUND + rise - 0.01, z)))
	many(tool.commit(), places)


func many(mesh: Mesh, places: Array[Transform3D]) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = places.size()
	for i: int in places.size():
		batch.set_instance_transform(i, places[i])
	var made := MultiMeshInstance3D.new()
	made.multimesh = batch
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(made)
	return made


## Specks filling the case: snow, silt or sparks.
func specks(count: int, size: float, color: Color, fall: Vector3, spread: float, life: float) -> GPUParticles3D:
	var made := GPUParticles3D.new()
	made.amount = count
	made.lifetime = life
	made.preprocess = life
	made.position = Vector3(0, (GROUND + 3.2) / 2.0, -deep / 2.0)
	made.visibility_aabb = AABB(Vector3(-wide, -2, -deep) / 1.8, Vector3(wide, 4, deep) * 1.12)
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(wide * 0.42, 1.4, deep * 0.33)
	way.direction = fall.normalized()
	way.initial_velocity_min = fall.length() * 0.7
	way.initial_velocity_max = fall.length() * 1.2
	way.spread = spread
	way.gravity = Vector3.ZERO
	way.scale_min = 0.5
	way.scale_max = 1.3
	var fade := Curve.new()
	for point: Vector2 in [Vector2(0, 0), Vector2(0.2, 1), Vector2(0.8, 1), Vector2(1, 0)]:
		fade.add_point(point)
	var fading := CurveTexture.new()
	fading.curve = fade
	way.scale_curve = fading
	made.process_material = way
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = color
	paint.albedo_texture = soft_dot()
	quad.material = paint
	made.draw_pass_1 = quad
	add_child(made)
	return made


static func soft_dot() -> GradientTexture2D:
	var dot := GradientTexture2D.new()
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	dot.gradient = ramp
	return dot


static func bumps(scale_by: float, seed_by: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = seed_by
	noise.frequency = scale_by
	return noise
