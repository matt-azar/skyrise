class_name Office80Globe
extends Prop
## The world as it was in 1986. Spin it, stop it with the brass pointer, and it
## says where you are. One island is on no other map.

const RADIUS := 0.118
const MIDDLE := Vector3(0, 0.205, 0)
const TILT := -0.41
const ISLAND := Vector2(-17.0, -26.07)

static var _map: Dictionary = {}

var spin := 0.0
var latitude := 22.0

var _station: PropStation
var _axis: Node3D
var _world: MeshInstance3D
var _pointer: Node3D
var _hum: AudioStreamPlayer3D
var _stopping := false


func _ready() -> void:
	_axis = pivot(MIDDLE)
	_axis.rotation.z = TILT
	_world = part(_sphere(), Vector3.ZERO, _axis)
	await FloorManager.breathe(self)
	_world.rotation.y = deg_to_rad(74)
	var hoop: Array[Vector3] = []
	for i: int in 41:
		var angle := lerpf(-PI / 2.0, PI * 1.5, i / 40.0)
		hoop.append(Vector3(0, sin(angle), cos(angle)) * (RADIUS + 0.011))
	tube(hoop, 0.0022, Office80Brandt.BRASS, _axis)
	await FloorManager.breathe(self)
	for side: float in [-1.0, 1.0]:
		lathe([Vector2(0.007, 0), Vector2(0.005, 0.008), Vector2(0.0025, 0.012), Vector2(0, 0.0125)], Vector3(0, side * (RADIUS + 0.008), 0), Office80Brandt.BRASS, _axis).rotation.x = 0.0 if side > 0 else PI
	_pointer = pivot(Vector3.ZERO, _axis)
	rounded(Vector3(0.011, 0.009, 0.008), 0.003, Vector3(0, 0, RADIUS + 0.011), Office80Brandt.BRASS, _pointer)
	var tip := lathe([Vector2(0, 0), Vector2(0.0032, 0.008), Vector2(0, 0.008)], Vector3(0, 0, RADIUS + 0.0012), "#a03020 r0.35", _pointer)
	tip.rotation.x = PI / 2.0
	_hum = loop("loop_office80_globe", MIDDLE, -20.0, 7.0)
	_station = station("Spin the globe", "[A] [D]  Spin     [Space]  Stop it     [W] [S]  Move the pointer", Vector3(0.28, 0.36, 0.26), Vector3(0, 0.19, 0), Vector3(0, 0.27, 0.47), MIDDLE)
	_station.field_of_view = 40.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: set_process(true))
	_pointer.rotation.x = -deg_to_rad(latitude)
	set_process(false)


## East is to the right when the globe is seen from +z.
static func _sphere() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(Office80Brandt.PICTURES + "globe.jpg") as Texture2D
	paint.roughness = 0.32
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	tool.set_material(paint)
	for row: int in 33:
		for column: int in 65:
			var angles := Vector2(TAU * column / 64.0 - PI, PI / 2.0 - PI * row / 32.0)
			var way := direction(angles)
			tool.set_normal(way)
			tool.set_uv(Vector2(column / 64.0, row / 32.0))
			tool.add_vertex(way * RADIUS)
	for row: int in 32:
		for column: int in 64:
			var a := row * 65 + column
			for index: int in [a, a + 1, a + 65, a + 1, a + 66, a + 65]:
				tool.add_index(index)
	return tool.commit()


## Longitude and latitude in radians to a point on the globe.
static func direction(angles: Vector2) -> Vector3:
	return Vector3(cos(angles.y) * sin(angles.x), sin(angles.y), cos(angles.y) * cos(angles.x))


func longitude() -> float:
	return wrapf(-rad_to_deg(_world.rotation.y), -180.0, 180.0)


## The name of a country or sea, by degrees.
static func place(east: float, north: float) -> String:
	if _map.is_empty():
		_map = Building.read_json("res://data/office80/globe.json")
	if Vector2(east, north).distance_to(ISLAND) < 2.2:
		return "I. V."
	# Small countries can hide between the grid's points, so look around a little.
	for near: Vector2 in [Vector2.ZERO, Vector2(0.6, 0), Vector2(-0.6, 0), Vector2(0, 0.6), Vector2(0, -0.6)]:
		var number := _number(east + near.x, north + near.y)
		if number > 1:
			return _map.names[number]
	return _sea(east, north)


static func _number(east: float, north: float) -> int:
	var row: Array = _map.rows[clampi(floori(90.0 - north), 0, 179)]
	var column := posmod(floori(east + 180.0), 360)
	for run: Array in row:
		column -= int(run[0])
		if column < 0:
			return int(run[1])
	return 0


static func _sea(east: float, north: float) -> String:
	var where := Vector2(east, north)
	if north > 68.0:
		return "the Arctic Ocean"
	if north < -58.0:
		return "the Southern Ocean"
	for sea: Array in [["the Mediterranean", -5, 36, 30, 46], ["the Black Sea", 28, 41, 41, 47], ["the Caspian Sea", 47, 36, 55, 47], ["the Red Sea", 32, 12, 44, 30],
			["the Caribbean", -87, 9, -60, 21], ["the Gulf of Mexico", -98, 18, -81, 31], ["Hudson Bay", -95, 51, -76, 65], ["the Persian Gulf", 47, 24, 57, 30], ["the Baltic", 10, 53, 30, 66], ["the North Sea", -3, 51, 9, 60]]:
		if Rect2(sea[1], sea[2], float(sea[3]) - float(sea[1]), float(sea[4]) - float(sea[2])).has_point(where):
			return sea[0]
	var half := "North" if north >= 0.0 else "South"
	if east > 20.0 and east < 120.0 and north < 30.0 or east >= 120.0 and east < 147.0 and north < -10.0:
		return "the Indian Ocean"
	var shore := -70.0 if north < 9.0 else -98.0 if north > 18.0 else -84.0
	return "the %s %s" % [half, "Atlantic" if east > shore and east < 30.0 else "Pacific"]


func _on_pressed(event: InputEvent) -> void:
	if Office80Brandt.acts(event):
		stop()
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		spin = clampf(spin + motion.screen_relative.x * 0.012 * Settings.mouse_sensitivity, -14.0, 14.0)
		return
	var step := Office80Brandt.step_of(event)
	if step != 0:
		spin = clampf(spin + step * 1.1, -14.0, 14.0)


func stop() -> void:
	_stopping = true
	sound("office80_desk_glass_tap", MIDDLE, -12.0, 0.8)


func _process(delta: float) -> void:
	var push := _station.stick()
	spin = clampf(spin + push.x * 9.0 * delta, -14.0, 14.0)
	if push.y != 0.0:
		latitude = clampf(latitude - push.y * 32.0 * delta, -82.0, 82.0)
		_pointer.rotation.x = -deg_to_rad(latitude)
	spin *= exp(-(16.0 if _stopping else 0.32) * delta)
	_world.rotation.y = wrapf(_world.rotation.y + spin * delta, -PI, PI)
	var loud := clampf(absf(spin) / 9.0, 0.0, 1.0)
	if loud > 0.02 and not _hum.playing:
		_hum.play()
	_hum.volume_db = lerpf(-38.0, -14.0, sqrt(loud))
	_hum.pitch_scale = 0.7 + loud * 0.7
	if absf(spin) < 0.03:
		spin = 0.0
		_hum.stop()
		if _stopping:
			_stopping = false
			_name_it()
		if not _station.in_use():
			set_process(false)


func _name_it() -> void:
	var here := place(longitude(), latitude)
	if here == "I. V.":
		var times := int(Facts.value("office80.island", 0))
		Facts.put("office80.island", times + 1)
		Captions.say(self, "An island. The map gives it two letters and no name." if times == 0 else "I. V. Twenty-six south, seventeen west. Still there.")
		return
	Captions.say(self, here[0].to_upper() + here.substr(1) + ".", 2.0)
