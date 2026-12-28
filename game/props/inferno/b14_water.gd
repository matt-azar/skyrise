class_name InfernoBath
extends Prop
## The black water of B14: the basins, the film in the channel round the shaft and the two places where it runs over the
## edge. Drops make rings on it, whoever wades makes more, and now and then something slow goes along under it.

const LEVEL := -14
const NEAR := 2 ## Levels from which it is seen through the shaft.
const WATER := preload("res://game/props/inferno/b14_water.gdshader")
const POUR := preload("res://game/props/inferno/b14_pour.gdshader")
const HIGH := 0.1
const FILM := 0.03
const BASINS: Array[Rect2] = [Rect2(11.35, -4.98, 6.6, 33.9), Rect2(-17.95, -4.98, 6.6, 33.9), Rect2(-11.35, 26.35, 22.7, 2.6)]
const FILMS: Array[Rect2] = [Rect2(-4.2, 22.0, 12.5, 1.3), Rect2(7.0, 12.45, 1.3, 9.55), Rect2(-8.3, 6.7, 16.6, 1.3), Rect2(7.0, 8.0, 1.3, 1.55), Rect2(-8.3, 8.0, 1.3, 11.85), Rect2(1.2, 23.3, 1.2, 3.05)]
const POURS: Array[Vector3] = [Vector3(-2.0, 0.04, 8.05), Vector3(1.8, 0.04, 21.95)]
const POUR_WIDE := 1.15
const POUR_LONG := 24.6
## Where the something goes, in the basins: down one side, through the south one and back.
const COURSE: Array[Vector2] = [Vector2(14.6, -2.5), Vector2(15.2, 5.0), Vector2(13.4, 13.0), Vector2(14.8, 21.0), Vector2(14.0, 27.0), Vector2(8.0, 27.7), Vector2(0.0, 27.6), Vector2(-8.0, 27.7),
	Vector2(-14.2, 26.8), Vector2(-15.0, 19.0), Vector2(-13.2, 11.0), Vector2(-14.8, 4.5)]

var _look := ShaderMaterial.new()
var _course := Curve2D.new()
var _rings: Array[Vector4] = []
var _next := 0
var _drip := 1.0
var _along := 6.0
var _slow := 0.0 # How strongly it stirs just now.
var _wait := 8.0
var _left := 0.0
var _step := 0.0
var _boat: Node3D
var _loops: Array[AudioStreamPlayer3D] = []
var _was_near := false


func _ready() -> void:
	_look.shader = WATER
	_look.set_shader_parameter(&"base", Building.elevation(LEVEL))
	_rings.resize(8)
	_rings.fill(Vector4.ZERO)
	for i: int in COURSE.size():
		var way := (COURSE[mini(i + 1, COURSE.size() - 1)] - COURSE[maxi(i - 1, 0)]) / 6.0
		_course.add_point(COURSE[i], -way, way)
	var water := part(_sheets(), Vector3.ZERO)
	water.name = "Water"
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in POURS.size():
		_pour(i)
	_boat = pivot(Vector3(-15.1, -0.03, 11.0))
	var hull := (load("res://art/models/basement_rowboat/basement_rowboat.gltf") as PackedScene).instantiate() as Node3D
	_boat.add_child(hull)
	Blocks.light_from_probes(_boat)
	var body := StaticBody3D.new()
	_boat.add_child(body)
	Blocks.add_shape(body, "Shape", Vector3(3.3, 0.5, 1.1), Vector3(0.25, 0.27, 0))
	lamp(Vector3(-13.6, 2.6, 1.6), Color("9fdcae"), 1.5, 6.5).distance_fade_enabled = false # On the diving stage.
	_loops = [loop("loop_inferno_b14_water", Vector3(13.0, 0.4, 12.0), -8.0, 24.0), loop("loop_inferno_b14_water", Vector3(-13.0, 0.4, 16.0), -8.0, 24.0),
		loop("loop_inferno_b14_pour", POURS[0], -9.0, 16.0), loop("loop_inferno_b14_pour", POURS[1], -9.0, 16.0)]


## A ring that spreads from a place in the level's own meters.
func ring(at: Vector2, strength := 1.0) -> void:
	_rings[_next] = Vector4(at.x, at.y, 0.0, strength)
	_next = (_next + 1) % _rings.size()


func is_water(at: Vector2) -> bool:
	return BASINS.any(func(basin: Rect2) -> bool: return basin.has_point(at))


func _sheets() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for sheet: Array in [[BASINS, HIGH], [FILMS, FILM]]:
		var rects: Array[Rect2] = sheet[0]
		var y: float = sheet[1]
		for r: Rect2 in rects:
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				tool.add_vertex(Vector3(r.position.x + r.size.x * corner.x, y, r.position.y + r.size.y * corner.y))
	tool.set_material(_look)
	return tool.commit()


func _pour(which: int) -> void:
	var look := ShaderMaterial.new()
	look.shader = POUR
	look.set_shader_parameter(&"base", Building.elevation(LEVEL))
	look.set_shader_parameter(&"seed", 3.7 * which)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 24
	var inward := 1.0 if which == 0 else -1.0
	for i: int in ROWS + 1:
		var down := POUR_LONG * pow(float(i) / ROWS, 1.6)
		var out := minf(0.06 * sqrt(down), 0.22) * inward # It leaves the edge a little.
		for side: float in [0.0, 1.0]:
			tool.set_uv(Vector2(side, down))
			tool.add_vertex(Vector3((side - 0.5) * POUR_WIDE * (1.0 + down * 0.012), -down, out))
	for i: int in ROWS:
		for corner: int in [0, 1, 3, 0, 3, 2]:
			tool.add_index(i * 2 + corner)
	tool.set_material(look)
	var made := part(tool.commit(), POURS[which])
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.name = "Pour%d" % which


func _process(delta: float) -> void:
	var floors := FloorManager.containing(self)
	var near := floors != null and absi(floors.level - LEVEL) <= NEAR
	if near != _was_near:
		_was_near = near
		for speaker: AudioStreamPlayer3D in _loops:
			if near:
				speaker.play(randf() * 6.0)
			else:
				speaker.stop()
	if not near:
		return
	for i: int in _rings.size():
		var r := _rings[i]
		if r.w > 0.0:
			r.z += delta
			_rings[i] = r if r.z < 7.0 else Vector4.ZERO
	_look.set_shader_parameter(&"rings", _faded())
	_drip -= delta
	if _drip < 0.0:
		_drip = randf_range(1.6, 5.0)
		var basin := BASINS[randi() % BASINS.size()]
		var at := basin.position + basin.size * Vector2(randf_range(0.1, 0.9), randf_range(0.05, 0.95))
		ring(at, randf_range(0.35, 0.7))
		sound("gym_baths_drip", Vector3(at.x, 0.2, at.y), -14.0, randf_range(0.75, 1.1))
	_stir(delta)
	_wade(delta)
	var beat := Time.get_ticks_msec() * 0.001
	_boat.rotation = Vector3(sin(beat * 0.5) * 0.008, 1.15 + sin(beat * 0.045) * 0.22, sin(beat * 0.37 + 1.0) * 0.012)
	_boat.position.x = -15.1 + sin(beat * 0.06) * 0.35


func _faded() -> Array[Vector4]:
	var result: Array[Vector4] = []
	for r: Vector4 in _rings:
		result.append(Vector4(r.x, r.y, r.z, r.w * exp(-r.z * 0.55)))
	return result


## It moves for a while, goes still, and moves again further on.
func _stir(delta: float) -> void:
	_wait -= delta
	if _wait < 0.0:
		_left = randf_range(9.0, 16.0)
		_wait = _left + randf_range(14.0, 34.0)
		sound("inferno_b14_stir", _under(), -10.0, randf_range(0.8, 1.0))
	_left -= delta
	_slow = move_toward(_slow, 1.0 if _left > 0.0 else 0.0, delta * 0.35)
	_along = fposmod(_along + delta * 0.62 * _slow, _course.get_baked_length() * 2.0)
	var at := _under()
	var ahead := _place(_along + 0.4)
	_look.set_shader_parameter(&"stir", Vector4(at.x, at.z, _slow, 0.0))
	_look.set_shader_parameter(&"stir_way", (ahead - Vector2(at.x, at.z)).normalized())
	_step -= delta
	if _slow > 0.6 and _step < 0.0:
		_step = 2.6
		ring(Vector2(at.x, at.z), 0.6)


func _place(along: float) -> Vector2:
	var whole := _course.get_baked_length()
	along = fposmod(along, whole * 2.0)
	return _course.sample_baked(along if along < whole else whole * 2.0 - along, true)


func _under() -> Vector3:
	var at := _place(_along)
	return Vector3(at.x, HIGH, at.y)


func _wade(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var at := to_local(player.global_position)
	if at.y > 0.12 or at.y < -0.3 or not is_water(Vector2(at.x, at.z)):
		return
	var moved := Vector2(player.velocity.x, player.velocity.z).length()
	if moved > 0.4 and fmod(Time.get_ticks_msec() * 0.001, 0.55) < _delta:
		ring(Vector2(at.x, at.z), 1.0)
		sound("gym_pool_splash_plop", at, -20.0, randf_range(0.7, 0.9))
