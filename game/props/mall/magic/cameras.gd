extends Prop
## The mall's cameras on one live monitor. The last of them is on the fifth
## floor. The mall has four, and nobody has put a tree up.

const Kit := preload("res://game/props/mall/magic/kit.gd")
## Name, storey, where it hangs and what it looks at.
const CAMERAS: Array[Array] = [
	["CAM 1  LEVEL 14  FOUNTAIN", 0, Vector3(-7.5, 3.3, 14.2), Vector3(3, 0.4, 5)],
	["CAM 2  LEVEL 14  STALLS", 0, Vector3(7.6, 3.3, 5.0), Vector3(14, 0.8, -1)],
	["CAM 3  LEVEL 15  GALLERY", 1, Vector3(-9.6, 3.3, 14.2), Vector3(2, 0.2, 5)],
	["CAM 4  LEVEL 16  GALLERY", 2, Vector3(9.6, 3.3, 14.2), Vector3(-2, 0.2, 5)],
	["CAM 5  LEVEL 16  MAGIC SHOP", 2, Vector3(9.7, 3.3, -7.9), Vector3(-1, 0.6, -13)],
	["CAM 6  LEVEL 17  GALLERY", 3, Vector3(-9.6, 3.3, 14.2), Vector3(2, 0.0, 5)],
	["CAM 7  LEVEL 17  GROTTO", 3, Vector3(-0.9, 3.3, -7.9), Vector3(7, 0.8, -13)],
	["CAM 8  LEVEL 17  THIS ROOM", 3, Vector3(-1.9, 3.3, -8.0), Vector3(-7.5, 0.6, -13.5)],
	["CAM 9  LEVEL 18  GALLERY", 9, Vector3.ZERO, Vector3.ZERO]]
const EVERY := 0.12
const MIDDLE := Vector3(0, 1.36, 0.13)

var which := 0

var _picture: SubViewport
var _camera: Camera3D
var _upstairs: SubViewport
var _away: Camera3D
var _presents: Array[Node3D] = []
var _fairy: Array[StandardMaterial3D] = []
var _visits := 0
var _label: Label3D
var _screen: StandardMaterial3D
var _station: PropStation
var _next := 0.0
var _turn := 0.0
var _clock: Label3D


func _ready() -> void:
	_picture = SubViewport.new()
	_picture.size = Vector2i(480, 360)
	_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_picture)
	_camera = Camera3D.new()
	_camera.fov = 72
	_camera.far = 45.0
	_picture.add_child(_camera)
	_screen = StandardMaterial3D.new()
	_screen.albedo_color = Color.BLACK
	_screen.roughness = 0.15
	_screen.emission_enabled = true
	_screen.emission_energy_multiplier = 0.95
	_screen.emission_texture = _picture.get_texture()
	var glass := QuadMesh.new()
	glass.size = Vector2(0.72, 0.54)
	glass.material = _screen
	part(glass, MIDDLE)
	_label = words("", 0.026, MIDDLE + Vector3(-0.34, 0.24, 0.006), Color("d8ffe0"), "terminal")
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_clock = words("", 0.04, Vector3(0, 1.705, 0.14), Color(1.6, 0.5, 0.3), "terminal")
	for side: Array in [[-1.85, "ELEVATOR\n1 CAR\nWAITING"], [-1.05, "SHOPPERS\nTODAY\n1"], [1.05, "ESCALATORS\nUP 3\nDOWN 3"], [1.85, "FOUND\nCHILDREN\n0"]]:
		words(side[1], 0.062, Vector3(side[0], 1.32, 0.137), Color(0.35, 1.1, 0.6), "terminal")
	for side: Array in [[-1.45, "LEVEL 14\nOPEN"], [-0.72, "LEVEL 15\nOPEN"], [0.0, "LEVEL 16\nOPEN"], [0.72, "LEVEL 17\nOPEN"], [1.45, "LEVEL 18\nOPEN"]]:
		words(side[1], 0.066, Vector3(side[0], 2.03, 0.137), Color(1.2, 0.75, 0.3) if side[0] < 1.0 else Color(1.3, 0.3, 0.25), "terminal")
	_station = station("Watch the cameras", "[A] [D]  Other cameras      [W] [S]  Turn the camera", Vector3(0.9, 0.8, 0.2), Vector3(0, 1.3, 0.2), Vector3(0, 1.36, 0.98), Vector3(0, 1.35, 0))
	_station.field_of_view = 52.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		for step: int in 2:
			if event.is_action_pressed([&"left", &"right"][step]):
				show_camera(posmod(which + step * 2 - 1, CAMERAS.size())))
	show_camera(0)


func show_camera(number: int) -> void:
	which = number
	_turn = 0.0
	_next = 0.0
	_label.text = CAMERAS[number][0]
	sound("mall_magic_static", MIDDLE, -26.0, 1.4)
	if int(CAMERAS[number][1]) == 9:
		if _upstairs == null:
			_build_upstairs()
		_visits += 1
		for i: int in _presents.size():
			_presents[i].visible = i < 2 + _visits
		_screen.emission_texture = _upstairs.get_texture()
		if _visits == 1:
			Captions.say(self, "The elevator stops at 17.")
	else:
		_screen.emission_texture = _picture.get_texture()


func _process(delta: float) -> void:
	if Kit.distance(self) > 6.0:
		return
	if _station.in_use():
		_turn = clampf(_turn + _station.stick().y * delta * 0.7, -0.7, 0.7)
	_next -= delta
	if _next > 0.0:
		return
	_next = EVERY if _station.in_use() else 0.4
	var now := Time.get_datetime_dict_from_system()
	_clock.text = "%02d:%02d" % [int(now.hour), int(now.minute)]
	if int(CAMERAS[which][1]) == 9:
		_away.rotation.y = _turn * 0.6 + 0.05
		for i: int in _fairy.size():
			_fairy[i].emission_energy_multiplier = 2.6 if int(Time.get_ticks_msec() / 700.0) % _fairy.size() == i else 0.7
		_upstairs.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	var floors := FloorManager.containing(self)
	var origin := floors.floor_root.global_position if floors != null and floors.floor_root != null else Vector3.ZERO
	origin.y += int(CAMERAS[which][1]) * 4.0
	_camera.global_position = origin + (CAMERAS[which][2] as Vector3)
	_camera.look_at(origin + (CAMERAS[which][3] as Vector3))
	_camera.rotate_y(-_turn)
	_picture.render_target_update_mode = SubViewport.UPDATE_ONCE


## A gallery like the others, with its shops shut and its tree lit. It is in a
## world of its own, which seems right.
func _build_upstairs() -> void:
	_upstairs = SubViewport.new()
	_upstairs.size = Vector2i(480, 360)
	_upstairs.own_world_3d = true
	_upstairs.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_upstairs)
	var hall := Node3D.new()
	_upstairs.add_child(hall)
	_away = Camera3D.new()
	_away.position = Vector3(0.6, 3.1, 6.6)
	_away.rotation.x = -0.26
	_away.fov = 74
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("07060c")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("5a5a90")
	air.ambient_light_energy = 0.35
	air.glow_enabled = true
	_away.environment = air
	hall.add_child(_away)
	var room := Kit.Join.new()
	room.box(Vector3(18, 0.1, 22), Vector3(0, -0.05, -3), "terrazzo")
	room.box(Vector3(18, 0.1, 22), Vector3(0, 3.8, -3), "#6a3a62 r0.9")
	room.box(Vector3(18, 3.8, 0.2), Vector3(0, 1.9, -10), "#4a2246 r0.6")
	for side: float in [-1.0, 1.0]:
		room.box(Vector3(0.2, 3.8, 22), Vector3(side * 6.4, 1.9, -3), "#4a2246 r0.6")
		for i: int in 3: # Shutters down.
			for slat: int in 13:
				room.box(Vector3(0.08, 0.17, 3.4), Vector3(side * 6.26, 0.1 + slat * 0.19, -7.6 + i * 4.4), "#8a8c94 r0.5 m0.4", Vector3(0, 0, side * 0.25))
		for i: int in 2:
			room.cylinder(0.3, 3.8, Vector3(side * 3.9, 1.9, -7 + i * 6.5), "tile_teal")
	for slat: int in 13:
		room.box(Vector3(5, 0.17, 0.08), Vector3(0, 0.1 + slat * 0.19, -9.86), "#8a8c94 r0.5 m0.4", Vector3(0.25, 0, 0))
	for y: float in [0.42, 0.52]:
		room.box(Vector3(1.8, 0.05, 0.5), Vector3(-2.7, y - 0.05, -1.5), "wood")
	var tree := Kit.Join.new()
	for tier: int in 6:
		var wide := 1.35 - tier * 0.2
		tree.lathe([Vector2(wide, tier * 0.42), Vector2(wide * 0.4, tier * 0.42 + 0.5), Vector2(0.0, tier * 0.42 + 0.72)], Vector3(0, 0.45, -4.6), "#14402c r1", 14)
	tree.cylinder(0.12, 0.5, Vector3(0, 0.25, -4.6), "wood")
	var holder := MeshInstance3D.new()
	holder.mesh = room.add(tree.done()).done()
	hall.add_child(holder)
	for tint: String in ["#ff5040", "#ffc850", "#50e070", "#50a0ff"]:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(tint)
		paint.emission_enabled = true
		paint.emission = Color(tint)
		_fairy.append(paint)
	for i: int in 4:
		var bulbs := MultiMesh.new()
		bulbs.transform_format = MultiMesh.TRANSFORM_3D
		bulbs.mesh = Shapes.sphere(Vector3.ONE * 0.075, _fairy[i], 6)
		bulbs.instance_count = 22
		for k: int in 22:
			var along := (k * 4 + i) / 88.0
			var wide := lerpf(1.36, 0.1, along)
			var angle := along * TAU * 8.0
			bulbs.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(sin(angle) * wide, 0.5 + along * 2.55, cos(angle) * wide - 4.6)))
		var strand := MultiMeshInstance3D.new()
		strand.multimesh = bulbs
		hall.add_child(strand)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 1.8, -2.4)
	glow.light_color = Color("ffb070")
	glow.light_energy = 1.6
	glow.omni_range = 8.0
	hall.add_child(glow)
	for i: int in 9:
		var gift := MeshInstance3D.new()
		var size := Vector3(0.4 + 0.1 * (i % 3), 0.28 + 0.08 * (i % 4), 0.36)
		gift.mesh = Kit.Join.new().box(size, Vector3(0, size.y / 2.0, 0), ["#a8282c r0.4", "#1f8a86 r0.4", "#f0b040 r0.4", "#d86c9c r0.4"][i % 4]).box(size * Vector3(0.15, 1.01, 1.02), Vector3(0, size.y / 2.0, 0), "#fbf6ea r0.5").done()
		var angle := -1.5 + i * 0.4
		gift.position = Vector3(sin(angle) * 1.75, 0, cos(angle) * 1.5 - 4.4)
		gift.rotation.y = i * 1.1
		hall.add_child(gift)
		_presents.append(gift)
