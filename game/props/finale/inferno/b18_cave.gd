class_name B18Cave
extends Prop
## The cave on the other side: Lucifer's legs, the brook that has worn its way down to them, and the round
## opening "whence we came forth to rebehold the stars". When the player has come through, it grows light.

const STARS := "res://data/finale/b18_stars.json" # Name, right ascension, declination (J2000), brightness and color.
const SKY := 57.0 # How high the stars hang. Not far above the opening, so that the same ones stand in it from everywhere.
const MIDDLE := Vector2(187.4, -59.9) # Right ascension and declination of what stands over the opening: the four stars of the Southern Cross.
const WAKING := 7.0 # Seconds.

## How light it has become, from 0 to 1.
var light := 0.0

var _brook := ShaderMaterial.new()
var _beam: ShaderMaterial
var _night := ShaderMaterial.new()
var _star := ShaderMaterial.new()
var _rings: Array[Vector4] = [Vector4(0, 0, 99, 0), Vector4(0, 0, 99, 0), Vector4(0, 0, 99, 0), Vector4(0, 0, 99, 0)]
var _next := 0
var _last := Vector2.INF
var _water: AudioStreamPlayer3D
var _air: AudioStreamPlayer3D
var _shown := false


static func of(node: Node) -> B18Cave:
	return node.get_tree().get_first_node_in_group(&"b18_cave") as B18Cave


func _ready() -> void:
	add_to_group(&"b18_cave")
	light = 1.0 if Finale.act_is_done(-18) else 0.0
	var data := B18Lake.data()
	var holder := pivot(B18Lake.place(data.legs))
	var hide := B18Lake.of(self).flesh(Color("#6d5c50"))
	hide.set_shader_parameter(&"hide", Color("#4a3a2e"))
	hide.set_shader_parameter(&"ice", -1000.0)
	hide.set_shader_parameter(&"from_front", 2.2)
	hide.set_shader_parameter(&"bright", 0.30)
	hide.set_shader_parameter(&"shine", 0.12)
	hide.set_shader_parameter(&"rim", 0.35)
	B18Lake.body("legs", hide, holder)
	var rock := B18Lake.place(data.opening)
	_night.shader = load(B18Lake.FOLDER % "night")
	var sheet := QuadMesh.new()
	sheet.size = Vector2(44, 44)
	sheet.orientation = PlaneMesh.FACE_Y
	sheet.flip_faces = true
	var sky := part(sheet, Vector3(rock.x, 58, rock.z))
	sky.material_override = _night
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hang_stars()
	_beam = B18Lake.paint("glow")
	_beam.set_shader_parameter(&"beam", 1.0)
	_beam.set_shader_parameter(&"color", Color("#ffe6c4"))
	_beam.set_shader_parameter(&"drift", 0.05)
	for i: int in 3:
		var quad := QuadMesh.new()
		quad.size = Vector2(17, 50)
		var ray := part(quad, Vector3(2.2, 23.5, 9.0))
		ray.rotation = Vector3(0, PI * i / 3.0, -0.03)
		ray.material_override = _beam
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pour()
	var pool: Array = data.pool
	handle("Put a hand in the water", Vector3(2.4, 0.5, 2.4), Vector3(pool[0] + 1.6, -0.1, pool[1] + 0.9), _touch)
	_water = loop("loop_b18_brook", Vector3(2, 0, 13), -5.0, 34.0)
	_air = loop("loop_b18_stars", Vector3(3, 20, 9), -60.0, 60.0)
	show_light(false)


func _hang_stars() -> void:
	var middle := _toward(MIDDLE.x, MIDDLE.y)
	var north := (Vector3.UP - middle * middle.y).normalized()
	var east := north.cross(middle)
	var opening := B18Lake.place(B18Lake.data().opening)
	var kept: Array[Array] = []
	for row: Array in Building.read_json(STARS).stars:
		var way := _toward(row[1], row[2])
		var ahead := way.dot(middle)
		if ahead > 0.9: # On a flat sheet, nearly as large as in the real sky.
			var at := Vector2(way.dot(east), way.dot(north)) / ahead * SKY * 0.8
			if at.length() < 21.0:
				kept.append([at, row[3], row[4]])
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = sheet
	many.instance_count = kept.size()
	for i: int in kept.size():
		var at: Vector2 = kept[i][0]
		var strong := clampf((6.2 - float(kept[i][1])) / 5.6, 0.05, 1.0)
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.7, 2.6, strong)), Vector3(opening.x + at.x, SKY, opening.z + at.y)))
		var warm := clampf((float(kept[i][2]) + 0.2) / 1.8, 0.0, 1.0)
		var tint := Color(0.72, 0.84, 1.0).lerp(Color(1.0, 0.78, 0.52), warm)
		many.set_instance_custom_data(i, Color(tint.r, tint.g, tint.b, strong))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	_star.shader = load(B18Lake.FOLDER % "star")
	_star.render_priority = 5
	node.material_override = _star
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


static func _toward(ascension: float, declination: float) -> Vector3:
	var a := deg_to_rad(ascension)
	var d := deg_to_rad(declination)
	return Vector3(cos(d) * cos(a), sin(d), cos(d) * sin(a))


## The water: a ribbon along the brook, which ends in the pool.
func _pour() -> void:
	var curve := Curve3D.new()
	var points: Array = B18Lake.data().brook
	for i: int in points.size():
		var here := Vector3(points[i][0], 0, points[i][1])
		var before: Array = points[maxi(i - 1, 0)]
		var after: Array = points[mini(i + 1, points.size() - 1)]
		var pull := Vector3(float(after[0]) - float(before[0]), 0, float(after[1]) - float(before[1])) * 0.17
		curve.add_point(here, -pull, pull)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long := curve.get_baked_length()
	var steps := 90
	for i: int in steps + 1:
		var at := curve.sample_baked(long * i / steps)
		var ahead := (curve.sample_baked(minf(long * i / steps + 0.1, long)) - curve.sample_baked(maxf(long * i / steps - 0.1, 0.0))).normalized()
		var side := ahead.cross(Vector3.UP)
		for j: int in 5:
			var out := (j - 2) * 0.62
			tool.set_uv(Vector2(out, long * i / steps))
			tool.set_color(Color(1, 1, 1, 0.0 if j == 0 or j == 4 else 1.0))
			tool.add_vertex(at + side * out + Vector3.UP * lerpf(-0.10, -0.24, float(i) / steps))
	for i: int in steps:
		for j: int in 4:
			var a := i * 5 + j
			for index: int in [a, a + 1, a + 5, a + 1, a + 6, a + 5]:
				tool.add_index(index)
	_brook.shader = load(B18Lake.FOLDER % "brook")
	var ribbon := part(tool.commit(), Vector3.ZERO)
	ribbon.material_override = _brook
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pool: Array = B18Lake.data().pool
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 41:
		var a := TAU * i / 40.0
		for r: float in [0.0, 0.8, 1.0]:
			var at := Vector3(float(pool[0]) + cos(a) * r * float(pool[2]), -0.23, float(pool[1]) + sin(a) * r * float(pool[2]))
			tool.set_uv(Vector2(at.x, at.z * 0.15))
			tool.set_color(Color(1, 1, 1, 1.0 if r < 1.0 else 0.0))
			tool.add_vertex(at)
	for i: int in 40:
		for j: int in 2:
			var a := i * 3 + j
			for index: int in [a, a + 1, a + 3, a + 1, a + 4, a + 3]:
				tool.add_index(index)
	var still := part(tool.commit(), Vector3.ZERO)
	still.material_override = _brook
	still.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The light, as it is now. Only while the player is on this side.
func show_light(shown: bool) -> void:
	_shown = shown
	visible = shown
	if shown != _water.playing:
		_water.playing = shown
		_air.playing = shown
	if not shown:
		return
	var ground := FinaleGround.of(self)
	var key: Dictionary = ground.look.cave.key_a
	ground.shine("key_a", Color("#b9cbe8").lerp(Color(String(key.color)), light), float(key.energy) * lerpf(0.30, 1.0, light))
	_beam.set_shader_parameter(&"strength", lerpf(0.05, 0.20, light))
	_night.set_shader_parameter(&"dawn", light)
	_star.set_shader_parameter(&"shown", lerpf(0.75, 1.0, light))
	_brook.set_shader_parameter(&"wake", light)
	_air.volume_db = lerpf(-40.0, -13.0, light)


func wake() -> void:
	sound("b18_dawn", Vector3(3, 20, 9), -4.0)
	create_tween().tween_method(func(to: float) -> void:
		light = to
		if _shown:
			show_light(true), light, 1.0, WAKING).set_trans(Tween.TRANS_SINE)


func _touch(_player: Player) -> void:
	var ahead := -get_viewport().get_camera_3d().global_basis.z
	var from := get_viewport().get_camera_3d().global_position
	var down := (global_position.y - 0.23 - from.y) / minf(ahead.y, -0.15)
	_ring(Vector2(from.x + ahead.x * down, from.z + ahead.z * down), 1.0)
	sound("b18_water", to_local(from + ahead * down), -6.0, randf_range(0.92, 1.08))


func _ring(at: Vector2, strong: float) -> void:
	_rings[_next] = Vector4(at.x, at.y, 0.0, strong)
	_next = (_next + 1) % _rings.size()


func _physics_process(delta: float) -> void:
	if not _shown:
		return
	for i: int in _rings.size():
		_rings[i].z += delta
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		var at := to_local(player.global_position)
		var here := Vector2(player.global_position.x, player.global_position.z)
		if at.y < -0.24 and player.is_on_floor() and here.distance_to(_last) > 0.55: # Through the brook on foot.
			_last = here
			_ring(here, 0.6)
			sound("b18_water", at, -16.0, randf_range(1.1, 1.3))
	_brook.set_shader_parameter(&"rings", PackedVector4Array(_rings))
