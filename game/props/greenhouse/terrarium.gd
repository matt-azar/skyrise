extends Prop
## A glass case with a small country in it. A crank changes the weather there.
## In the country stands a glasshouse, and in that one a glass case.

const WEATHERS: Array[String] = ["clear", "dew", "rain", "fog", "snow"]
## Dew, rain, fog and falling snow for each weather.
const AIR: Array[Array] = [[0.0, 0.0, 0.0, 0.0], [1.0, 0.0, 0.12, 0.0], [0.4, 1.0, 0.1, 0.0], [0.45, 0.0, 1.0, 0.0], [0.05, 0.0, 0.06, 1.0]]
const HALF := Vector2(0.42, 0.27)
const SOIL := 0.745
const EAVES := 1.13
const RIDGE := 1.36
const HOUSE := Vector2(0.13, -0.045)
const HOUSE_TURN := -0.42
const DIAL := Vector3(0.17, 0.682, 0.306)
const CRANK := Vector3(0.33, 0.682, 0.306)
## The smallest things are not drawn from farther off than this.
const SEEN_FROM := 9.0
const VISITS_A_MOVE := 3
## Where the coat hangs, a little farther on every few visits, and its turn.
const POSTS: Array[Array] = [
	[Vector2(-0.285, -0.105), 0.5], [Vector2(-0.215, -0.045), 0.9], [Vector2(-0.13, 0.07), 1.3], [Vector2(0.0, 0.05), 1.8],
	[Vector2(0.075, 0.045), 2.6], [Vector2(0.24, 0.225), 0.0],
]

var weather := 0

var _air: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _cover := 0.0
var _wet := 0.0
var _bumps := FastNoiseLite.new()
var _ground: ShaderMaterial
var _glass: ShaderMaterial
var _falling: ShaderMaterial
var _fog: ShaderMaterial
var _drops: MeshInstance3D
var _mist: MeshInstance3D
var _coat: Node3D
var _crank: Node3D
var _needle: Node3D
var _crank_handle: Interactable
var _patter: AudioStreamPlayer3D
var _station: PropStation
var _turned := 0.0
var _side := 0.0
var _look := Vector2.ZERO
var _field := 50.0
var _wanted_field := 50.0
var _busy := 0.0


func _ready() -> void:
	remember()
	_bumps.seed = 12
	_bumps.frequency = 4.2
	_bumps.fractal_octaves = 3
	await _make_country()
	await FloorManager.breathe(self)
	await _make_house()
	await FloorManager.breathe(self)
	_make_glass()
	await FloorManager.breathe(self)
	_make_works()
	await FloorManager.breathe(self)
	_coat = _make_coat()
	await FloorManager.breathe(self)
	_station = station("Look into the glass case", "[Mouse]  Look     [W] [S]  Closer and farther     [A] [D]  Move along     [E]  Turn the crank",
			Vector3(0.8, 0.6, 0.06), Vector3(0, 1.06, 0.31), Vector3(0, 1.1, 0.86), Vector3(0, 0.87, 0))
	_station.wants_mouse = false
	_station.field_of_view = _field
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_side = 0.0
		_look = Vector2.ZERO
		_field = 50.0
		_wanted_field = 50.0
		set_process(true))
	_patter = loop("loop_greenhouse_tiny_rain", Vector3(0, 1.0, 0), -60.0, 6.0)
	FloorManager.when_complete(_hang)
	_settle()


func capture() -> Dictionary:
	return {"weather": weather, "cover": _cover}


func restore(state: Dictionary) -> void:
	weather = clampi(int(state.get("weather", 0)), 0, WEATHERS.size() - 1)
	_cover = float(state.get("cover", 0.0))
	_turned = weather
	_settle()


## Turns the crank once, which brings on the next weather.
func turn_crank() -> void:
	weather = (weather + 1) % WEATHERS.size()
	sound("greenhouse_crank", CRANK, -8.0, randf_range(0.96, 1.04))
	_say_next()
	set_process(true)


## The number of the post where the coat hangs.
func place_of_coat(visits: int) -> int:
	return mini(floori((visits - 1.0) / VISITS_A_MOVE), POSTS.size() - 1)


## How high the ground lies at a place in the case.
func ground_at(place: Vector2) -> float:
	var hill := 0.1 * exp(-(place - Vector2(-0.27, -0.2)).length_squared() / 0.022) + 0.075 * exp(-(place - Vector2(0.34, -0.2)).length_squared() / 0.012)
	hill += 0.045 * exp(-(place - Vector2(-0.38, 0.16)).length_squared() / 0.008) + 0.03 * smoothstep(0.0, -0.27, place.y)
	hill += 0.018 * exp(-(place - Vector2(0.37, 0.18)).length_squared() / 0.006)
	hill += _bumps.get_noise_2dv(place * 2.0) * 0.02
	var level := SOIL + 0.028
	var flat := smoothstep(0.17, 0.1, place.distance_to(HOUSE))
	var road := smoothstep(0.04, 0.012, _from_road(place)) * 0.8
	var pool := smoothstep(0.085, 0.02, ((place - Vector2(-0.2, 0.17)) * Vector2(0.75, 1.3)).length())
	return SOIL + 0.012 + lerpf(lerpf(maxf(hill, -0.01), level - SOIL - 0.012, flat), 0.012, road * (1.0 - flat)) - pool * 0.022


## How far a place is from the middle of the path to the glasshouse.
func _from_road(place: Vector2) -> float:
	var best := 9.0
	for i: int in _road().size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(place, _road()[i], _road()[i + 1]).distance_to(place))
	return best


static func _road() -> PackedVector2Array:
	return [Vector2(-0.36, -0.21), Vector2(-0.3, -0.12), Vector2(-0.2, -0.045), Vector2(-0.15, 0.04), Vector2(-0.07, 0.075),
			Vector2(0.02, 0.07), Vector2(0.075, 0.03), Vector2(0.105, 0.0)]


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_look -= (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity * _field / 60.0
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_wanted_field *= 0.84 if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_UP else 1.19
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
		turn_crank()


func _process(delta: float) -> void:
	_change_air(delta)
	if _station.in_use():
		var stick := _station.stick()
		_wanted_field = clampf(_wanted_field * exp(stick.y * delta * 1.5), 4.0, 56.0)
		_field = lerpf(_field, _wanted_field, 1.0 - exp(-8.0 * delta))
		_station.field_of_view = _field
		_side = clampf(_side + stick.x * delta * 0.4 * clampf(_field / 40.0, 0.25, 1.0), -0.5, 0.5)
		_look -= Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down") * delta * _field / 40.0
		_look = _look.clamp(Vector2(-0.6, -0.4), Vector2(0.6, 0.35))
		var eye := Vector3(_side, 1.1, 0.86 - 0.35 * _side * _side)
		var pose := Transform3D(Basis.looking_at(Vector3(_side * 0.35, 0.87, 0) - eye), eye)
		pose.basis = Basis(Vector3.UP, _look.x) * pose.basis * Basis(Vector3.RIGHT, _look.y)
		_station.aim(global_transform * pose)
	elif _busy <= 0.0:
		set_process(false)


func _change_air(delta: float) -> void:
	_busy = 0.0
	for i: int in 4:
		var goal: float = AIR[weather][i]
		_air[i] = move_toward(_air[i], goal, delta * [0.16, 0.45, 0.2, 0.35][i])
		_busy = maxf(_busy, absf(_air[i] - goal))
	var white := 1.0 if WEATHERS[weather] == "snow" else 0.0
	_cover = move_toward(_cover, white, delta * (0.045 if white > 0.0 else 0.07))
	var damp := maxf(_air[1], _air[0] * 0.35)
	_wet = move_toward(_wet, damp, delta * 0.12)
	_busy = maxf(_busy, maxf(absf(_cover - white), absf(_wet - damp)))
	var ahead := fposmod(weather - _turned, WEATHERS.size())
	if ahead > 0.0:
		_turned = fposmod(_turned + minf(delta * 1.25, ahead), WEATHERS.size())
		if fposmod(weather - _turned, WEATHERS.size()) > WEATHERS.size() - 0.01:
			_turned = weather
		_busy = maxf(_busy, 1.0)
	_show_air()


## Skips to the end of the change, for a floor that has just loaded.
func _settle() -> void:
	for i: int in 4:
		_air[i] = AIR[weather][i]
	_wet = maxf(_air[1], _air[0] * 0.35)
	_say_next()
	_show_air()


func _show_air() -> void:
	_ground.set_shader_parameter(&"wet", _wet)
	_ground.set_shader_parameter(&"cover", _cover)
	_glass.set_shader_parameter(&"dew", _air[0])
	_glass.set_shader_parameter(&"rain", _air[1])
	_glass.set_shader_parameter(&"frost", _cover)
	_fog.set_shader_parameter(&"amount", _air[2])
	_mist.visible = _air[2] > 0.005
	_falling.set_shader_parameter(&"snow", 1.0 if _air[3] > _air[1] else 0.0)
	_falling.set_shader_parameter(&"amount", maxf(_air[1], _air[3]))
	_drops.visible = maxf(_air[1], _air[3]) > 0.005
	_crank.rotation.z = -_turned * TAU
	_needle.rotation.z = -_turned * TAU / WEATHERS.size()
	_patter.volume_db = linear_to_db(maxf(_air[1], 0.0001)) - 14.0
	if _patter.is_inside_tree() and _patter.playing != (_air[1] > 0.01):
		if _patter.playing:
			_patter.stop()
		else:
			_patter.play()


func _say_next() -> void:
	_crank_handle.prompt = "Turn the crank to “%s”" % WEATHERS[(weather + 1) % WEATHERS.size()]


func _hang() -> void:
	if not is_inside_tree():
		return
	var post: Array = POSTS[place_of_coat(Garden.of(self).visits)]
	var place: Vector2 = post[0]
	_coat.position = Vector3(place.x, ground_at(place) - 0.001, place.y)
	_coat.rotation.y = post[1]


func _make_country() -> void:
	_ground = ShaderMaterial.new()
	_ground.shader = load("res://game/props/greenhouse/tiny_ground.gdshader") as Shader
	const COLUMNS := 72
	const ROWS := 46
	var points := PackedVector3Array()
	for row: int in ROWS:
		for column: int in COLUMNS:
			var place := Vector2(float(column) / (COLUMNS - 1) * 2.0 - 1.0, 1.0 - float(row) / (ROWS - 1) * 2.0) * HALF
			points.append(Vector3(place.x, ground_at(place), place.y))
	part(StudyKit.grid_mesh(points, ROWS, COLUMNS, false, func(point: Vector3, normal: Vector3) -> Color:
		var place := Vector2(point.x, point.z)
		var spot := _bumps.get_noise_2dv(place * 9.0)
		var paint := Color("3f5f2a").lerp(Color("66803a"), clampf(spot + 0.3, 0.0, 1.0)).lerp(Color("2c4626"), clampf(-spot * 1.6, 0.0, 1.0))
		paint = paint.lerp(Color("6b665a"), smoothstep(0.75, 0.5, normal.y))
		return paint.lerp(Color("b3a88e"), smoothstep(0.02, 0.012, _from_road(place) + spot * 0.006)), _ground), Vector3.ZERO)
	await FloorManager.breathe(self)
	var pool := cylinder(0.075, 0.002, Vector3(-0.2, SOIL + 0.0085, 0.17), "#1d2f2e r0.04 m0.3")
	pool.scale = Vector3(1.3, 1.0, 0.72)
	var plants := Flora.new(21)
	for i: int in 26: # Pines no taller than a finger.
		var place := Vector2(plants.random.randf_range(-0.4, 0.4), plants.random.randf_range(-0.26, -0.06))
		if _from_road(place) < 0.035 or place.distance_to(HOUSE) < 0.125 or (absf(place.x) < 0.12 and place.y > -0.14) or POSTS.any(func(post: Array) -> bool: return place.distance_to(post[0]) < 0.045):
			continue
		_pine(plants, Vector3(place.x, ground_at(place), place.y), plants.random.randf_range(0.055, 0.11))
		await FloorManager.breathe(self)
	for i: int in 90: # Ferns and grass.
		var place := Vector2(plants.random.randf_range(-0.4, 0.4), plants.random.randf_range(-0.25, 0.26))
		if _from_road(place) < 0.022 or place.distance_to(HOUSE) < 0.11 or ((place - Vector2(-0.2, 0.17)) * Vector2(0.75, 1.3)).length() < 0.07:
			continue
		var at := Vector3(place.x, ground_at(place), place.y)
		var tall := plants.random.randf_range(0.012, 0.026) * (1.0 if place.y > 0.0 else 0.8)
		var green := plants.shade(Color("5d8436") if i % 3 > 0 else Color("7f9a45"), 0.15)
		for blade: int in 5:
			plants.leaf(Flora.aim(at, blade * 137.5, plants.vary(58.0, 16.0)), tall, tall * (0.16 if i % 3 > 0 else 0.3), 60.0, green, Color(0, 0, 0, 0), [0.7, 1.0, 0.0], 10.0, 0.0)
		await FloorManager.breathe(self)
	for i: int in 9: # Toadstools by the pool.
		var place := Vector2(-0.3, 0.1) + Vector2(plants.random.randf_range(-0.06, 0.06), plants.random.randf_range(-0.04, 0.04))
		var at := Vector3(place.x, ground_at(place), place.y)
		var tall := plants.random.randf_range(0.007, 0.014)
		plants.stem([at, at + Vector3.UP * tall], 0.0012, 0.001, Color("e6dfca"), 5)
		plants.blob(at + Vector3.UP * tall, Vector3(0.0042, 0.0026, 0.0042), Color("b4552f"), 4, 7)
	part(plants.mesh(_ground), Vector3.ZERO).visibility_range_end = SEEN_FROM
	await FloorManager.breathe(self)
	for rock: Array in [[Vector2(-0.09, 0.19), 0.028, 3], [Vector2(-0.055, 0.215), 0.014, 5], [Vector2(0.33, 0.06), 0.032, 6], [Vector2(-0.34, 0.02), 0.024, 9]]:
		var place: Vector2 = rock[0]
		var size: float = rock[1]
		var stone := StudyKit.stone(Vector3(size, size * 0.9, size * 0.8), rock[2], Color("77766c"), Color("4a622c"), 0.35, 10, 14)
		stone.surface_set_material(0, _ground)
		part(stone, Vector3(place.x, ground_at(place), place.y))
		await FloorManager.breathe(self)


func _pine(plants: Flora, at: Vector3, tall: float) -> void:
	plants.stem([at, at + Vector3(0, tall, 0)], tall * 0.035, tall * 0.008, Color("4d3b2c"), 5)
	var green := plants.shade(Color("2f5230"), 0.2)
	for ring: int in 7:
		var part_up := lerpf(0.22, 0.95, ring / 6.0)
		for i: int in 6:
			plants.leaf(Flora.aim(at + Vector3.UP * tall * part_up, i * 60.0 + ring * 31.0, -8.0), tall * lerpf(0.36, 0.06, part_up), tall * 0.12 * (1.15 - part_up), 26.0,
					green, green.lightened(0.18), [0.7, 1.0, 0.0], -14.0, 0.0)


## The glasshouse in the case. Its own case holds the smallest light.
func _make_house() -> void:
	var house := pivot(Vector3(HOUSE.x, ground_at(HOUSE), HOUSE.y))
	house.rotation.y = HOUSE_TURN
	const FRAME := "#dfe3d4 r0.5"
	const LONG := 0.074
	const DEEP := 0.046
	const WALL := 0.048
	const TOP := 0.079
	var frame := StudyKit.Weld.new()
	frame.box(Vector3(LONG * 2 + 0.008, 0.012, DEEP * 2 + 0.008), Vector3(0, 0.001, 0), "#8f8a7c r0.9")
	for z: float in [-DEEP, DEEP]:
		for i: int in 9:
			var x := lerpf(-LONG, LONG, i / 8.0)
			frame.bar(Vector3(x, 0.006, z), Vector3(x, WALL, z), 0.0018 if i % 4 == 0 else 0.001, FRAME)
			frame.bar(Vector3(x, WALL, z), Vector3(x, TOP, 0), 0.0016 if i % 4 == 0 else 0.0009, FRAME)
		for high: float in [0.007, 0.026, WALL]:
			frame.bar(Vector3(-LONG, high, z), Vector3(LONG, high, z), 0.0016, FRAME)
		frame.bar(Vector3(-LONG, (WALL + TOP) / 2.0, z / 2.0), Vector3(LONG, (WALL + TOP) / 2.0, z / 2.0), 0.0009, FRAME)
	frame.bar(Vector3(-LONG, TOP, 0), Vector3(LONG, TOP, 0), 0.002, FRAME)
	for i: int in 9: # A crest along the ridge.
		frame.box(Vector3(0.0007, 0.004, 0.0007), Vector3(lerpf(-LONG, LONG, i / 8.0), TOP + 0.003, 0), FRAME)
	for x: float in [-LONG, LONG]:
		for i: int in 5:
			var z := lerpf(-DEEP, DEEP, i / 4.0)
			frame.bar(Vector3(x, 0.006, z), Vector3(x, lerpf(TOP, WALL, absf(z) / DEEP), z), 0.0012, FRAME)
		frame.bar(Vector3(x, WALL, -DEEP), Vector3(x, WALL, DEEP), 0.0014, FRAME)
	# Inside: a floor, two benches of pots, a tree, and the table with the case.
	frame.box(Vector3(LONG * 2 - 0.002, 0.001, DEEP * 2 - 0.002), Vector3(0, 0.0075, 0), "#6c5a47 r0.9")
	frame.box(Vector3(LONG * 1.7, 0.0012, 0.013), Vector3(0, 0.021, -DEEP + 0.009), "#4a3120 r0.6")
	frame.box(Vector3(0.022, 0.001, 0.014), Vector3(0.022, 0.0205, 0.018), "#4a3120 r0.6")
	for x: float in [-0.009, 0.009]:
		frame.box(Vector3(0.0009, 0.0125, 0.011), Vector3(0.022 + x, 0.014, 0.018), "#4a3120 r0.6")
	var case_at := Vector3(0.022, 0.021, 0.018)
	frame.box(Vector3(0.0125, 0.0016, 0.0085), case_at + Vector3.UP * 0.0008, "#3f6b5c r0.45 m0.35")
	for x: float in [-0.006, 0.006]:
		for z: float in [-0.004, 0.004]:
			frame.bar(case_at + Vector3(x, 0.0016, z), case_at + Vector3(x, 0.0065, z), 0.0004, "#3f6b5c r0.45 m0.35")
			frame.bar(case_at + Vector3(x, 0.0065, z), case_at + Vector3(x, 0.0095, 0), 0.0004, "#3f6b5c r0.45 m0.35")
	for z: float in [-0.004, 0.0, 0.004]:
		frame.bar(case_at + Vector3(-0.006, 0.0095 if z == 0.0 else 0.0065, z), case_at + Vector3(0.006, 0.0095 if z == 0.0 else 0.0065, z), 0.0004, "#3f6b5c r0.45 m0.35")
	frame.box(Vector3(0.0115, 0.0008, 0.0075), case_at + Vector3.UP * 0.0019, "#4a6a2a r0.95")
	part(frame.finish(), Vector3.ZERO, house).visibility_range_end = SEEN_FROM
	await FloorManager.breathe(self)
	# Made large and shrunk, since meshes this small would lose their triangles.
	ball(0.1, case_at + Vector3(0.0014, 0.0034, 0.0006), "#fff0c8 g6", house).scale = Vector3.ONE * 0.0065
	var plants := Flora.new(4)
	for i: int in 11:
		var at := Vector3(lerpf(-LONG * 0.8, LONG * 0.8, i / 10.0), 0.0216, -DEEP + 0.009)
		plants.stem([at, at + Vector3.UP * 0.004], 0.0022, 0.003, Color("a9583a"), 6)
		for blade: int in 6:
			plants.leaf(Flora.aim(at + Vector3.UP * 0.004, blade * 137.5, plants.vary(55.0, 20.0)), plants.vary(0.011, 0.003), 0.0028, 50.0, plants.shade(Color("5f8f42"), 0.2), Color(0, 0, 0, 0), [0.5, 1.0, 0.0], 10.0, 0.0)
	plants.stem([Vector3(-0.035, 0.008, 0.008), Vector3(-0.033, 0.03, 0.006), Vector3(-0.037, 0.05, 0.004)], 0.0018, 0.0009, Color("5a4636"), 6)
	for i: int in 26:
		plants.leaf(Flora.aim(Vector3(-0.036, plants.vary(0.047, 0.008), 0.005), i * 137.5, plants.vary(20.0, 40.0)), plants.vary(0.014, 0.004), 0.005, 45.0, plants.shade(Color("4c7a3a"), 0.2), Color(0, 0, 0, 0), [0.5, 1.0, 0.0], 10.0, 0.0)
	part(plants.mesh(Flora.material(0.2, 0.35, 0.0)), Vector3.ZERO, house)
	await FloorManager.breathe(self)
	var panes := StudyKit.Weld.new()
	const WARM := "#ffd9a0 g0.3 a0.09"
	for z: float in [-1.0, 1.0]:
		panes.box(Vector3(LONG * 2, WALL - 0.006, 0.0003), Vector3(0, (WALL + 0.006) / 2.0, z * DEEP), WARM)
		panes.box(Vector3(LONG * 2, 0.0003, Vector2(DEEP, TOP - WALL).length()), Vector3(0, (WALL + TOP) / 2.0, z * DEEP / 2.0), WARM, Vector3(z * atan2(TOP - WALL, DEEP), 0, 0))
	for x: float in [-LONG, LONG]:
		panes.box(Vector3(0.0003, WALL - 0.006, DEEP * 2), Vector3(x, (WALL + 0.006) / 2.0, 0), WARM)
	part(panes.finish(), Vector3.ZERO, house)
	var bulb := ball(0.002, Vector3(-0.012, 0.058, 0.0), "#ffd9a0 g2.5", house)
	bulb.name = "Lamp"
	lamp(Vector3(-0.012, 0.056, 0.0), Color("ffc987"), 0.03, 0.26, house)


## Six panes of real glass, one mesh. The red of a corner is how near the edge
## of a pane it lies, which is where frost starts.
func _make_glass() -> void:
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/props/greenhouse/tiny_glass.gdshader") as Shader
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := 0.432
	var z := 0.282
	_pane(tool, Vector3(-x, 0.74, z), Vector3(x * 2, 0, 0), Vector3(0, EAVES - 0.74, 0))
	_pane(tool, Vector3(-x, 0.74, -z), Vector3(x * 2, 0, 0), Vector3(0, EAVES - 0.74, 0))
	_pane(tool, Vector3(-x, 0.74, -z), Vector3(0, 0, z * 2), Vector3(0, EAVES - 0.74, 0))
	_pane(tool, Vector3(x, 0.74, -z), Vector3(0, 0, z * 2), Vector3(0, EAVES - 0.74, 0))
	_pane(tool, Vector3(-x, EAVES, z), Vector3(x * 2, 0, 0), Vector3(0, RIDGE - EAVES, -z))
	_pane(tool, Vector3(-x, EAVES, -z), Vector3(x * 2, 0, 0), Vector3(0, RIDGE - EAVES, z))
	for side: float in [-x, x]:
		for corner: Vector3 in [Vector3(side, EAVES, -z), Vector3(side, RIDGE, 0), Vector3(side, EAVES, z)]:
			tool.set_color(Color(0.5, 0, 0))
			tool.set_uv(Vector2(corner.z, corner.y))
			tool.set_normal(Vector3(signf(side), 0, 0))
			tool.add_vertex(corner)
	var mesh := tool.commit()
	mesh.surface_set_material(0, _glass)
	var panes := part(mesh, Vector3.ZERO)
	panes.sorting_offset = 0.4 # In front of the fog and rain.
	_falling = ShaderMaterial.new()
	_falling.shader = load("res://game/props/greenhouse/tiny_weather.gdshader") as Shader
	_falling.set_shader_parameter(&"room", Vector3(0.82, EAVES + 0.03 - SOIL, 0.52))
	var chance := RandomNumberGenerator.new()
	chance.seed = 5
	var pieces := SurfaceTool.new()
	pieces.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 190:
		var own := Color(chance.randf(), chance.randf(), chance.randf(), chance.randf())
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			pieces.set_color(own)
			pieces.set_uv(corner)
			pieces.set_normal(Vector3.BACK)
			pieces.add_vertex(Vector3.ZERO)
	var fall := pieces.commit()
	fall.surface_set_material(0, _falling)
	fall.custom_aabb = AABB(Vector3(-0.42, 0, -0.27), Vector3(0.84, 0.6, 0.54))
	_drops = part(fall, Vector3(0, SOIL + 0.01, 0))
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fog = ShaderMaterial.new()
	_fog.shader = load("res://game/props/greenhouse/tiny_fog.gdshader") as Shader
	var room := Vector3(0.85, 0.36, 0.555)
	_fog.set_shader_parameter(&"size", room)
	var volume := BoxMesh.new()
	volume.size = room
	volume.material = _fog
	_mist = part(volume, Vector3(0, SOIL + room.y / 2.0, 0))
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mist.sorting_offset = -0.2


func _pane(tool: SurfaceTool, from: Vector3, wide: Vector3, tall: Vector3) -> void:
	const STEPS := 8
	var normal := wide.cross(tall).normalized()
	for i: int in STEPS:
		for j: int in STEPS:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var part_in := Vector2(i + corner.x, j + corner.y) / STEPS
				var edge := (part_in - Vector2.ONE * 0.5).abs() * 2.0
				tool.set_color(Color(pow(maxf(edge.x, edge.y), 3.0), 0, 0))
				tool.set_uv(Vector2(part_in.x * wide.length() + from.z, part_in.y * tall.length() + from.x * 3.0))
				tool.set_normal(normal)
				tool.add_vertex(from + wide * part_in.x + tall * part_in.y)


func _make_works() -> void:
	# A dial with the five weathers, and a crank beside it.
	var dial := pivot(DIAL)
	const BRASS := "#b8924a r0.3 m0.75"
	cylinder(0.047, 0.008, Vector3.ZERO, BRASS, dial).rotation.x = PI / 2.0
	cylinder(0.0425, 0.001, Vector3(0, 0, 0.0042), "#ece6d2 r0.35", dial).rotation.x = PI / 2.0
	for i: int in WEATHERS.size():
		var turn := PI / 2.0 - TAU * i / WEATHERS.size()
		var word := words(WEATHERS[i].to_upper(), 0.0088, Vector3(cos(turn), sin(turn), 0) * 0.031 + Vector3(0, 0, 0.0052), Color("22382f"), "serif_bold", dial)
		word.rotation.z = turn - PI / 2.0
	_needle = pivot(Vector3(0, 0, 0.0062), dial)
	part(Shapes.prism([Vector2(-0.0022, -0.006), Vector2(0.0022, -0.006), Vector2(0.0003, 0.022), Vector2(-0.0003, 0.022)], 0.001, Blocks.material("#22382f r0.5 m0.4")), Vector3.ZERO, _needle)
	cylinder(0.0042, 0.003, Vector3.ZERO, BRASS, _needle).rotation.x = PI / 2.0
	_crank = pivot(CRANK)
	cylinder(0.022, 0.012, Vector3.ZERO, BRASS, _crank).rotation.x = PI / 2.0
	cylinder(0.006, 0.03, Vector3(0, 0, 0.014), BRASS, _crank).rotation.x = PI / 2.0
	rounded(Vector3(0.012, 0.062, 0.006), 0.0025, Vector3(0, -0.024, 0.026), BRASS, _crank)
	var knob := lathe([Vector2(0, 0), Vector2(0.006, 0), Vector2(0.0085, 0.008), Vector2(0.007, 0.022), Vector2(0.009, 0.03), Vector2(0.006, 0.036), Vector2(0, 0.037)],
			Vector3(0, -0.048, 0.028), "#4a3120 r0.4", _crank)
	knob.rotation.x = PI / 2.0
	_crank_handle = handle("Turn the crank", Vector3(0.36, 0.15, 0.09), Vector3(0.25, 0.68, 0.33), func(_player: Player) -> void: turn_crank())


## A long coat on a post with a hook, no taller than a thumbnail.
func _make_coat() -> Node3D:
	var made := pivot(Vector3.ZERO)
	var sewn := StudyKit.Weld.new()
	const CLOTH := "#2e2a26 r0.95"
	sewn.box(Vector3(0.0009, 0.027, 0.0009), Vector3(0, 0.0135, -0.001), "#5a4636 r0.8")
	sewn.bar(Vector3(0, 0.0265, -0.001), Vector3(0, 0.0278, 0.0022), 0.0007, "#5a4636 r0.8")
	# Made large and shrunk, since meshes this small would lose their triangles.
	var body := Shapes.lathe([Vector2(0.0, 0.45), Vector2(0.46, 0.45), Vector2(0.36, 1.3), Vector2(0.37, 2.0), Vector2(0.31, 2.28), Vector2(0.11, 2.46), Vector2(0, 2.5)], null, 12, Vector2(1.15, 0.6))
	sewn.add(body, Transform3D(Basis.from_scale(Vector3.ONE * 0.01), Vector3(0, 0, 0.0006)), CLOTH)
	for side: float in [-1.0, 1.0]:
		sewn.bar(Vector3(side * 0.0032, 0.0226, 0.0006), Vector3(side * 0.0054, 0.0105, 0.0009), 0.0019, CLOTH)
	part(sewn.finish(), Vector3.ZERO, made)
	made.name = "Coat"
	return made
