class_name D95Window
extends Node3D
## The last place: an ordinary window of the building in an ordinary piece of wall, a few boards,
## a chair, a lamp, the poem, and the building itself as a small model on the sill.
## It stands on the floor of the level and faces north, toward the elevator.

signal opened

const Z := 8.8 ## The wall's inner face.
const THICK := 0.3
const HALF := 1.3 ## Of the opening.
const LOW := 0.38
const HIGH := 2.68
const WALL := Vector2(4.8, 3.25)
const RAIL := 1.62 ## Where the two sashes meet.
const TOWER := 1.08
const TOWER_AT := Vector3(0.34, 0.41, 8.5) ## Its street, on a round stand before the window.
const GLOW := preload("res://game/props/finale/paradiso/d95_glow.gdshader")
const SEAT := Vector3(0, 0.5, 7.0)
const CHAIR := "res://game/props/generated/hotel_armchair_red.tscn" ## Not preloaded: see "Code" in CLAUDE.md.
const WARM := Color("#ffc98a")

var tower := FinaleTower.new()
var seat := Seat.new()
var is_open := false
var last := "" ## Another floor than the one given up, for pictures.
static var whole := false ## For pictures: as if the player had been everywhere.

var _sash: Node3D
var _name: Label3D # Made with the room: this script starts on the reading thread.
var _lamp: OmniLight3D
var _shade: MeshInstance3D
var _glow := StandardMaterial3D.new()
var _day: OmniLight3D
var _dusk: OmniLight3D
var _around: OmniLight3D # What the walls give back, so that no shade is black.
var _lamp_on := false
var _warmth: OmniLight3D # What the last window throws on the sill.
var _halo := ShaderMaterial.new()
var _halos: Array[MeshInstance3D] = [] # Round the window, and in the glass behind it.
var _answer: MeshInstance3D # A window across the city.
var _answer_paint := ShaderMaterial.new()
var _prop: Prop
var _outside: AudioStreamPlayer3D
var _solids: Array[CollisionShape3D] = []


func build(prop: Prop) -> void:
	_prop = prop
	prop.add_child(self)
	_build_wall()
	_build_sashes()
	_build_curtains()
	_build_things()
	seat.size = Vector3(0.8, 1.1, 0.8)
	seat.position = SEAT
	prop.add_child(seat)
	_outside = prop.loop("loop_city_far", Vector3(0, 1.4, Z + 0.4), -50.0, 30.0, self)
	stand(false)


## Whether the room is there.
func stand(on: bool) -> void:
	visible = on
	for solid: CollisionShape3D in _solids:
		solid.set_deferred(&"disabled", not on)
	for thing: Node in find_children("*", "Interactable", true, false):
		(thing as Interactable).enabled = on
	if on and not _outside.playing:
		_outside.play()
	elif not on:
		_outside.stop()


## The floor given up on 84 lights again. If none was, the one the player stands on does.
static func last_floor() -> String:
	var given := Finale.given_up()
	return given if not given.is_empty() and not Building.storeys(given).is_empty() else String(Building.stop_at(Finale.LAST).floor)


## Every window of the small building is out.
func darken() -> void:
	for level: int in FinaleTower.COUNT:
		tower.light_level(level + FinaleTower.LOW, 0.0, 0.0)
	tower.material.set_shader_parameter(&"star", 0.0)
	_warm(0.0)


## All of them light, one after another over some seconds.
func light_tower(seconds := 0.0) -> void:
	var route := FinaleTower.route()
	if whole:
		for stop: Dictionary in Building.stops() + Building.finale():
			if String(stop.floor) not in route:
				route.append(String(stop.floor))
	for i: int in route.size():
		if seconds <= 0.0:
			tower.light(route[i], 1.0, 0.0)
		elif not tower.is_lit(route[i]):
			var tween := create_tween()
			tween.tween_interval(seconds * i / route.size())
			tween.tween_callback(tower.light.bind(route[i], 1.0, 1.0, 0.6))
	tower.material.set_shader_parameter(&"star", 0.6)
	if seconds > 0.0:
		create_tween().tween_method(_warm, 1.0, 0.0, seconds)
	else:
		_warm(0.0)


## The dark window comes back, with its name beside it for a while. It is the only light there is.
func light_last(seconds := 2.4) -> void:
	var id := last if not last.is_empty() else last_floor()
	tower.light(id, 2.4, seconds, 1.5 if seconds > 0.0 else 0.0)
	var at := tower.position + Vector3.UP * tower.height_of(id) * TOWER
	_warmth.position = at + Vector3(0, 0, -0.42)
	_halos[0].position = at.move_toward(Vector3(0, 1.24, 7.0), 0.25) # Toward the chair.
	_halos[1].position = Vector3(at.x, at.y, 2.0 * (Z + 0.16) - at.z) # Mirrored by the pane.
	if seconds <= 0.0:
		_warm(1.0)
	else:
		create_tween().tween_method(_warm, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
	_say(id, 7.0, seconds)


## Somewhere across the city somebody has lit a window too.
func answer(city: City, seconds := 2.4) -> void:
	var eye := to_global(Vector3(0, 1.24, 7.0))
	var found: Dictionary = {}
	for i: int in 60: # A wall that faces here, on the free side of the window.
		var spot := to_global(Vector3(-0.35 - 0.07 * (i % 10), 0.98 - 0.05 * (i / 10), Z + 0.15))
		var hit := city.pick(eye, (spot - eye).normalized())
		if not hit.is_empty() and eye.distance_to(hit.point) > 120.0 and eye.distance_to(hit.point) < 5000.0 and absf((hit.point as Vector3).y - (hit.box as AABB).end.y) > 4.0:
			found = hit
			break
	if found.is_empty():
		return
	var far := eye.distance_to(found.point)
	_answer.global_position = (found.point as Vector3) + (eye - (found.point as Vector3)).normalized() * 3.0
	_answer.scale = Vector3.ONE * far * 0.05
	var set_power := func(to: float) -> void: _answer_paint.set_shader_parameter(&"power", to)
	if seconds <= 0.0:
		set_power.call(1.0)
	else:
		create_tween().tween_method(set_power, 0.0, 1.0, seconds)


func _warm(share: float) -> void:
	_warmth.light_energy = 0.55 * share
	_warmth.visible = share > 0.0
	_halo.set_shader_parameter(&"power", share)
	for halo: MeshInstance3D in _halos:
		halo.visible = share > 0.0


## The room's own light by day, and what the evening outside sends in.
func shine(day: float, evening := 1.0) -> void:
	_day.light_energy = day * 1.5
	_day.visible = day > 0.01
	_around.light_energy = lerpf(0.1, 0.45, maxf(day, evening * 0.6))
	_dusk.light_energy = (1.0 - day) * lerpf(0.3, 1.1, evening)


func light_lamp(on: bool, seconds := 0.0) -> void:
	_lamp_on = on
	var tween := create_tween().set_parallel()
	tween.tween_property(_lamp, "light_energy", 1.15 if on else 0.0, seconds)
	tween.tween_property(_glow, "emission_energy_multiplier", 1.5 if on else 0.0, seconds)


## The city comes in when the window is up.
func open_window(on: bool) -> void:
	is_open = on
	opened.emit()
	_prop.sound("moby_cabin_window_up" if on else "moby_cabin_window_down", Vector3(0, 1.2, Z), -10.0)
	var tween := create_tween().set_parallel()
	tween.tween_property(_sash, "position:y", 0.82 if on else 0.0, 1.1).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_outside, "volume_db", hear(), 1.4)


func hear() -> float:
	return -9.0 if is_open else -24.0


func quiet(share: float) -> void:
	_outside.volume_db = lerpf(-60.0, hear(), share)


func _process(_delta: float) -> void:
	if not visible or _name.has_meta(&"busy"):
		return
	# Whoever looks at a window of the small building reads whose it is.
	var eye := get_viewport().get_camera_3d()
	var near := eye.global_position.distance_to(tower.global_position + Vector3.UP * 0.4) < 2.6
	var id := tower.seen_from(eye.global_position, -eye.global_basis.z) if near else ""
	if id.is_empty() or not tower.is_lit(id):
		_name.modulate.a = move_toward(_name.modulate.a, 0.0, _delta * 2.0)
		return
	_place_name(id)
	_name.modulate.a = move_toward(_name.modulate.a, 1.0, _delta * 3.0)


func _say(id: String, seconds: float, comes := 1.6) -> void:
	_place_name(id)
	_name.set_meta(&"busy", true)
	var tween := create_tween()
	tween.tween_property(_name, "modulate:a", 1.0, comes)
	tween.tween_interval(seconds)
	tween.tween_property(_name, "modulate:a", 0.0, 1.6)
	tween.tween_callback(_name.remove_meta.bind(&"busy"))


func _place_name(id: String) -> void:
	_name.text = FinaleTower.name_of(id) if not whole else String(Building.data().directory.get(id, Building.storeys(id)[0].name))
	_name.position = tower.position + Vector3(-0.27, tower.height_of(id) * TOWER, -0.1)


func _build_wall() -> void:
	var side := (WALL.x - HALF * 2.0) / 2.0
	var pieces: Array[Rect2] = [Rect2(-WALL.x / 2.0, 0, side, WALL.y), Rect2(HALF, 0, side, WALL.y), Rect2(-HALF, 0, HALF * 2.0, LOW), Rect2(-HALF, HIGH, HALF * 2.0, WALL.y - HIGH)]
	for piece: Rect2 in pieces:
		var middle := piece.get_center()
		_prop.box(Vector3(piece.size.x, piece.size.y, 0.12), Vector3(middle.x, middle.y, Z + 0.06), "pent_wallpaper", self)
		_prop.box(Vector3(piece.size.x, piece.size.y, 0.18), Vector3(middle.x, middle.y, Z + 0.21), "cathedral_ashlar", self)
	_solid(Vector3(WALL.x, WALL.y, THICK), Vector3(0, WALL.y / 2.0, Z + THICK / 2.0))
	for x: float in [-1.0, 1.0]:
		_prop.rounded(Vector3(side, 0.2, 0.03), 0.008, Vector3(x * (HALF + side / 2.0), 0.18, Z - 0.012), "trim", self)
		_prop.rounded(Vector3(0.13, HIGH - LOW + 0.2, 0.05), 0.012, Vector3(x * (HALF + 0.055), (LOW + HIGH) / 2.0, Z - 0.02), "trim", self)
		_prop.box(Vector3(0.02, HIGH - LOW, THICK), Vector3(x * (HALF - 0.01), (LOW + HIGH) / 2.0, Z + THICK / 2.0), "trim", self)
	_prop.rounded(Vector3(HALF * 2.0, 0.2, 0.03), 0.008, Vector3(0, 0.18, Z - 0.012), "trim", self)
	_prop.rounded(Vector3(HALF * 2.0 + 0.3, 0.16, 0.06), 0.014, Vector3(0, HIGH + 0.08, Z - 0.02), "trim", self)
	_prop.rounded(Vector3(HALF * 2.0 + 0.4, 0.05, 0.09), 0.016, Vector3(0, HIGH + 0.18, Z - 0.035), "trim", self)
	_prop.box(Vector3(HALF * 2.0, 0.02, THICK), Vector3(0, HIGH - 0.01, Z + THICK / 2.0), "trim", self)
	# The sill, deep enough for things to stand on.
	_prop.rounded(Vector3(HALF * 2.0 + 0.34, 0.045, 0.34), 0.014, Vector3(0, LOW + 0.005, Z - 0.05), "trim", self)
	_prop.rounded(Vector3(HALF * 2.0 + 0.12, 0.08, 0.22), 0.01, Vector3(0, LOW - 0.04, Z + THICK + 0.05), "cathedral_ashlar", self)
	_prop.rounded(Vector3(WALL.x, 0.09, 0.07), 0.02, Vector3(0, WALL.y - 0.045, Z - 0.03), "trim", self)
	_prop.rounded(Vector3(HALF * 2.0 + 0.16, 0.26, 0.17), 0.01, Vector3(0, LOW - 0.15, Z - 0.085), "trim", self)
	# A few boards and a rug.
	_prop.box(Vector3(WALL.x, 0.08, 3.5), Vector3(0, 0.04, Z - 1.75), "pent_parquet", self)
	_prop.box(Vector3(2.7, 0.012, 2.1), Vector3(0, 0.085, Z - 1.5), "penthouse_library_rug", self)
	_solid(Vector3(WALL.x, 0.08, 3.5), Vector3(0, 0.04, Z - 1.75))


func _build_sashes() -> void:
	_sash = _prop.pivot(Vector3.ZERO, self)
	_add_sash(_sash, LOW + 0.02, RAIL + 0.03, Z + 0.13)
	_add_sash(self, RAIL - 0.03, HIGH - 0.02, Z + 0.18)
	for x: float in [-0.32, 0.32]:
		_prop.rounded(Vector3(0.12, 0.018, 0.03), 0.006, Vector3(x, LOW + 0.06, Z + 0.095), "brass", _sash)
	var grip := _prop.handle("Open", Vector3(1.1, 0.3, 0.16), Vector3(-0.6, LOW + 0.17, Z + 0.06), func(_by: Player) -> void: open_window(not is_open), self)
	opened.connect(func() -> void:
		grip.prompt = "Close" if is_open else "Open")


func _add_sash(under: Node3D, low: float, high: float, z: float) -> void:
	const BAR := 0.055
	var wide := HALF * 2.0 - 0.04
	for y: float in [low + BAR / 2.0, high - BAR / 2.0]:
		_prop.box(Vector3(wide, BAR, 0.045), Vector3(0, y, z), "trim", under)
	for x: float in [-1.0, 1.0]:
		_prop.box(Vector3(BAR, high - low, 0.045), Vector3(x * (wide - BAR) / 2.0, (low + high) / 2.0, z), "trim", under)
	var pane := _prop.box(Vector3(wide - BAR * 2.0, high - low - BAR * 2.0, 0.004), Vector3(0, (low + high) / 2.0, z), "#a9bcd6 r0.04 a0.035", under)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_curtains() -> void:
	_prop.tube([Vector3(-1.95, 2.95, Z - 0.13), Vector3(1.95, 2.95, Z - 0.13)] as Array[Vector3], 0.014, "brass", self)
	for x: float in [-1.0, 1.0]:
		_prop.ball(0.03, Vector3(x * 1.96, 2.95, Z - 0.13), "brass", self)
		var cloth := _prop.part(_curtain(), Vector3(x * 1.62, 0.1, Z - 0.13), self)
		cloth.rotation.y = 0.0 if x > 0.0 else PI
		cloth.material_override = Blocks.material("fabric").duplicate() as Material
		(cloth.material_override as StandardMaterial3D).albedo_color = Color("#b9a98c")
		(cloth.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED


## A length of cloth, 0.6 m wide, in folds that open toward the hem.
func _curtain() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var at := func(u: float, v: float) -> Vector3:
		var deep := lerpf(0.05, 0.028, v)
		return Vector3((u - 0.5) * lerpf(0.68, 0.56, v) + 0.02 * sin(v * 5.0), v * 2.84, sin(u * 41.0 + 0.8 * sin(v * 2.0)) * deep + sin(u * 17.0) * 0.012)
	for i: int in 72:
		for j: int in 8:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				var uv := Vector2((i + corner.x) / 72.0, (j + corner.y) / 8.0)
				tool.set_uv(uv * Vector2(0.9, 2.84))
				tool.add_vertex(at.call(uv.x, uv.y))
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	return tool.commit()


func _build_things() -> void:
	var chair := (load(CHAIR) as PackedScene).instantiate() as Node3D
	for own: Node in chair.find_children("*", "Seat", true, false):
		own.free()
	chair.position = Vector3(0, 0.09, SEAT.z - 0.05)
	add_child(chair)
	for shape: Node in chair.find_children("*", "CollisionShape3D", true, false):
		_solids.append(shape as CollisionShape3D)
	# The building, before the window, so that it stands among the others outside.
	tower.position = TOWER_AT
	tower.scale = Vector3.ONE * TOWER
	tower.rotation.y = PI
	add_child(tower)
	tower.strength = 2.6
	_prop.cylinder(0.24, TOWER_AT.y - 0.09, Vector3(TOWER_AT.x, (TOWER_AT.y + 0.07) / 2.0, TOWER_AT.z), "pent_walnut", self)
	_solid(Vector3(0.44, 2.0, 0.44), TOWER_AT + Vector3.UP * 0.6)
	_warmth = _prop.lamp(TOWER_AT, WARM, 0.0, 1.9, self)
	_warmth.light_specular = 0.0
	# Against the window it is a dark shape, but for what comes out of its own windows and the lamp.
	for piece: Node in tower.get_children():
		if piece is VisualInstance3D:
			(piece as VisualInstance3D).layers = 1 << 11
	_warmth.light_cull_mask = 0xFFFFF & ~(1 << 11)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.5, 1.5)
	for paint: ShaderMaterial in [_halo, _answer_paint] as Array[ShaderMaterial]:
		paint.shader = GLOW
		paint.render_priority = 4
		paint.set_shader_parameter(&"power", 0.0)
	for i: int in 2:
		var halo := _prop.part(quad, TOWER_AT, self)
		halo.material_override = _halo
		halo.scale = Vector3.ONE * (1.0 if i == 0 else 0.6)
		_halos.append(halo)
	_answer = _prop.part(quad, TOWER_AT, self)
	_answer.material_override = _answer_paint
	for halo: MeshInstance3D in [_halos[0], _halos[1], _answer] as Array[MeshInstance3D]:
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_name = Label3D.new()
	_name.font = Lettering.font("garamond_italic")
	_name.font_size = 96
	_name.pixel_size = 0.0006
	_name.outline_size = 10
	_name.outline_modulate = Color(0.02, 0.03, 0.09, 0.7)
	_name.modulate = Color(1.0, 0.86, 0.6, 0.0)
	_name.rotation.y = PI
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name.no_depth_test = true
	_name.render_priority = 6
	add_child(_name)
	# The lamp, on a small table.
	var spot := Vector3(-1.05, 0.08, 7.75)
	_prop.cylinder(0.24, 0.03, spot + Vector3(0, 0.56, 0), "pent_walnut", self)
	_prop.cylinder(0.025, 0.54, spot + Vector3(0, 0.28, 0), "pent_walnut", self)
	_prop.cylinder(0.15, 0.025, spot + Vector3(0, 0.0125, 0), "pent_walnut", self)
	_solid(Vector3(0.36, 0.6, 0.36), spot + Vector3(0, 0.3, 0))
	_prop.lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.078, 0.015), Vector2(0.03, 0.035), Vector2(0.02, 0.06), Vector2(0.045, 0.13), Vector2(0.03, 0.2), Vector2(0.01, 0.23), Vector2(0.01, 0.33), Vector2(0, 0.33)] as Array[Vector2], spot + Vector3(0, 0.575, 0), "brass", self)
	_glow.albedo_color = Color("#e8d8b8")
	_glow.emission_enabled = true
	_glow.emission = WARM
	_glow.emission_energy_multiplier = 0.0
	_glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shade = _prop.part(Shapes.lathe(PackedVector2Array([Vector2(0.165, 0), Vector2(0.105, 0.19)]), _glow), spot + Vector3(0, 0.84, 0), self)
	_lamp = _prop.lamp(spot + Vector3(0, 0.95, 0), WARM, 0.0, 4.6, self)
	_prop.handle("Switch", Vector3(0.36, 0.5, 0.36), spot + Vector3(0, 0.8, 0), func(_by: Player) -> void:
		_prop.sound("bowling_switch", spot + Vector3.UP * 0.9, -12.0)
		light_lamp(not _lamp_on, 0.12), self)
	# The poem, on a stand by the chair.
	var stand_ := Vector3(1.12, 0.08, 7.55)
	_prop.lathe([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.165, 0.03), Vector2(0.05, 0.06), Vector2(0.026, 0.12), Vector2(0.038, 0.4), Vector2(0.024, 0.7), Vector2(0.05, 0.76), Vector2(0, 0.77)] as Array[Vector2], stand_, "pent_walnut", self)
	_solid(Vector3(0.36, 0.85, 0.36), stand_ + Vector3(0, 0.42, 0))
	var desk := _prop.pivot(stand_ + Vector3(0, 0.8, 0), self)
	desk.rotation = Vector3(deg_to_rad(-24), deg_to_rad(197), 0)
	_prop.rounded(Vector3(0.52, 0.02, 0.38), 0.006, Vector3.ZERO, "pent_walnut", desk)
	_prop.rounded(Vector3(0.52, 0.035, 0.02), 0.005, Vector3(0, 0.02, 0.18), "pent_walnut", desk)
	_prop.rounded(Vector3(0.40, 0.012, 0.275), 0.004, Vector3(0, 0.017, 0.02), "#3a1518 r0.6", desk)
	for x: float in [-1.0, 1.0]:
		var leaf := _prop.part(_pages(), Vector3(0, 0.024, 0.02), desk)
		leaf.rotation.y = 0.0 if x > 0.0 else PI
		leaf.material_override = _paper()
	for i: int in 22:
		for x: float in [-1.0, 1.0]: # Lines of verse.
			_prop.part(Blocks.box_mesh(Vector3(0.085 + 0.03 * sin(i * 2.7 + x), 0.0006, 0.0028), "#4a4038 r1"), Vector3(x * 0.095, 0.0565, -0.085 + i * 0.0096 + (i / 3) * 0.0018), desk)
	_prop.handle("Read", Vector3(0.55, 0.24, 0.42), stand_ + Vector3(0, 0.86, 0), func(by: Player) -> void: FinalePoem.open(by), self)
	_dusk = _prop.lamp(Vector3(0, 1.9, Z - 0.5), Color("#7f9be0"), 0.5, 4.5, self)
	_dusk.light_specular = 0.0
	_around = _prop.lamp(Vector3(0, 1.5, 5.6), Color("#93a3dc"), 0.1, 6.5, self)
	_around.light_specular = 0.0
	_around.omni_attenuation = 0.6
	_around.light_cull_mask = 0xFFFFF & ~(1 << 11)
	_dusk.light_cull_mask = 0xFFFFF & ~(1 << 11)
	_day = _prop.lamp(Vector3(0, 3.6, 5.2), Color("#fff2dc"), 0.0, 9.0, self)


func _paper() -> StandardMaterial3D:
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("#efe6d2")
	paper.roughness = 0.95
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paper


## Half of an open book: the leaves rise from the back and fall away.
func _pages() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 10:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
			var t := (i + corner.x) / 10.0
			tool.add_vertex(Vector3(t * 0.185, 0.008 + 0.024 * sin(minf(t * 4.0, 1.0) * PI / 2.0) * (1.0 - 0.35 * t), (corner.y - 0.5) * 0.25))
	for corner: Vector3 in [Vector3(0.185, 0, -0.125), Vector3(0.185, 0.0236, -0.125), Vector3(0.185, 0.0236, 0.125), Vector3(0.185, 0, -0.125), Vector3(0.185, 0.0236, 0.125), Vector3(0.185, 0, 0.125)] as Array[Vector3]:
		tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


func _solid(size: Vector3, at: Vector3) -> void:
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	solid.shape = shape
	solid.position = at
	_prop.add_child(solid)
	_solids.append(solid)
