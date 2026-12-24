class_name SuburbSky
extends Prop
## The painted sky: one bent sheet of boards from lawn to lawn, the lamps that
## light it, and the stars, which are bulbs. The light on the street is live, not
## baked, because the hour can change.

const HALF := Vector2(19.8, 14.8)
const SOUTH := 13.52
const TOP := 7.72
const COVE := 1.3
const CORNER := 0.9
const SECONDS := 5.0
const STARS := 420

const COLORS: Array[String] = ["high", "middle", "low", "cloud_lit", "cloud_dark", "on_land", "sun"]
## For each hour: the paint's colors, then power, windows, the row of lamps (color,
## energy), the soft light from above (color, energy), light everywhere (color, energy), stars.
const HOURS: Array[Dictionary] = [
	{"paint": ["#7f9cc4", "#d9b9c0", "#f6cfae", "#ffe2d2", "#a493b0", "#a99aa0", "#5a3420"], "power": 0.8, "windows": 0.2,
		"row": ["#ffc8a6", 1.0], "over": ["#c9cfe8", 0.8], "all": ["#aab0c8", 0.42], "stars": 0.0},
	{"paint": ["#3f83c9", "#78b2e2", "#c6e2ee", "#ffffff", "#b9cbdc", "#e8ead8", "#000000"], "power": 0.95, "windows": 0.0,
		"row": ["#fff4dc", 2.0], "over": ["#e6f1ff", 2.2], "all": ["#c6d6e2", 0.62], "stars": 0.0},
	{"paint": ["#45599c", "#a98fb8", "#ffb184", "#ffc09a", "#77699f", "#c49f88", "#8a3c0a"], "power": 0.78, "windows": 0.34,
		"row": ["#ffa558", 2.9], "over": ["#93a4e0", 0.7], "all": ["#8c89ab", 0.46], "stars": 0.0},
	{"paint": ["#070d22", "#0e1838", "#1b2a4e", "#232f52", "#0a1028", "#20304e", "#000000"], "power": 0.6, "windows": 0.75,
		"row": ["#6f8be0", 0.0], "over": ["#6f8be0", 0.6], "all": ["#3d4d80", 0.22], "stars": 1.0},
	{"paint": ["#030304", "#050506", "#08080a", "#070709", "#040405", "#060608", "#000000"], "power": 0.4, "windows": 1.16,
		"row": ["#ffffff", 0.0], "over": ["#b9c4d8", 0.1], "all": ["#4a5160", 0.12], "stars": 0.0},
]

var _paint: ShaderMaterial
var _row: Array[SpotLight3D] = []
var _over: Array[SpotLight3D] = []
var _row_faces: StandardMaterial3D
var _stars: MultiMeshInstance3D
var _star_glow: StandardMaterial3D
var _twinkle := 0.0
var _now: Dictionary = {}
var _from: Dictionary = {}
var _to: Dictionary = {}
var _part := 1.0
var _world: WorldEnvironment
var _before: Environment
var _hum: AudioStreamPlayer3D
var _crickets: AudioStreamPlayer3D
var _city: Node3D


func _ready() -> void:
	_paint = (Blocks.material("suburb_paint_sky") as ShaderMaterial).duplicate() as ShaderMaterial
	var sheet := part(_sheet(), Vector3.ZERO)
	sheet.name = "Sheet"
	sheet.material_override = _paint
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hang_lamps()
	_hang_stars()
	FloorManager.when_complete(_simple_shadows)
	for node: Node in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		_world = node as WorldEnvironment
	if _world != null and _world.environment != null:
		_before = _world.environment
		_world.environment = _before.duplicate() as Environment
		_world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_city = get_tree().root.find_child("City", true, false) as Node3D
	var look := Timer.new()
	look.name = "Look"
	look.wait_time = 0.2
	look.autostart = true
	look.timeout.connect(_show_city)
	add_child(look)
	_hum = loop("loop_suburb_evening", Vector3(0, 5, 5), -14.0, 60.0)
	_hum.unit_size = 30.0
	_hum.play()
	_crickets = loop("loop_suburb_crickets", Vector3(-9, 0.6, -6), -20.0, 60.0)
	_crickets.unit_size = 14.0
	var town := SuburbTown.of(self)
	_now = _values(HOURS[town.hour])
	_apply()
	town.hour_changed.connect(_turn)
	hear_crickets()


## The city can only be seen from upstairs at the back of No. 6, and is a lot to draw for nobody.
func _show_city() -> void:
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(_city) and camera != null:
		var at := to_local(camera.global_position)
		_city.visible = at.y > 2.4 and at.x < -14.5 and at.z > 3.0 and at.z < 13.6


func _exit_tree() -> void:
	if is_instance_valid(_city):
		_city.visible = true
	if _before != null and is_instance_valid(_world):
		_world.environment = _before


## The tape runs in the evening and at night, unless it was switched off at the desk.
func hear_crickets() -> void:
	var town := SuburbTown.of(self)
	var wanted: bool = town.hour in [SuburbTown.Hour.EVENING, SuburbTown.Hour.NIGHT] and not town.memory.get("no_crickets", false)
	if wanted != _crickets.playing:
		_crickets.playing = wanted


## Jumps if the player has only just arrived, and fades otherwise.
func _turn(hour: SuburbTown.Hour) -> void:
	hear_crickets()
	_from = _now.duplicate()
	_to = _values(HOURS[hour])
	_part = 0.0 if SuburbTown.of(self).get_node(^"Pace").is_inside_tree() and is_node_ready() and get_tree().get_frame() > 10 else 1.0
	set_process(true)


func finish() -> void:
	_part = 1.0
	_process(0.0)


func _process(delta: float) -> void:
	if not _to.is_empty():
		_part = minf(_part + delta / SECONDS, 1.0)
		var t := smoothstep(0.0, 1.0, _part)
		for key: String in _to:
			_now[key] = lerp(_from[key], _to[key], t)
		_apply()
		if _part >= 1.0:
			_to = {}
	_twinkle += delta
	if _stars.visible:
		_star_glow.emission_energy_multiplier = float(_now.stars) * (3.2 + 0.25 * sin(_twinkle * 1.7))
	elif _to.is_empty():
		set_process(false)


func _values(hour: Dictionary) -> Dictionary:
	var values := {"power": hour.power, "windows": hour.windows, "stars": hour.stars}
	for i: int in COLORS.size():
		values[COLORS[i]] = Color(String(hour.paint[i]))
	for key: String in ["row", "over", "all"]:
		values[key] = Color(String(hour[key][0]))
		values[key + "_energy"] = float(hour[key][1])
	return values


func _apply() -> void:
	for key: String in COLORS + (["power", "windows"] as Array[String]):
		_paint.set_shader_parameter(key, _now[key])
	for light: SpotLight3D in _row:
		light.light_color = _now.row
		light.light_energy = float(_now.row_energy) * float(light.get_meta(&"share"))
		light.visible = light.light_energy > 0.01
	_row_faces.emission = _now.row
	_row_faces.emission_energy_multiplier = float(_now.row_energy) * 3.0
	for light: SpotLight3D in _over:
		light.light_color = _now.over
		light.light_energy = float(_now.over_energy) * float(light.get_meta(&"share"))
	_stars.visible = float(_now.stars) > 0.01
	if _world != null and _world.environment != null and _world.environment != _before:
		_world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_world.environment.ambient_light_color = _now.all
		_world.environment.ambient_light_energy = _now.all_energy


## Four work lamps on a pipe, over the roof of the house on the right.
func _hang_lamps() -> void:
	_row_faces = StandardMaterial3D.new()
	_row_faces.albedo_color = Color("#fff0dc")
	_row_faces.emission_enabled = true
	tube([Vector3(-10.2, 7.35, 1.6), Vector3(-10.2, 7.35, 13.2)], 0.025, "#2a2b2e r0.5 m1")
	for i: int in 4:
		var at := Vector3(-10.2, 7.12, 2.6 + i * 3.1)
		var aim := Vector3(9.5, 0.6, at.z * 0.55 + 3.6)
		var head := pivot(at)
		head.basis = Basis.looking_at(aim - at)
		tube([Vector3(0, 0, 0.05), Vector3(0, 0.23, 0.05)], 0.012, "#2a2b2e r0.5 m1", head)
		rounded(Vector3(0.42, 0.3, 0.16), 0.02, Vector3(0, 0, 0.06), "#d8a824 r0.5", head)
		var face := part(Blocks.box_mesh(Vector3(0.36, 0.24, 0.01), "light_panel"), Vector3(0, 0, -0.025), head)
		face.material_override = _row_faces
		var light := _spot(at + (aim - at).normalized() * 0.2, aim, 46.0, 34.0, i % 2 == 1)
		light.set_meta(&"share", 1.35 if i % 2 == 1 else 0.6)
		_row.append(light)
	# Behind the houses there are only two, and they are aimed at nothing much.
	for x: float in [-13.0, 13.0]:
		var at := Vector3(x, 7.4, -13.6)
		var light := _spot(at, Vector3(x * 0.3, 0, -5.0), 62.0, 22.0, true)
		light.set_meta(&"share", 0.5)
		_row.append(light)
	for at: Vector3 in [Vector3(0, 7.5, 7.4), Vector3(-13, 7.5, -8), Vector3(0, 7.5, -10), Vector3(13, 7.5, -8)]:
		var light := _spot(at, at + Vector3.DOWN, 68.0, 17.0, at.z > 0)
		light.set_meta(&"share", 1.0)
		light.spot_angle_attenuation = 0.35
		_over.append(light)


func _spot(at: Vector3, aim: Vector3, angle: float, reach: float, shadow: bool) -> SpotLight3D:
	var light := SpotLight3D.new()
	light.spot_angle = angle
	light.spot_range = reach
	light.spot_attenuation = 0.35
	light.spot_angle_attenuation = 0.7
	light.shadow_enabled = shadow
	light.shadow_blur = 1.6
	light.shadow_bias = 0.04
	light.light_specular = 0.25
	light.light_bake_mode = Light3D.BAKE_DISABLED
	add_child(light)
	light.position = at
	light.basis = Basis.looking_at(aim - at, Vector3.FORWARD if absf((aim - at).normalized().y) > 0.98 else Vector3.UP)
	return light


## The houses throw the shadows of plain blocks. Their hundreds of parts would
## otherwise be drawn again for every lamp.
func _simple_shadows() -> void:
	var generated := get_parent().get_parent()
	for group: String in ["Rooms", "Walls", "Stairs", "Rails", "Wells"]:
		for node: Node in generated.get_node(group).find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for prop: Node in get_parent().get_children():
		var kind := prop.scene_file_path.get_file()
		if "_house_" in kind or "_shell" in kind or "_curtain" in kind or "_light" in kind:
			for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
				(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]:
		_block(Vector3(8.2, 5.4, 9.6), Vector3(side * 15.2, 2.7, 8.5), 1.7, true)
	_block(Vector3(9.0, 2.5, 7.3), Vector3(2.6, 4.2, -0.85), 1.55, false)
	_block(Vector3(9.0, 2.9, 5.7), Vector3(2.6, 1.45, -1.75), 0.0, false)
	_block(Vector3(5.0, 2.7, 0.1), Vector3(-4.6, 1.35, -4.5), 0.0, false)
	_block(Vector3(0.1, 2.7, 5.7), Vector3(-7.1, 1.35, -1.65), 0.0, false)
	_block(Vector3(5.0, 0.05, 5.8), Vector3(-4.6, 2.75, -1.65), 1.3, false)


func _block(size: Vector3, at: Vector3, roof: float, along_z: bool) -> void:
	var body := part(Blocks.box_mesh(size, "plaster"), at)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if roof > 0.0:
		var top := PrismMesh.new()
		top.size = Vector3(size.x if along_z else size.z, roof, size.z if along_z else size.x)
		var ridge := part(top, at + Vector3.UP * (size.y + roof) / 2.0)
		ridge.rotation.y = 0.0 if along_z else PI / 2.0
		ridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## Christmas bulbs pushed through the boards, on wires nobody hid.
func _hang_stars() -> void:
	_star_glow = StandardMaterial3D.new()
	_star_glow.albedo_color = Color("#fff4dc")
	_star_glow.emission_enabled = true
	_star_glow.emission = Color("#ffe9c4")
	var bulb := SphereMesh.new()
	bulb.radius = 0.016
	bulb.height = 0.04
	bulb.radial_segments = 6
	bulb.rings = 3
	bulb.material = _star_glow
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = bulb
	many.instance_count = STARS
	var dice := RandomNumberGenerator.new()
	dice.seed = 71
	for i: int in STARS:
		var at := Vector3(dice.randf_range(-18, 18), TOP - 0.015, dice.randf_range(-13, 12))
		if i % 4 == 0: # Low over the hills, where the street ends.
			at = Vector3(dice.randf_range(-10.6, 10.6), dice.randf_range(3.9, 6.2), SOUTH - 0.02)
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * dice.randf_range(0.6, 1.5)), at))
	_stars = MultiMeshInstance3D.new()
	_stars.multimesh = many
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stars)


## Upright boards that curve over into the ceiling, with rounded corners.
func _sheet() -> ArrayMesh:
	const TURNS := 6
	var outline: Array[Vector2] = [] # From above, and how each point faces.
	var ways: Array[Vector2] = []
	var middles: Array[Vector2] = [Vector2(HALF.x, SOUTH), Vector2(-HALF.x, SOUTH), Vector2(-HALF.x, -HALF.y), Vector2(HALF.x, -HALF.y)]
	for i: int in 4:
		var corner := middles[i]
		var center := corner - corner.sign() * COVE
		for step: int in TURNS + 1:
			var way := Vector2.RIGHT.rotated(PI / 2.0 * (i + float(step) / TURNS))
			outline.append(center)
			ways.append(way)
	var profile: Array[Vector2] = [Vector2(COVE, -0.05), Vector2(COVE, 2.0), Vector2(COVE, 4.2), Vector2(COVE, TOP - COVE)]
	for step: int in range(1, TURNS + 1):
		var angle := PI / 2.0 * step / TURNS
		profile.append(Vector2(COVE * cos(angle), TOP - COVE + COVE * sin(angle)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := outline.size()
	for level: int in profile.size() - 1:
		for i: int in count:
			var j := (i + 1) % count
			var corners: Array[Vector3] = []
			for pick: Vector2i in [Vector2i(i, level), Vector2i(j, level), Vector2i(j, level + 1), Vector2i(i, level + 1)]:
				var flat := outline[pick.x] + ways[pick.x] * maxf(profile[pick.y].x, 0.0)
				corners.append(Vector3(flat.x, profile[pick.y].y, flat.y))
			for k: int in [0, 2, 1, 0, 3, 2]:
				tool.set_normal(-Vector3(ways[i].x, 0, ways[i].y))
				tool.add_vertex(corners[k])
	var flat_center := Vector3(0, TOP, (SOUTH - HALF.y) / 2.0)
	for i: int in count:
		var j := (i + 1) % count
		for point: Vector3 in [Vector3(outline[i].x, TOP, outline[i].y), flat_center, Vector3(outline[j].x, TOP, outline[j].y)]:
			tool.set_normal(Vector3.DOWN)
			tool.add_vertex(point)
	return tool.commit()
