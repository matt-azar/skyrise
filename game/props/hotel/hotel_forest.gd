class_name HotelForest
extends HotelOddRoom
## Room 2513: a wood at night. The trees stand at their real distances, far
## outside the building, and elsewhere.gdshaderinc fits them inside the walls.
## Positions are the floor's plan coordinates, since the prop stands at [0, 0].

const PATH: Array[Vector2] = [Vector2(-9.9, 4.0), Vector2(-11.3, 4.15), Vector2(-12.6, 5.0), Vector2(-13.3, 6.5), Vector2(-13.35, 8.1), Vector2(-13.7, 9.5), Vector2(-14.7, 10.6)]
const WATER := 0.05
const EXTENT := 62.0
## Trunks inside the room: x, z, radius.
const NEAR: Array[Vector3] = [
	Vector3(-12.7, 3.0, 0.3), Vector3(-15.0, 2.5, 0.2), Vector3(-18.7, 2.3, 0.26), Vector3(-19.3, 4.7, 0.18), Vector3(-15.6, 5.9, 0.22),
	Vector3(-11.0, 6.9, 0.2), Vector3(-10.8, 11.0, 0.24), Vector3(-18.1, 8.7, 0.32), Vector3(-19.4, 11.3, 0.19), Vector3(-15.1, 14.0, 0.25),
	Vector3(-13.9, 13.9, 0.13), Vector3(-10.75, 13.6, 0.2), Vector3(-17.3, 6.1, 0.13), Vector3(-10.7, 2.2, 0.17),
]
const OWL_TREE := Vector3(-18.1, 0, 8.7)
const FIRE := Vector3(-14.1, 0.03, 12.1)
const BED := Vector3(-16.9, 0.02, 11.3)
const BED_YAW := 1.05
const WINDOW_AT := Vector3(-12.0, 0, 14.6)
const WINDOW_GAP := Vector4(-13.1, -10.9, 0.6, 2.55)
const FIREFLIES := 26
const NOTES: Array[float] = [1.0, 1.125, 1.25, 1.5, 1.667, 2.0]

var fire_lit := false
var branches_open := false
var lamp_on := true
var whistles := 0
var owl_here := false
var still_for := 0.0
var station_playing := 0

var _noise := FastNoiseLite.new()
var _dice := RandomNumberGenerator.new()
var _pictures: Dictionary[String, Texture2D] = {}
var _nights: Dictionary[String, ShaderMaterial] = {}
var _bark: ShaderMaterial
var _needles: ShaderMaterial
var _sky: ShaderMaterial
var _owl: Node3D
var _owl_head: Node3D
var _owl_lids: Array[MeshInstance3D] = []
var _blink := 3.0
var _fire_light: OmniLight3D
var _fire_glow: Node3D
var _fire_handle: Interactable
var _fire_sound: AudioStreamPlayer3D
var _lamp: OmniLight3D
var _shade: ShaderMaterial
var _lamp_handle: Interactable
var _branch_sides: Array[Node3D] = []
var _branch_handle: Interactable
var _gap := 0.0
var _loops: Array[AudioStreamPlayer3D] = []
var _rain: AudioStreamPlayer3D
var _flies: MultiMesh
var _fly_at: Array[Vector3] = []
var _fly_seed: Array[float] = []
var _last_eyes := Vector3.ZERO
var _far_light: MeshInstance3D
var _far_glow: ShaderMaterial
var _far_way := Vector3(-0.8, 0, -0.6)
var _far_wait := 4.0
var _far_power := 1.0
var _meteor := -1.0
var _meteor_wait := 9.0
var _beds: Array[HotelOddLying] = []
var _caps: Array[ShaderMaterial] = []
var _touched: Dictionary[int, bool] = {}
var _splash_wait := 0.0
var _radio_music: AudioStreamPlayer3D
var _radio_static: AudioStreamPlayer3D
var _radio_voice: Voice
var _radio_line := 0
var _radio_wait := 0.0
var _radio_handle: Interactable
var _radio_dial: ShaderMaterial
var _time := 0.0


func _ready() -> void:
	settle_in(AABB(Vector3(-19.8, -0.6, 1.44), Vector3(9.66, 4.16, 13.31)), "ForestFront/Room2513")
	remember()
	_noise.seed = 2513
	_noise.frequency = 0.35
	_dice.seed = 2513
	_bark = _wood_like("odd_bark")
	_bark.set_shader_parameter(&"moss", 0.42)
	_bark.set_shader_parameter(&"tint", Color(0.66, 0.68, 0.66))
	_needles = shade("hotel_forest", {"picture": load("res://art/textures/hotel_odd/bough.png"), "cut": 0.45, "sway": 0.05, "leaf": true, "ground": global_position.y, "tint": Color(0.8, 0.85, 0.8)})
	await _grow_ground()
	await FloorManager.breathe(self)
	await _grow_trees()
	await FloorManager.breathe(self)
	await _grow_small_things()
	await FloorManager.breathe(self)
	_add_sky()
	await FloorManager.breathe(self)
	_add_door_frame()
	_add_stream_sound()
	_add_bed()
	await FloorManager.breathe(self)
	_add_fire()
	await FloorManager.breathe(self)
	_add_tent()
	await FloorManager.breathe(self)
	_add_owl()
	await FloorManager.breathe(self)
	_add_radio()
	await FloorManager.breathe(self)
	_add_mushrooms()
	await FloorManager.breathe(self)
	_add_carving()
	await FloorManager.breathe(self)
	_add_lantern()
	await FloorManager.breathe(self)
	_add_window()
	await FloorManager.breathe(self)
	join(scenery)
	await FloorManager.breathe(self)
	_add_flies()
	await FloorManager.breathe(self)
	var middle := global_position.y
	shade_all(&"east_gap", Vector4(3.525, 4.475, middle - 0.5, middle + 2.1))
	shade_all(&"ground", middle)
	_loops.append(loop("loop_hotel_odd_night", Vector3(-15, 6, 6), -9.0, 30.0))
	_loops[-1].unit_size = 12.0


func capture() -> Variant:
	return {"fire": fire_lit, "branches": branches_open, "lamp": lamp_on, "radio": station_playing, "owl": owl_here, "whistles": whistles}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	fire_lit = saved.get("fire", false)
	branches_open = saved.get("branches", false)
	lamp_on = saved.get("lamp", true)
	owl_here = saved.get("owl", false)
	whistles = saved.get("whistles", 0)
	_owl.visible = owl_here
	_gap = 1.0 if branches_open else 0.0
	_show_fire()
	_show_lamp()
	_show_branches()
	_tune(int(saved.get("radio", 0)))


func _on_wake(now: bool) -> void:
	for sounding: AudioStreamPlayer3D in _loops:
		if now:
			sounding.play()
		else:
			sounding.stop()
	if fire_lit and now:
		_fire_sound.play()
	elif not now:
		_fire_sound.stop()
	_last_eyes = eyes()
	still_for = 0.0


# --- The lie of the land


func stream_z(x: float) -> float:
	return 7.4 + 0.4 * (x + 15.0) + 0.25 * sin(x * 1.3)


func ground_at(x: float, z: float) -> float:
	var out := Vector2(maxf(absf(x + 15.0) - 5.0, 0.0), maxf(absf(z - 8.15) - 6.85, 0.0)).length()
	var bumps := _noise.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5
	var high := 0.03 + 0.09 * bumps
	high += smoothstep(0.0, 14.0, out) * (_noise.get_noise_2d(x * 0.22, z * 0.22) + 0.35) * 2.6 + maxf(out - 14.0, 0.0) * 0.03
	var near := _path_near(x, z)
	high = lerpf(0.02, high, smoothstep(0.35, 1.1, near.x + near.y * 0.5))
	return lerpf(0.012, high, smoothstep(0.38, 1.0 + out * 0.12, absf(z - stream_z(x)) * 0.93))


## How far a point is from the path, and how far along it, from 0 to 1.
func _path_near(x: float, z: float) -> Vector2:
	var at := Vector2(x, z)
	var best := Vector2(INF, 1.0)
	for i: int in PATH.size() - 1:
		var spot := Geometry2D.get_closest_point_to_segment(at, PATH[i], PATH[i + 1])
		var far := spot.distance_to(at)
		if far < best.x:
			best = Vector2(far, (i + spot.distance_to(PATH[i]) / PATH[i].distance_to(PATH[i + 1])) / (PATH.size() - 1))
	return best


func _on_ground(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, ground_at(x, z) + up, z)


func _picture(path: String) -> Texture2D:
	if not _pictures.has(path):
		_pictures[path] = load("res://art/textures/" + path + ".jpg") as Texture2D
	return _pictures[path]


func _wood_like(texture: String) -> ShaderMaterial:
	return shade("hotel_forest", {"picture": _picture(texture + "/color"), "bumps": _picture(texture + "/normal"), "bumpy": true, "sway": 0.12})


## The forest's own version of an ordinary material, so its light suits the night.
## The same one is shared unless `own`, for one that will be changed.
func night(id: String, glow_power := 0.0, own := false) -> ShaderMaterial:
	var key := "%s %s" % [id, glow_power]
	if own or not _nights.has(key):
		var made := _nightly(Blocks.material(id) as BaseMaterial3D, glow_power)
		if own:
			return made
		_nights[key] = made
	return _nights[key]


func _nightly(from: BaseMaterial3D, glow_power := 0.0) -> ShaderMaterial:
	var values := {"tint": from.albedo_color}
	if from.albedo_texture != null:
		values["picture"] = from.albedo_texture
	if from.normal_texture != null:
		values["bumps"] = from.normal_texture
		values["bumpy"] = true
	if from.uv1_triplanar:
		values["around"] = from.uv1_scale.x
	if from.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		values["cut"] = 0.4
	if glow_power > 0.0:
		values["glow"] = from.albedo_color
		values["glow_power"] = glow_power
	return shade("hotel_forest", values)


## Gives the meshes of a downloaded model the forest's light.
func _dress(root: Node, more: Dictionary = {}) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		_free_of_walls(mesh)
		for i: int in mesh.mesh.get_surface_count():
			var from := mesh.mesh.surface_get_material(i) as BaseMaterial3D
			if from == null:
				continue
			var made := _nightly(from)
			for key: String in more:
				made.set_shader_parameter(key, more[key])
			mesh.set_surface_override_material(i, made)


func _grow_ground() -> void:
	var xs := _steps(-20.0, -10.0)
	var zs := _steps(1.3, 15.0)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: float in zs:
		for x: float in xs:
			var near := _path_near(x, z)
			var wet := smoothstep(0.95, 0.4, absf(z - stream_z(x)) * 0.93)
			tool.set_color(Color(clampf(near.x / 2.0, 0, 1), near.y, wet))
			var step := 0.12
			tool.set_normal(Vector3(ground_at(x - step, z) - ground_at(x + step, z), 2.0 * step, ground_at(x, z - step) - ground_at(x, z + step)).normalized())
			tool.add_vertex(_on_ground(x, z))
		await FloorManager.breathe(self)
	for j: int in zs.size() - 1:
		for i: int in xs.size() - 1:
			var a := j * xs.size() + i
			for k: int in [a, a + 1, a + xs.size(), a + 1, a + xs.size() + 1, a + xs.size()]:
				tool.add_index(k)
		await FloorManager.breathe(self)
	stand(tool.commit(), shade("hotel_forest_ground", {"litter": _picture("odd_forest/color"), "litter_bumps": _picture("odd_forest/normal"),
			"moss": _picture("odd_moss/color"), "carpet": _picture("hotel_carpet/color")}))
	# The stream.
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 90
	for i: int in count + 1:
		var x := -15.0 + (float(i) / count - 0.5) * 60.0
		for side: float in [0.0, 1.0]:
			tool.set_uv(Vector2(side, i * 60.0 / count))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(x - (side - 0.5) * 0.4, WATER, stream_z(x) + (side - 0.5) * 1.25))
	for i: int in count:
		for k: int in [0, 2, 1, 1, 2, 3]:
			tool.add_index(i * 2 + k)
	stand(tool.commit(), shade("hotel_forest_water"))


## Grid lines: close together inside the room, further apart outside.
func _steps(low: float, high: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	var step := 6.0
	var at := low - EXTENT
	while at < low - 0.1:
		result.append(at)
		step = clampf((low - at) * 0.16, 0.3, 6.0)
		at += step
	at = low
	while at < high:
		result.append(at)
		at += 0.2
	step = 0.3
	at = high
	while at < high + EXTENT:
		result.append(at)
		at += clampf((at - high) * 0.16, 0.3, 6.0)
	return result


# --- Growing things


func _grow_trees() -> void:
	var trunks: Array[Mesh] = [_trunk(10, 11, 17.0, 5), _trunk(9, 10, 19.0, 7)]
	await FloorManager.breathe(self)
	var crowns: Array[Mesh] = [_crown(3.3, 17.0, 40, 2.5), _crown(3.9, 19.0, 44, 2.8)]
	await FloorManager.breathe(self)
	var by_kind: Array[Array] = [[] as Array[Transform3D], [] as Array[Transform3D]]
	var shadow := StandardMaterial3D.new()
	for i: int in NEAR.size():
		var tree := NEAR[i]
		var at := _on_ground(tree.x, tree.y, -0.05)
		by_kind[i % 2].append(Transform3D(Basis(Vector3.UP, i * 2.4).scaled(Vector3(tree.z / 0.25, 1, tree.z / 0.25)), at))
		block(Vector3(tree.z * 1.7, 3.5, tree.z * 1.7), Vector3(tree.x, 1.75, tree.y), i * 0.7)
		# Only the fire casts shadows, and only these stand in its way.
		var caster := CylinderMesh.new()
		caster.top_radius = tree.z * 0.9
		caster.bottom_radius = tree.z * 1.05
		caster.height = 3.6
		caster.radial_segments = 8
		caster.material = shadow
		var node := part(caster, Vector3(tree.x, 1.8, tree.y), scenery)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		await FloorManager.breathe(self)
	for kind: int in 2:
		crowd(trunks[kind], _bark, by_kind[kind])
		crowd(crowns[kind], _needles, by_kind[kind])
		await FloorManager.breathe(self)
	var far_trunks: Array[Transform3D] = []
	var saplings: Array[Transform3D] = []
	var spots: Array[Vector2] = []
	var tries := 0
	while spots.size() < 330 and tries < 9000:
		tries += 1
		if tries % 50 == 0:
			await FloorManager.breathe(self)
		var way := _dice.randf() * TAU
		var far := sqrt(_dice.randf()) * 44.0
		var at := Vector2(-15.0, 8.15) + Vector2.from_angle(way) * far
		var out := Vector2(maxf(absf(at.x + 15.0) - 5.0, 0.0), maxf(absf(at.y - 8.15) - 6.85, 0.0)).length()
		if out < 0.7 or absf(at.y - stream_z(at.x)) < 1.1:
			continue
		var apart := 1.15 + out * 0.035
		if spots.any(func(other: Vector2) -> bool: return other.distance_squared_to(at) < apart * apart):
			continue
		spots.append(at)
		var small := _dice.randf() < 0.26
		var wide := _dice.randf_range(0.7, 1.35)
		var basis := Basis(Vector3.UP, _dice.randf() * TAU)
		if small:
			saplings.append(Transform3D(basis.scaled(Vector3.ONE * _dice.randf_range(0.6, 1.7)), _on_ground(at.x, at.y)))
		else:
			basis = Basis(Vector3(_dice.randf_range(-1, 1), 0, _dice.randf_range(-1, 1)).normalized(), _dice.randf() * 0.035) * basis
			far_trunks.append(Transform3D(basis.scaled(Vector3(wide, _dice.randf_range(0.75, 1.15), wide)), _on_ground(at.x, at.y, -0.05)))
	await FloorManager.breathe(self)
	crowd(_trunk(7, 6, 18.0, 3), _bark, far_trunks)
	crowd(_crown(4.2, 18.0, 30, 2.7), _needles, far_trunks)
	await FloorManager.breathe(self)
	for at: Vector3 in [Vector3(-19.4, 0.8, 3.4), Vector3(-19.3, 1.1, 8.0), Vector3(-10.7, 0.7, 5.6), Vector3(-10.6, 1.0, 8.6), Vector3(-10.6, 0.8, 12.4),
			Vector3(-16.7, 0.9, 2.0), Vector3(-13.9, 0.6, 1.95), Vector3(-19.3, 0.9, 14.1), Vector3(-17.2, 0.8, 14.4), Vector3(-13.6, 1.1, 14.5), Vector3(-10.7, 1.15, 14.5)]:
		saplings.append(Transform3D(Basis(Vector3.UP, at.x * 3.0).scaled(Vector3.ONE * at.y), _on_ground(at.x, at.z)))
	crowd(_crown(0.12, 2.1, 30, 0.75), _needles, saplings)


## A trunk with spreading roots and a few dead branches, 0.25 m thick at the foot.
func _trunk(sides: int, rings: int, tall: float, stubs: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lean := Vector2(_dice.randf_range(-0.3, 0.3), _dice.randf_range(-0.3, 0.3))
	var lobes := _dice.randf() * TAU
	for ring: int in rings + 1:
		var share := float(ring) / rings
		var high := tall * pow(share, 2.2)
		var middle := Vector3(sin(high * 0.3) * lean.x, high, sin(high * 0.23) * lean.y)
		for side: int in sides + 1:
			var angle := TAU * side / sides
			var wide := 0.25 * (1.0 - 0.8 * high / tall) + 0.2 * exp(-high * 3.2) * (1.0 + 0.8 * sin(angle * 4.0 + lobes))
			tool.set_uv(Vector2(2.0 * side / sides, high * 0.7))
			tool.set_smooth_group(0)
			tool.add_vertex(middle + Vector3(cos(angle) * wide, 0, sin(angle) * wide))
	for ring: int in rings:
		for side: int in sides:
			var a := ring * (sides + 1) + side
			for k: int in [a, a + 1, a + sides + 1, a + 1, a + sides + 2, a + sides + 1]:
				tool.add_index(k)
	var first := (rings + 1) * (sides + 1)
	for i: int in stubs:
		var angle := _dice.randf() * TAU
		var way := Vector3(cos(angle), 0.15, sin(angle)).normalized()
		var from := Vector3(0, _dice.randf_range(1.9, 4.5), 0)
		var tip := from + way * _dice.randf_range(0.7, 1.5) - Vector3.UP * 0.12
		for end: int in 2:
			for side: int in 4:
				var off := (Vector3.UP * cos(TAU * side / 4.0) + way.cross(Vector3.UP).normalized() * sin(TAU * side / 4.0)) * (0.03 if end == 0 else 0.004)
				tool.set_uv(Vector2(side * 0.1, end))
				tool.add_vertex((from if end == 0 else tip) + off)
		for side: int in 4:
			var next := (side + 1) % 4
			for k: int in [side, 4 + side, next, next, 4 + side, 4 + next]:
				tool.add_index(first + k)
		first += 8
	tool.generate_normals()
	tool.generate_tangents()
	return tool.commit()


## Drooping sprays of fir around a trunk, each a card bent once.
func _crown(from: float, tall: float, count: int, reach: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in count:
		var share := float(i) / count
		var high := lerpf(from, tall, pow(share, 0.85))
		var angle := i * 2.4 + _dice.randf() * 0.7
		var long := reach * lerpf(1.0, 0.16, share) * _dice.randf_range(0.8, 1.2)
		var way := Vector3(cos(angle), 0, sin(angle))
		var across := Vector3(-way.z, 0, way.x) * long * 0.46
		var bright := _dice.randf_range(0.65, 1.15)
		for step: int in 3:
			var t := step / 2.0
			var middle := Vector3(0, high, 0) + way * long * t + Vector3.UP * long * (0.1 * t - 0.42 * t * t)
			for side: float in [-1.0, 1.0]:
				tool.set_uv(Vector2(side * 0.5 + 0.5, 1.0 - t))
				tool.set_color(Color(bright, bright, bright))
				tool.set_normal((Vector3.UP + way * 0.5 + across.normalized() * side * 0.3).normalized())
				tool.add_vertex(middle + across * side - Vector3.UP * long * 0.06)
		var a := i * 6
		for k: int in [0, 1, 2, 1, 3, 2, 2, 3, 4, 3, 5, 4]:
			tool.add_index(a + k)
	return tool.commit()


func _model_mesh(path: String, id: String) -> MeshInstance3D:
	var root := (load("res://art/models/%s/%s.gltf" % [path, path]) as PackedScene).instantiate()
	var found := root.find_child(id, true, false) as MeshInstance3D
	found.owner = null
	found.get_parent().remove_child(found)
	root.free()
	return found


func _grow_small_things() -> void:
	# Ferns and seedlings, thicker toward the walls and beyond them.
	var ferns: Array[Array] = [["fern_02", "fern_02_a", 40, 1.1], ["fern_02", "fern_02_b", 11, 1.05], ["fern_02", "fern_02_d", 26, 1.2], ["shrub_03", "shrub_03_d", 12, 1.3]]
	for kind: Array in ferns:
		var model := _model_mesh(kind[0], kind[1])
		var places: Array[Transform3D] = []
		var tries := 0
		while places.size() < int(kind[2]) and tries < 2000:
			tries += 1
			var at := Vector2(_dice.randf_range(-24, -7), _dice.randf_range(-2, 19))
			var out := Vector2(maxf(absf(at.x + 15.0) - 5.0, 0.0), maxf(absf(at.y - 8.15) - 6.85, 0.0)).length()
			var edge := minf(5.0 - absf(at.x + 15.0), 6.85 - absf(at.y - 8.15))
			if out == 0.0 and (_dice.randf() < edge * 0.45 or _path_near(at.x, at.y).x < 0.9 or _is_kept_clear(at)) or absf(at.y - stream_z(at.x)) < 0.6:
				continue
			places.append(Transform3D(Basis(Vector3.UP, _dice.randf() * TAU).scaled(Vector3.ONE * float(kind[3]) * _dice.randf_range(0.75, 1.35)), _on_ground(at.x, at.y)))
		var from := model.mesh.surface_get_material(0) as BaseMaterial3D
		crowd(model.mesh, shade("hotel_forest", {"picture": from.albedo_texture, "cut": 0.4, "leaf": true, "tint": Color(0.75, 0.85, 0.65)}), places)
		model.free()
		await FloorManager.breathe(self)
	for rock: Array in [["03", Vector3(-14.4, 0, 7.35), 0.34, 1.0], ["03", Vector3(-12.2, 0, 9.25), 0.42, 2.2], ["06", Vector3(-19.1, 0, 6.5), 0.55, 0.6], ["03", Vector3(-16.7, 0, 6.6), 0.5, 4.0],
			["06", Vector3(-10.9, 0, 9.7), 0.5, 2.0], ["03", Vector3(-19.2, 0, 13.0), 0.6, 3.0]]:
		var model := _model_mesh("rock_moss_set_01", "rock_moss_set_01_rock" + rock[0])
		scenery.add_child(model)
		var at: Vector3 = rock[1]
		model.transform = Transform3D(Basis(Vector3.UP, rock[3]).scaled(Vector3.ONE * float(rock[2])), _on_ground(at.x, at.z))
		model.lod_bias = 0.6
		_dress_one(model, {"moss": 0.25})
		if float(rock[2]) > 0.45:
			block(Vector3(1.3, 1.0, 1.3) * float(rock[2]), Vector3(at.x, 0.2, at.z), rock[3])
		await FloorManager.breathe(self)


func _dress_one(model: MeshInstance3D, more: Dictionary) -> void:
	var holder := Node3D.new()
	var home := model.get_parent()
	home.remove_child(model)
	holder.add_child(model)
	home.add_child(holder)
	_dress(holder, more)


## Places where nothing may grow: where people stand, sit and look.
func _is_kept_clear(at: Vector2) -> bool:
	for spot: Vector3 in [Vector3(-14.1, 12.1, 1.7), Vector3(-16.7, 11.5, 1.9), Vector3(-18.6, 13.5, 1.2), Vector3(-17.4, 3.4, 0.9), Vector3(-15.3, 4.2, 0.9),
			Vector3(-12.2, 14.1, 1.2), Vector3(-11.75, 6.1, 0.7), Vector3(-17.2, 9.2, 0.8), Vector3(-12.6, 3.8, 0.6)]:
		if at.distance_to(Vector2(spot.x, spot.y)) < spot.z:
			return true
	return false


func _add_sky() -> void:
	_sky = shade("hotel_forest_sky")
	var dome := SphereMesh.new()
	dome.radius = 240.0
	dome.height = 480.0
	dome.radial_segments = 24
	dome.rings = 12
	stand(dome, _sky, Vector3(-15, 0, 8))
	_far_glow = shade("hotel_forest_glow", {"color": Color(1.0, 0.72, 0.36), "power": 1.6, "core": 60.0})
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_far_light = stand(quad, _far_glow)
	_far_light.scale = Vector3.ONE * 3.2
	_far_light.extra_cull_margin = 4.0


## A door that stands in a wood still needs something to hang from.
func _add_door_frame() -> void:
	var wood := night("hotel_walnut")
	for side: float in [-1.0, 1.0]:
		stand(Blocks.rounded_mesh(Vector3(0.09, 2.2, 0.11), 0.01, "hotel_walnut"), wood, Vector3(-10.19, 1.1, 4.0 + side * 0.535))
	stand(Blocks.rounded_mesh(Vector3(0.1, 0.13, 1.26), 0.01, "hotel_walnut"), wood, Vector3(-10.19, 2.17, 4.0))
	stand(Blocks.box_mesh(Vector3(0.11, 0.015, 1.3), "hotel_gold"), night("hotel_gold", 0.1), Vector3(-10.19, 2.25, 4.0))


func _add_stream_sound() -> void:
	_loops.append(loop("loop_hotel_odd_stream", Vector3(-13.4, 0.2, 8.1), -10.0, 14.0))
	_loops.append(loop("loop_hotel_odd_stream", Vector3(-18.5, 0.2, 6.1), -14.0, 10.0))
	var stone := night("#6c706a r0.9", 0.0, true)
	stone.set_shader_parameter(&"moss", 0.2)
	for at: Vector3 in [Vector3(-13.5, 0.03, 7.75), Vector3(-13.2, 0.035, 8.12), Vector3(-13.55, 0.03, 8.5)]:
		var node := stand(Shapes.sphere(Vector3(0.44, 0.1, 0.38), null, 14), stone, at + Vector3.UP * 0.02)
		node.rotation.y = at.x * 5.0


# --- The bed, its lamp and what is above it


func _add_bed() -> void:
	var bed := pivot(BED, scenery)
	bed.rotation.y = BED_YAW # Its head is at -Z, its foot toward the fire.
	var brass := night("hotel_brass", 0.04)
	var linen := night("hotel_linen")
	var velvet := night("hotel_velvet_green")
	var walnut := night("hotel_walnut")
	for end: Array in [[-1.03, 1.2], [1.03, 0.78]]:
		var z: float = end[0]
		var top: float = end[1]
		stand(Shapes.tube(PackedVector3Array([Vector3(-0.72, 0, z), Vector3(-0.72, top - 0.12, z), Vector3(-0.66, top - 0.03, z), Vector3(-0.55, top, z), Vector3(0.55, top, z), Vector3(0.66, top - 0.03, z), Vector3(0.72, top - 0.12, z), Vector3(0.72, 0, z)]), 0.022, null), brass, Vector3.ZERO, bed)
		for i: int in 7:
			var x := (i - 3) * 0.17
			stand(Shapes.tube(PackedVector3Array([Vector3(x, 0.32, z), Vector3(x, top, z)]), 0.009, null, 6), brass, Vector3.ZERO, bed)
		stand(Shapes.tube(PackedVector3Array([Vector3(-0.72, 0.34, z), Vector3(0.72, 0.34, z)]), 0.012, null, 6), brass, Vector3.ZERO, bed)
	stand(Blocks.rounded_mesh(Vector3(1.4, 0.16, 2.0), 0.03, "hotel_linen"), walnut, Vector3(0, 0.32, 0), bed)
	stand(Blocks.rounded_mesh(Vector3(1.38, 0.2, 1.98), 0.07, "hotel_linen"), linen, Vector3(0, 0.49, 0), bed)
	stand(Blocks.rounded_mesh(Vector3(1.48, 0.3, 1.32), 0.05, "hotel_linen"), velvet, Vector3(0, 0.47, 0.35), bed)
	stand(Blocks.rounded_mesh(Vector3(1.47, 0.05, 0.3), 0.024, "hotel_linen"), linen, Vector3(0, 0.61, -0.36), bed)
	for side: float in [-1.0, 1.0]:
		var pillow := stand(Shapes.sphere(Vector3(0.62, 0.17, 0.42), null, 18), linen, Vector3(side * 0.34, 0.66, -0.74), bed)
		pillow.rotation.x = -0.16
	block(Vector3(1.45, 0.6, 2.05), BED + Vector3.UP * 0.3, BED_YAW)
	# Bedside table and lamp, a carpet by the bed, slippers.
	var side_table := Vector3(-1.08, 0, -0.72)
	stand(Blocks.rounded_mesh(Vector3(0.48, 0.04, 0.4), 0.015, "hotel_walnut"), walnut, side_table + Vector3.UP * 0.58, bed)
	stand(Blocks.rounded_mesh(Vector3(0.42, 0.16, 0.34), 0.01, "hotel_walnut"), walnut, side_table + Vector3.UP * 0.48, bed)
	for leg: Vector2 in [Vector2(-0.18, -0.14), Vector2(0.18, -0.14), Vector2(-0.18, 0.14), Vector2(0.18, 0.14)]:
		stand(Blocks.box_mesh(Vector3(0.035, 0.42, 0.035), "hotel_walnut"), walnut, side_table + Vector3(leg.x, 0.21, leg.y), bed)
	stand(Shapes.sphere(Vector3.ONE * 0.025, null, 8), brass, side_table + Vector3(0, 0.48, 0.18), bed)
	var spot := bed.transform * side_table
	block(Vector3(0.46, 0.6, 0.38), spot + Vector3.UP * 0.3, BED_YAW)
	var lamp_at := side_table + Vector3(-0.1, 0.6, -0.05)
	stand(Shapes.lathe(PackedVector2Array([Vector2(0, 0.02), Vector2(0.075, 0.018), Vector2(0.08, 0), Vector2(0.07, 0.022), Vector2(0.02, 0.05), Vector2(0.035, 0.12), Vector2(0.012, 0.2), Vector2(0.01, 0.3)]), null, 16), brass, lamp_at, bed)
	_shade = night("hotel_shade", 1.5, true)
	_shade.set_shader_parameter(&"glow", Color(1.0, 0.62, 0.3))
	stand(Shapes.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.14, 0.05), Vector2(0.09, 0.17), Vector2(0.085, 0.17)]), null, 20), _shade, lamp_at + Vector3.UP * 0.24, bed)
	_lamp = lamp(lamp_at + Vector3(0, 0.42, 0.02), Color(1.0, 0.68, 0.36), 1.5, 5.0, bed)
	_lamp_handle = handle("Turn off the lamp", Vector3(0.32, 0.45, 0.32), lamp_at + Vector3.UP * 0.22, func(_by: Player) -> void:
		lamp_on = not lamp_on
		Sounds.play(self, "switch", bed.transform * lamp_at, -10.0)
		_show_lamp(), bed)
	stand(Blocks.rounded_mesh(Vector3(0.8, 0.02, 1.2), 0.008, "hotel_velvet_red"), night("hotel_velvet_red"), Vector3(1.2, 0.09, 0.1), bed)
	for side: float in [0.0, 0.13]:
		var slipper := stand(Shapes.sphere(Vector3(0.1, 0.07, 0.26), null, 12), linen, Vector3(1.1 + side, 0.12, -0.1), bed)
		slipper.rotation.y = 0.2 * (side - 0.06) * 10.0
	join(bed)
	_add_chocolate(bed)
	var lying := lie_down("Lie down", Vector3(1.4, 0.3, 1.5), Vector3(0, 0.66, 0.25), Vector3(0.32, 0.98, -0.72), Vector3(0.1, 3.2, 1.1), bed)
	lying.field_of_view = 85.0
	_beds.append(lying)
	var seat := Seat.new()
	seat.position = Vector3(0.62, 0.62, 0.3)
	seat.rotation.y = PI / 2.0
	seat.size = Vector3(0.9, 0.9, 0.35)
	bed.add_child(seat)


func _add_chocolate(bed: Node3D) -> void:
	var sweet := Node3D.new()
	sweet.position = Vector3(-0.34, 0.755, -0.7)
	bed.add_child(sweet)
	stand(Blocks.rounded_mesh(Vector3(0.05, 0.012, 0.035), 0.004, "hotel_gold"), night("hotel_gold", 0.15), Vector3.ZERO, sweet)
	handle("Eat the chocolate", Vector3(0.12, 0.08, 0.1), Vector3.ZERO, func(_by: Player) -> void:
		Sounds.play(self, "bite", bed.transform * sweet.position, -14.0)
		Captions.say(self, "Dark chocolate. It tastes a little of smoke.")
		sweet.hide()
		(sweet.get_child(1) as Interactable).enabled = false, sweet)


func _show_lamp() -> void:
	_lamp.visible = lamp_on
	_shade.set_shader_parameter(&"glow_power", 1.5 if lamp_on else 0.0)
	_lamp_handle.prompt = "Turn off the lamp" if lamp_on else "Turn on the lamp"


# --- The fire


func _add_fire() -> void:
	var camp := pivot(FIRE, scenery)
	var stone := night("#77756e r0.9")
	for i: int in 9:
		var angle := TAU * i / 9.0
		var node := stand(Shapes.sphere(Vector3(0.2, 0.15, 0.16) * _dice.randf_range(0.85, 1.25), null, 9), stone, Vector3(cos(angle), 0.1, sin(angle)) * Vector3(0.42, 0.5, 0.42), camp)
		node.rotation = Vector3(0.2, angle, 0.1)
	stand(Shapes.sphere(Vector3(0.66, 0.05, 0.66), null, 14), night("#141210"), Vector3(0, 0.03, 0), camp)
	for i: int in 5:
		var angle := TAU * i / 5.0 + 0.3
		var log := stand(Blocks.cylinder_mesh(Vector3(0.075, 0.5, 0.075), "wood"), _bark, Vector3(cos(angle) * 0.13, 0.2, sin(angle) * 0.13), camp)
		log.basis = Basis(Vector3(sin(angle), 0, -cos(angle)), -0.62) * Basis(Vector3.UP, angle)
	join(camp)
	_fire_glow = pivot(Vector3(0, 0.08, 0), camp)
	for i: int in 3:
		var card := QuadMesh.new()
		card.size = Vector2(0.62, 0.85)
		var flame := ShaderMaterial.new()
		flame.shader = load(HOME + "hotel_flame.gdshader") as Shader
		flame.set_shader_parameter(&"seed", i * 3.7)
		var node := stand(card, flame, Vector3(0, 0.4, 0), _fire_glow)
		node.rotation.y = PI * i / 3.0
	var ember := stand(Shapes.sphere(Vector3(0.42, 0.06, 0.42), null, 10), night("#ff5a18", 1.8), Vector3(0, 0.0, 0), _fire_glow)
	ember.name = "Embers"
	var sparks := CPUParticles3D.new()
	var spark := QuadMesh.new()
	spark.size = Vector2.ONE
	sparks.mesh = spark
	sparks.material_override = shade("hotel_forest_glow", {"color": Color(1, 0.45, 0.12), "power": 2.0, "core": 20.0})
	sparks.amount = 14
	sparks.lifetime = 2.4
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.12
	sparks.direction = Vector3.UP
	sparks.spread = 22.0
	sparks.gravity = Vector3(0.1, 0.25, 0.05)
	sparks.initial_velocity_min = 0.5
	sparks.initial_velocity_max = 1.1
	sparks.scale_amount_min = 0.02
	sparks.scale_amount_max = 0.045
	_free_of_walls(sparks)
	_fire_glow.add_child(sparks)
	_fire_light = lamp(Vector3(0, 0.6, 0), Color(1.0, 0.5, 0.2), 2.6, 7.5, camp)
	_fire_light.shadow_enabled = true
	_fire_light.shadow_blur = 1.5
	_fire_sound = loop("loop_hotel_odd_fire", FIRE + Vector3.UP * 0.3, -6.0, 12.0)
	_fire_handle = handle("", Vector3(0.8, 0.6, 0.8), Vector3(0, 0.3, 0), _use_fire, camp)
	block(Vector3(0.75, 0.3, 0.75), FIRE + Vector3.UP * 0.15)
	# A log to sit on, and marshmallows in their paper.
	var log_at := Vector3(-12.95, 0.2, 12.5)
	var seat_log := stand(Blocks.cylinder_mesh(Vector3(0.4, 1.5, 0.4), "wood"), _bark, log_at)
	seat_log.basis = Basis(Vector3.UP, 1.15) * Basis(Vector3.BACK, PI / 2.0)
	block(Vector3(1.5, 0.4, 0.4), log_at, 1.15)
	var seat := Seat.new()
	seat.position = log_at + Vector3.UP * 0.2
	seat.rotation.y = 1.15 + PI
	seat.size = Vector3(1.4, 0.75, 0.5)
	scenery.add_child(seat)
	var bag := pivot(_on_ground(-13.35, 11.3, 0.06), scenery)
	stand(Blocks.rounded_mesh(Vector3(0.2, 0.09, 0.14), 0.03, "#e8e2d4 r0.8"), night("#e8e2d4 r0.8"), Vector3.ZERO, bag)
	var label := words("HOTEL MARSHMALLOWS", 0.014, Vector3(0, 0.047, 0.01), Color(0.35, 0.12, 0.14), "deco", bag)
	label.rotation.x = -PI / 2.0
	handle("Take a marshmallow on a stick", Vector3(0.34, 0.25, 0.3), Vector3(0, 0.08, 0), func(by: Player) -> void:
		Sounds.play(self, "hotel_odd_paper", bag.position, -14.0)
		Hands.of(by).take(_marshmallow()), bag)
	_show_fire()


func _use_fire(by: Player) -> void:
	var held := Hands.of(by).item
	if held != null and held.id == &"marshmallow" and fire_lit:
		_toast(held)
		return
	fire_lit = not fire_lit
	if fire_lit:
		Sounds.play(self, "hotel_odd_match", FIRE + Vector3.UP * 0.3, -8.0)
		_fire_sound.play()
	else:
		Sounds.play(self, "hotel_odd_splash", FIRE, -14.0, 0.6)
		_fire_sound.stop()
	_show_fire()


func _show_fire() -> void:
	_fire_glow.visible = fire_lit
	_fire_light.visible = fire_lit
	_fire_handle.prompt = "Put out the fire" if fire_lit else "Light the fire"


func _marshmallow() -> Held:
	var made := Held.new(&"marshmallow", "Marshmallow", Vector3(0.05, 0.05, 0.6))
	Blocks.add_mesh(made, "Stick", Blocks.cylinder_mesh(Vector3(0.009, 0.6, 0.009), "#6b4a2c r0.9"), Vector3(0, 0.01, -0.1)).rotation.x = PI / 2.0
	Blocks.add_mesh(made, "Sweet", Blocks.rounded_mesh(Vector3(0.036, 0.036, 0.045), 0.014, "#f4efe6 r0.9"), Vector3(0, 0.01, -0.4))
	made.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.25, 0)), Vector3(0.18, -0.2, -0.35))
	made.verb = "Eat"
	made.on_use = func(by: Player) -> void:
		Sounds.play(by, "bite", Vector3.UP, -14.0)
		Captions.say(by, ["Soft and plain.", "Crisp, then soft. Perfect.", "Mostly charcoal."][int(made.data.get("toasted", 0))])
		Hands.of(by).discard()
	return made


func _toast(held: Held) -> void:
	var done := mini(int(held.data.get("toasted", 0)) + 1, 2)
	held.data["toasted"] = done
	(held.get_node(^"Sweet") as MeshInstance3D).mesh = Blocks.rounded_mesh(Vector3(0.036, 0.036, 0.045), 0.014, ["", "#c98a44 r0.8", "#1c130e r0.9"][done])
	held.title = ["", "Toasted marshmallow", "Burnt marshmallow"][done]
	Hands.of(player()).describe()
	Sounds.play(self, "hotel_odd_match", FIRE, -20.0, 1.3)


# --- The tent


func _add_tent() -> void:
	var tent := pivot(Vector3(-18.3, 0.03, 13.75), scenery)
	tent.rotation.y = 1.95 # Its open end looks at the fire.
	var canvas := night("#8a7f5e r0.95")
	var tall := 1.35
	for side: float in [-1.0, 1.0]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var steps := 6
		for i: int in steps + 1:
			var t := float(i) / steps
			for z: float in [-1.0, 1.0]:
				# The cloth sags a little between the ridge and the pegs.
				tool.add_vertex(Vector3(side * t * 0.85, tall * (1.0 - t) - 0.09 * sin(t * PI), z * 1.05))
		for i: int in steps:
			for k: int in [0, 1, 2, 1, 3, 2]:
				tool.add_index(i * 2 + k)
		tool.generate_normals()
		stand(tool.commit(), canvas, Vector3.ZERO, tent)
		stand(Shapes.prism(PackedVector2Array([Vector2(side * 0.85, 0), Vector2(side * 0.46, 0), Vector2(side * 0.12, tall * 0.62), Vector2(0, tall)]), 0.012, null), canvas, Vector3(0, 0, 1.05), tent)
	stand(Shapes.prism(PackedVector2Array([Vector2(-0.84, 0), Vector2(0.84, 0), Vector2(0, tall)]), 0.01, null), canvas, Vector3(0, 0, -1.04), tent)
	var wood := night("#6b4a2c r0.8")
	stand(Shapes.tube(PackedVector3Array([Vector3(0, 0, 1.06), Vector3(0, tall + 0.1, 1.06)]), 0.014, null, 6), wood, Vector3.ZERO, tent)
	stand(Shapes.tube(PackedVector3Array([Vector3(0, tall, 1.06), Vector3(0, 0.02, 1.9)]), 0.004, null, 4), wood, Vector3.ZERO, tent)
	stand(Blocks.box_mesh(Vector3(1.6, 0.03, 2.05), "#4a4632"), night("#4a4632"), Vector3(0, 0.08, 0), tent)
	stand(Blocks.rounded_mesh(Vector3(0.72, 0.1, 1.75), 0.045, "hotel_velvet_red"), night("hotel_velvet_red"), Vector3(-0.2, 0.15, -0.08), tent)
	stand(Shapes.sphere(Vector3(0.5, 0.14, 0.32), null, 14), night("hotel_linen"), Vector3(-0.2, 0.24, -0.74), tent)
	join(tent)
	for side: float in [-1.0, 1.0]:
		var wall := tent.transform * Vector3(side * 0.62, 0.4, 0)
		block(Vector3(0.3, 0.8, 2.1), wall, tent.rotation.y)
	block(Vector3(1.0, 1.2, 0.1), tent.transform * Vector3(0, 0.6, -1.0), tent.rotation.y)
	var lying := lie_down("Lie down in the tent", Vector3(1.1, 0.9, 1.7), Vector3(0, 0.5, 0.2), Vector3(-0.18, 0.46, -0.55), Vector3(0.1, 0.62, 2.0), tent)
	_beds.append(lying)
	_rain = loop("loop_hotel_odd_rain", tent.position + Vector3.UP, -4.0, 6.0)
	lying.began.connect(func() -> void: _rain.play())
	lying.finished.connect(func() -> void: _rain.stop())


# --- The owl


func _add_owl() -> void:
	var branch := stand(Shapes.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.5, 0.1, 0.32), Vector3(1.05, 0.08, 0.72)]), 0.045, null, 7), night("#4a3a2c r0.95"), OWL_TREE + Vector3.UP * 2.62)
	branch.name = "Branch"
	_owl = pivot(OWL_TREE + Vector3(0.72, 2.74, 0.48), scenery)
	_owl.rotation.y = 0.9
	var feather := night("#7a6a54 r0.95")
	var pale := night("#b9ab90 r0.95")
	stand(Shapes.sphere(Vector3(0.24, 0.38, 0.22), null, 16), feather, Vector3(0, 0.18, 0), _owl)
	stand(Shapes.sphere(Vector3(0.17, 0.28, 0.1), null, 14), pale, Vector3(0, 0.17, 0.075), _owl)
	for side: float in [-1.0, 1.0]:
		var wing := stand(Shapes.sphere(Vector3(0.07, 0.32, 0.19), null, 12), night("#5c4e3e r0.95"), Vector3(side * 0.11, 0.17, -0.02), _owl)
		wing.rotation.x = 0.15
	_owl_head = pivot(Vector3(0, 0.38, 0.01), _owl)
	stand(Shapes.sphere(Vector3(0.23, 0.19, 0.2), null, 16), feather, Vector3.ZERO, _owl_head)
	for side: float in [-1.0, 1.0]:
		stand(Shapes.sphere(Vector3(0.105, 0.115, 0.04), null, 14), pale, Vector3(side * 0.05, 0.0, 0.082), _owl_head)
		stand(Shapes.sphere(Vector3(0.05, 0.05, 0.02), null, 12), night("#ffa21c", 0.9), Vector3(side * 0.05, 0.008, 0.1), _owl_head)
		stand(Shapes.sphere(Vector3(0.026, 0.026, 0.012), null, 10), night("#050505"), Vector3(side * 0.05, 0.008, 0.108), _owl_head)
		_owl_lids.append(stand(Shapes.sphere(Vector3(0.058, 0.058, 0.03), null, 12), feather, Vector3(side * 0.05, 0.008, 0.102), _owl_head))
		_owl_lids[-1].hide()
		_owl_lids[-1].set_meta(&"apart", true)
		var tuft := stand(Shapes.lathe(PackedVector2Array([Vector2(0.025, 0), Vector2(0, 0.075)]), null, 6), feather, Vector3(side * 0.075, 0.07, 0.02), _owl_head)
		tuft.rotation.z = -side * 0.4
	stand(Shapes.sphere(Vector3(0.022, 0.04, 0.03), null, 8), night("#2c2620"), Vector3(0, -0.02, 0.11), _owl_head)
	join(_owl)
	join(_owl_head)
	_owl.visible = owl_here
	handle("Whistle", Vector3(1.5, 1.6, 1.3), OWL_TREE + Vector3(0.45, 2.55, 0.35), func(_by: Player) -> void: whistle(), scenery)


## Each answer comes from nearer. After the third, the branch is no longer empty.
func whistle() -> void:
	Sounds.play(self, "hotel_odd_whistle", eyes(), -8.0)
	whistles += 1
	var asked := whistles
	await get_tree().create_timer(_dice.randf_range(1.8, 2.8), false).timeout
	if not is_inside_tree() or asked != whistles:
		return
	if owl_here:
		Sounds.play(self, "hotel_odd_owl", _owl.position, -4.0, 1.04)
		return
	var way: Vector3 = [Vector3(-34, 9, -22), Vector3(-26, 7, -4), Vector3(-19.5, 5, 6)][mini(whistles, 3) - 1]
	Sounds.play(self, "hotel_odd_owl", way, [-2.0, -2.0, -3.0][mini(whistles, 3) - 1])


func _move_owl(delta: float) -> void:
	if not owl_here:
		if whistles >= 3 and not _is_watched(_owl.position, 0.9):
			owl_here = true
			_owl.show()
		return
	var toward := _owl.to_local(to_global(eyes()))
	var turn := clampf(atan2(toward.x, toward.z), -2.6, 2.6)
	_owl_head.rotation.y = lerp_angle(_owl_head.rotation.y, turn, 1.0 - exp(-2.2 * delta))
	_blink -= delta
	var shut := _blink < 0.0
	for lid: MeshInstance3D in _owl_lids:
		lid.visible = shut
	if _blink < -0.16:
		_blink = _dice.randf_range(2.0, 6.5)


# --- Other things to find


func _add_radio() -> void:
	var spot := _on_ground(-17.5, 3.3)
	var stump := pivot(spot, scenery)
	stand(Shapes.lathe(PackedVector2Array([Vector2(0.52, -0.1), Vector2(0.45, 0.1), Vector2(0.41, 0.42), Vector2(0.42, 0.62), Vector2(0.38, 0.66), Vector2(0.31, 0.63), Vector2(0.29, 0.3), Vector2(0.0, 0.28)]), null, 13), _hollow(), Vector3.ZERO, stump)
	block(Vector3(0.75, 0.6, 0.75), spot + Vector3.UP * 0.3)
	var radio := pivot(Vector3(0, 0.36, 0), stump)
	radio.rotation = Vector3(-0.55, 0.75, 0)
	stand(Blocks.rounded_mesh(Vector3(0.34, 0.22, 0.1), 0.03, "#7a2a20 r0.4"), night("#8c2f22 r0.4"), Vector3(0, 0.12, 0), radio)
	stand(Blocks.rounded_mesh(Vector3(0.17, 0.16, 0.01), 0.004, "#c8b684"), night("#c8b684"), Vector3(-0.065, 0.12, 0.05), radio)
	for i: int in 7:
		stand(Blocks.box_mesh(Vector3(0.15, 0.007, 0.006), "#2a2018"), night("#2a2018"), Vector3(-0.065, 0.06 + i * 0.02, 0.055), radio)
	_radio_dial = night("#ffc56a", 0.0, true)
	stand(Blocks.cylinder_mesh(Vector3(0.09, 0.012, 0.09), "#ffc56a"), _radio_dial, Vector3(0.095, 0.15, 0.052), radio).rotation.x = PI / 2.0
	stand(Shapes.sphere(Vector3(0.035, 0.035, 0.03), null, 10), night("hotel_brass"), Vector3(0.095, 0.06, 0.055), radio)
	stand(Shapes.tube(PackedVector3Array([Vector3(0.14, 0.22, -0.02), Vector3(0.36, 0.72, -0.1)]), 0.0035, null, 5), night("chrome"), Vector3.ZERO, radio)
	join(radio)
	var at := spot + Vector3.UP * 0.5
	_radio_music = loop("loop_hotel_odd_waltz", at, -7.0, 11.0)
	_radio_static = loop("loop_hotel_odd_static", at, -24.0, 7.0)
	_radio_voice = Voice.add_to(self, at, -6.0)
	_radio_voice.earshot = 6.0
	_radio_handle = handle("", Vector3(0.6, 0.45, 0.6), at + Vector3.UP * 0.1, func(_by: Player) -> void:
		Sounds.play(self, "click", at, -8.0)
		_tune((station_playing + 1) % 4))
	_tune(0)


func _hollow() -> ShaderMaterial:
	var made := shade("hotel_forest", {"picture": _picture("odd_bark/color"), "around": 1.6, "moss": 0.42})
	return made


## 0 off, 1 a dance band, 2 a voice, 3 nothing but the air.
func _tune(to: int) -> void:
	station_playing = to
	_radio_handle.prompt = ["Turn on the radio", "Turn the dial", "Turn the dial", "Turn off the radio"][to]
	_radio_dial.set_shader_parameter(&"glow", Color(1.0, 0.7, 0.35))
	_radio_dial.set_shader_parameter(&"glow_power", 0.9 if to > 0 else 0.0)
	_radio_music.stop()
	_radio_static.stop()
	if to != 2 and _radio_voice.is_speaking():
		_radio_voice.quiet()
	_radio_wait = 1.0
	if to == 1:
		_radio_music.play()
	elif to >= 2:
		_radio_static.play()


func _add_mushrooms() -> void:
	var stem := night("#d8ccb4 r0.9")
	for i: int in NOTES.size():
		var angle := TAU * i / NOTES.size() + 0.4
		var at := _on_ground(-15.35 + cos(angle) * 0.42, 4.2 + sin(angle) * 0.42)
		var tall := 0.09 + 0.05 * absf(sin(i * 2.3))
		stand(Shapes.lathe(PackedVector2Array([Vector2(0.018, -0.02), Vector2(0.012, tall * 0.5), Vector2(0.014, tall)]), null, 9), stem, at)
		var cap := night("#c9572e r0.5", 0.02, true)
		cap.set_shader_parameter(&"glow", Color(0.35, 0.85, 1.0))
		_caps.append(cap)
		stand(Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, -0.012), Vector2(0.066, 0.0), Vector2(0.056, 0.028), Vector2(0.03, 0.048), Vector2(0.0, 0.054)]), null, 14), cap, at + Vector3.UP * tall)
		handle("Touch the mushroom", Vector3(0.2, 0.26, 0.2), at + Vector3.UP * tall, func(_by: Player) -> void: _touch(i, at), scenery)


func _touch(which: int, at: Vector3) -> void:
	Sounds.play(self, "hotel_odd_cap", at, -6.0, NOTES[which])
	_touched[which] = true
	var all := _touched.size() == NOTES.size()
	for i: int in _caps.size():
		if i == which or all:
			var tween := create_tween()
			tween.tween_property(_caps[i], "shader_parameter/glow_power", 1.3, 0.08)
			tween.tween_property(_caps[i], "shader_parameter/glow_power", 0.55 if all else 0.12, 2.5)


## Initials cut in the first tree. The newest cut is the oldest one.
func _add_carving() -> void:
	var tree := Vector3(NEAR[0].x, 0, NEAR[0].y)
	var face := pivot(tree + Vector3(0.12, 1.42, 0.29), scenery)
	face.rotation = Vector3(-0.03, 0.35, 0.03)
	var pale := Color(0.46, 0.4, 0.3)
	stand(Shapes.sphere(Vector3(0.36, 0.42, 0.05), null, 14), night("#5a4632 r0.95"), Vector3(0, 0, -0.035), face)
	words("M + L", 0.09, Vector3(-0.03, 0.09, 0.0), pale, "hand", face).rotation.z = 0.06
	words("IVY", 0.075, Vector3(0.05, -0.01, 0.0), pale * 0.85, "hand", face).rotation.z = -0.05
	var yours := words("YOU", 0.08, Vector3(-0.02, -0.11, 0.0), pale * 0.5, "hand", face)
	handle("Look at the carving", Vector3(0.45, 0.6, 0.25), Vector3.ZERO, func(_by: Player) -> void:
		yours.text = _initials()
		Captions.say(self, "Three sets of letters. The lowest is yours. The bark has grown over its edges."), face)
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.restored.connect(func() -> void: yours.text = _initials())


func _initials() -> String:
	var hotel := Hotel.of(self)
	var full := String(hotel.memory.get("name", "")) if hotel != null else ""
	var result := ""
	for word: String in full.split(" ", false):
		result += word.left(1).to_upper()
	return result if not result.is_empty() else "YOU"


func _add_lantern() -> void:
	var stump := (load("res://art/models/tree_stump_01/tree_stump_01.gltf") as PackedScene).instantiate() as Node3D
	scenery.add_child(stump)
	stump.scale = Vector3(0.52, 0.8, 0.52)
	stump.position = _on_ground(-11.75, 5.75, 0.02)
	stump.rotation.y = 1.0
	_dress(stump, {"moss": 0.2})
	for node: Node in stump.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).lod_bias = 0.3
	block(Vector3(0.6, 0.3, 0.6), stump.position + Vector3.UP * 0.15)
	var home := stump.position + Vector3(0, 0.29, 0)
	var shown := _lantern()
	shown.position = home
	scenery.add_child(shown)
	handle("Take the lantern", Vector3(0.3, 0.45, 0.3), home + Vector3.UP * 0.18, func(by: Player) -> void:
		if not shown.visible: # Bringing it back.
			if Hands.has(self, "lantern"):
				Hands.of(by).discard()
				shown.show()
			return
		shown.hide()
		Sounds.play(self, "click", home, -14.0, 0.7)
		Hands.of(by).take(_lantern()), scenery).set_meta(&"lantern", shown)


## A lantern to carry. The light far off among the trees does what it does.
func _lantern() -> Held:
	var made := Held.new(&"lantern", "Lantern", Vector3(0.17, 0.33, 0.17))
	var model := (load("res://art/models/wooden_lantern_01/wooden_lantern_01.gltf") as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * 0.7
	made.add_child(model)
	var flame := part(Shapes.sphere(Vector3(0.03, 0.07, 0.03), Blocks.material("#ffb050 g6"), 10), Vector3(0, 0.11, 0), made)
	var light := lamp(Vector3(0, 0.14, 0), Color(1.0, 0.66, 0.34), 1.5, 5.5, made)
	made.pose = Transform3D(Basis.from_euler(Vector3(0, 0.3, 0)), Vector3(0.27, -0.42, -0.5))
	made.data["lit"] = true
	made.verb = "Put out"
	made.mass = 1.0
	made.on_use = func(by: Player) -> void:
		made.data["lit"] = not made.data["lit"]
		flame.visible = made.data["lit"]
		light.visible = made.data["lit"]
		made.verb = "Put out" if made.data["lit"] else "Light"
		Sounds.play(by, "hotel_odd_match" if made.data["lit"] else "click", Vector3.UP, -14.0)
		Hands.of(by).describe()
	return made


# --- The window behind the branches


func _add_window() -> void:
	for side: float in [-1.0, 1.0]:
		var hinge := pivot(WINDOW_AT + Vector3(side * 1.25, 0, 0), scenery)
		_branch_sides.append(hinge)
		var places: Array[Vector3] = []
		for i: int in 8:
			places.append(Vector3(-side * (0.15 + 0.3 * (i % 4)), 0.95 + 0.42 * (i / 2), -0.05 - 0.05 * (i % 3)))
		for i: int in places.size():
			var card := QuadMesh.new()
			card.size = Vector2(1.25, 1.35)
			card.center_offset = Vector3(0, 0.6, 0)
			var spray := stand(card, _needles, places[i], hinge)
			spray.rotation = Vector3(0.12, 0.1 * (i % 3 - 1), side * (1.35 + 0.45 * (i % 3)))
	_branch_handle = handle("", Vector3(1.9, 1.7, 0.4), WINDOW_AT + Vector3(0, 1.4, 0), func(_by: Player) -> void:
		branches_open = not branches_open
		Sounds.play(self, "hotel_odd_rustle", WINDOW_AT + Vector3.UP * 1.4, -4.0)
		create_tween().tween_method(func(share: float) -> void:
			_gap = share
			_show_branches(), _gap, 1.0 if branches_open else 0.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	_show_branches()


func _show_branches() -> void:
	_branch_handle.prompt = "Let the branches go" if branches_open else "Push the branches aside"
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		_branch_sides[i].rotation.y = side * 1.15 * _gap
		_branch_sides[i].position.x = WINDOW_AT.x + side * (1.25 + 0.2 * _gap)
	var middle := (WINDOW_GAP.x + WINDOW_GAP.y) / 2.0
	var share := smoothstep(0.15, 0.9, _gap)
	shade_all(&"south_gap", Vector4(lerpf(middle, WINDOW_GAP.x, share), lerpf(middle, WINDOW_GAP.y, share), WINDOW_GAP.z + global_position.y, WINDOW_GAP.w + global_position.y))


# --- What moves


func _add_flies() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var places: Array[Transform3D] = []
	var colors: Array[Color] = []
	for i: int in FIREFLIES:
		var at := Vector3(_dice.randf_range(-19, -11), _dice.randf_range(0.4, 2.0), _dice.randf_range(2.5, 14))
		_fly_at.append(at)
		_fly_seed.append(_dice.randf() * 100.0)
		places.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.1), at))
		colors.append(Color.WHITE)
	var node := crowd(quad, shade("hotel_forest_glow", {"color": Color(0.8, 1.0, 0.35), "power": 1.8, "core": 60.0}), places, colors)
	node.custom_aabb = AABB(Vector3(-21, 0, 0), Vector3(12, 4, 16))
	_flies = node.multimesh


func _process(delta: float) -> void:
	_time += delta
	var eye := eyes()
	if eye.distance_to(_last_eyes) > 0.12:
		_last_eyes = eye
		still_for = 0.0
	still_for += delta
	_move_flies(delta, eye)
	_move_owl(delta)
	_move_far_light(delta, eye)
	_move_meteor(delta)
	_flicker()
	_listen(delta, eye)


func _move_flies(delta: float, eye: Vector3) -> void:
	var called := still_for > 5.0 and place.has_point(eye)
	for i: int in FIREFLIES:
		var luck := _fly_seed[i]
		var wander := Vector3(sin(_time * 0.21 + luck), 0.28 * sin(_time * 0.33 + luck * 2.0), cos(_time * 0.17 + luck * 1.7))
		var goal := Vector3(-15, 1.1, 8) + wander * Vector3(4.2, 1.6, 6.0)
		var speed := 0.25
		if called:
			var turn := _time * (0.22 + 0.1 * sin(luck)) + luck
			goal = eye + Vector3(cos(turn), 0, sin(turn)) * (0.9 + 0.6 * absf(sin(luck * 3.0))) + Vector3(0, -0.25 + 0.5 * sin(_time * 0.4 + luck), 0)
			speed = 0.5
		_fly_at[i] = _fly_at[i].lerp(goal, 1.0 - exp(-speed * delta))
		_fly_at[i].y = maxf(_fly_at[i].y, 0.2)
		var shine := smoothstep(0.15, 0.95, sin(_time * 1.3 + luck * 5.0) * 0.5 + 0.5)
		if called:
			shine = maxf(shine, 0.35)
		_flies.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.13), _fly_at[i]))
		_flies.set_instance_color(i, Color(1, 1, 1, shine))


## Keeps its distance, and is somewhere else after a while of not being watched.
func _move_far_light(delta: float, eye: Vector3) -> void:
	var at := eye + _far_way * 27.0
	at.y = ground_at(clampf(at.x, -60, 30), clampf(at.z, -45, 60)) + 1.25 + 0.05 * sin(_time * 1.7)
	at += Vector3(-_far_way.z, 0, _far_way.x) * 0.5 * sin(_time * 0.35)
	_far_light.position = at
	if not _is_watched(at, 0.72):
		_far_wait -= delta
		if _far_wait < 0.0:
			_far_wait = _dice.randf_range(3.0, 9.0)
			var turn := _dice.randf_range(0.5, 1.3) * (1.0 if _dice.randf() < 0.5 else -1.0)
			_far_way = _far_way.rotated(Vector3.UP, turn)
	var held := Hands.carried(self)
	var wanted := 1.0
	if held != null and held.id == &"lantern" and not held.data.get("lit", true):
		wanted = 0.0
	_far_power = move_toward(_far_power, wanted, delta * 0.8)
	_far_glow.set_shader_parameter(&"power", 1.6 * _far_power * (1.0 + 0.12 * sin(_time * 9.0) * sin(_time * 4.3)))


## True if a point is in front of the eyes, `wide` being the least cosine.
func _is_watched(at: Vector3, wide: float) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	return (-camera.global_basis.z).dot((to_global(at) - camera.global_position).normalized()) > wide


func _move_meteor(delta: float) -> void:
	var lying := _beds.any(func(bed: HotelOddLying) -> bool: return bed.in_use())
	if _meteor >= 0.0:
		_meteor += delta * 1.5
		if _meteor > 1.0:
			_meteor = -1.0
			_meteor_wait = _dice.randf_range(1.2, 4.0) if lying else _dice.randf_range(18.0, 45.0)
		_sky.set_shader_parameter(&"streak", _meteor)
		return
	_meteor_wait = minf(_meteor_wait, 2.5) if lying else _meteor_wait
	_meteor_wait -= delta
	if _meteor_wait < 0.0:
		_meteor = 0.0
		var from := Vector3(_dice.randf_range(-0.6, 0.6), 1.0, _dice.randf_range(-0.6, 0.6))
		if lying: # Where they are looking.
			var camera := get_viewport().get_camera_3d()
			from = -camera.global_basis.z * 1.6 + Vector3(_dice.randf_range(-0.5, 0.5), 0.25, _dice.randf_range(-0.5, 0.5))
		var along := Vector3(_dice.randf_range(-1, 1), -0.25, _dice.randf_range(-1, 1)).normalized()
		_sky.set_shader_parameter(&"streak_from", from - along * 0.3)
		_sky.set_shader_parameter(&"streak_to", from + along * 0.35)


func _flicker() -> void:
	if fire_lit:
		var wave := sin(_time * 11.0) * 0.5 + sin(_time * 17.3 + 1.0) * 0.3 + sin(_time * 29.0) * 0.2
		_fire_light.light_energy = 2.6 + 0.45 * wave


## Wet feet, and the voice on the radio.
func _listen(delta: float, eye: Vector3) -> void:
	_splash_wait -= delta
	var by := player()
	if by != null and by.station == null and by.seat == null and _splash_wait < 0.0 and place.has_point(eye) \
			and absf(eye.z - stream_z(eye.x)) < 0.4 and by.velocity.length() > 0.6 and absf(eye.x + 13.4) > 0.35:
		_splash_wait = 0.42
		Sounds.play(self, "hotel_odd_splash", Vector3(eye.x, 0.05, eye.z), -13.0, _dice.randf_range(0.9, 1.15))
	if station_playing == 2 and not _radio_voice.is_speaking():
		_radio_wait -= delta
		if _radio_wait < 0.0:
			_radio_wait = 2.5
			_radio_line = _radio_line % 6 + 1
			_radio_voice.speak("hotel_odd/radio_%d" % _radio_line)
