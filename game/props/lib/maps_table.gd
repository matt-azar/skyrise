class_name LibMapsTable
extends Prop
## The city table: real maps of Manhattan from 1660 on, bent by
## tools/assets/lib_maps.py until they lie over each other street for street. The
## brass dial turns the years. A lens moves over them for the small print, a map
## wheel measures, and a little tower marks where this building stands. The last
## place on the dial is a map with no date, whose streets go on into the rivers.

const TOP := 0.86
const SIZE := Vector2(4.0, 2.25)
const METRES := 9400.0 ## Of the city, across the sheet.
const TOWER := Vector2(7750.0 / 9400.0, 1650.0 / 5287.5)
const PICTURE := Vector2(4096, 2304)
const LENS := 0.1
const STRENGTH := 2.1
const EYE := Vector3(0, 1.02, 0.42) ## From the lens.
const DIAL := Vector3(0, TOP + 0.108, 1.27)
const DIAL_LEAN := 0.5
const SWEEP := 0.42 ## Radians of the dial between two maps.
const HINT := "[Mouse] or [W A S D]  Move the glass      [Q] [E] or [Wheel]  Turn the dial      [Space]  Map wheel      [Esc]  Step back"
const HINT_WHEEL := "[Mouse] or [W A S D]  Roll the wheel along a street      [Space]  Read it      [Esc]  Step back"

var index := 5.0 ## Where the dial points, counting maps from 0.
var seen: Array[int] = []
var measured := 0.0 ## Metres of ground, in the last measurement.

var _maps: Array = []
var _pictures: Dictionary[int, Texture2D] = {}
var _asked: Dictionary[int, String] = {}
var _look: ShaderMaterial
var _through: ShaderMaterial
var _pair := Vector2i(-1, -1)
var _station: PropStation
var _glass: Node3D
var _wheel: Node3D
var _tread: Node3D
var _hand: Node3D
var _card: LibMapsCard
var _trail: MeshInstance3D
var _trail_mesh := ImmediateMesh.new()
var _path: PackedVector2Array = []
var _at := Vector2(0.62, 0.5)
var _goal := 5.0
var _rests := 0.0
var _measuring := false
var _light: OmniLight3D


func _ready() -> void:
	remember()
	_maps = LibMaps.data().table
	_make_sheet()
	_make_dial()
	_make_tower()
	_make_glass()
	_make_wheel()
	_light = lamp(Vector3(0, 2.02, 0), Color("ffcf94"), 0.9, 3.4)
	_card = LibMapsCard.new()
	add_child(_card)
	_station = station("Study the maps", HINT, Vector3(SIZE.x, 0.12, SIZE.y - 0.1), Vector3(0, TOP + 0.05, 0.45), Vector3(0, TOP, 0) + EYE, Vector3(0, TOP, 0))
	(_station.get_node(^"Shape") as Node3D).position.z = -0.5 # The station is by the near edge, and covers the whole top.
	_station.field_of_view = 52.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_press)
	handle("Turn the dial", Vector3(0.42, 0.16, 0.3), DIAL, func(_player: Player) -> void: turn_on())
	set_process(false)
	_show_years()
	_move(Vector2.ZERO)


func _make_sheet() -> void:
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/lib/maps_city.gdshader")
	_look.set_shader_parameter(&"tower", TOWER)
	_through = ShaderMaterial.new()
	_through.shader = _look.shader
	_through.set_shader_parameter(&"tower", TOWER)
	_through.set_shader_parameter(&"strength", STRENGTH)
	_through.set_shader_parameter(&"across", Vector2(LENS, LENS) / SIZE)
	_through.set_shader_parameter(&"glow", 0.3)
	var plane := PlaneMesh.new()
	plane.size = SIZE
	plane.material = _look
	part(plane, Vector3(0, TOP + 0.003, 0)).name = "Sheet"


func _make_dial() -> void:
	var plate := pivot(DIAL)
	plate.rotation.x = DIAL_LEAN
	# It leans back on a block of wood, with its lower edge on the shelf.
	var low := TOP - DIAL.y + 0.001
	var foot := Shapes.prism(PackedVector2Array([Vector2(-0.12, low), Vector2(0.1, low), Vector2(0.1, 0.1 * tan(DIAL_LEAN) - 0.024), Vector2(-0.12, -0.12 * tan(DIAL_LEAN) - 0.024)]), 0.16, Blocks.material("lib_oak_dark_loose"))
	part(foot, DIAL).rotation.y = PI / 2.0
	var pieces: Array[Array] = [
		[Ironwork.spun([Vector2(0.0, -0.02), Vector2(0.17, -0.02), Vector2(0.18, -0.012), Vector2(0.178, 0.0), Vector2(0.165, 0.006), Vector2(0.158, 0.003), Vector2(0, 0.003)], "#c8a866 r0.5 m0.25", 40), Vector3.ZERO]]
	for i: int in _maps.size() * 4 - 3:
		var way := _way(i / 4.0)
		pieces.append([Ironwork.rod(way * 0.148 + Vector3(0, 0.004, 0), way * (0.138 if i % 4 == 0 else 0.143) + Vector3(0, 0.004, 0), 0.0009, "#2a221a r0.6", 4), Vector3.ZERO])
	part(Ironwork.join(pieces), Vector3.ZERO, plate)
	for i: int in _maps.size():
		var way := _way(i)
		var word := words(str(int(_maps[i].year)) if i < _maps.size() - 1 else "\u2014", 0.019, way * 0.119 + Vector3(0, 0.0045, 0), Color("2a221a"), "serif_bold", plate)
		word.basis = Basis(Vector3.UP, atan2(-way.x, -way.z)) * Basis(Vector3.RIGHT, -PI / 2.0)
	_hand = pivot(Vector3(0, 0.006, 0), plate)
	part(Ironwork.join([
		[Shapes.prism(PackedVector2Array([Vector2(-0.004, -0.03), Vector2(0.004, -0.03), Vector2(0.0055, 0.02), Vector2(0, 0.1), Vector2(-0.0055, 0.02)]), 0.003, Blocks.material("#20304f r0.35 m0.5")), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.003, 0))],
		[Ironwork.spun([Vector2(0.012, 0), Vector2(0.016, 0.004), Vector2(0.011, 0.012), Vector2(0.02, 0.024), Vector2(0.021, 0.032), Vector2(0.014, 0.038), Vector2(0, 0.039)], Ironwork.BRASS), Vector3.ZERO]]), Vector3.ZERO, _hand)


## From the middle of the dial to the place of a map on it.
func _way(place: float) -> Vector3:
	var angle := (place - (_maps.size() - 1) / 2.0) * SWEEP
	return Vector3(sin(angle), 0, -cos(angle))


func _make_tower() -> void:
	var at := on_table(TOWER)
	var pieces: Array[Array] = [
		[Ironwork.spun([Vector2(0.017, 0), Vector2(0.018, 0.003), Vector2(0.012, 0.006)], Ironwork.BRASS), Vector3.ZERO],
		[Ironwork.box(Vector3(0.019, 0.034, 0.019), 0.0, Ironwork.BRASS), Vector3(0, 0.022, 0)],
		[Ironwork.box(Vector3(0.014, 0.022, 0.014), 0.0, Ironwork.BRASS), Vector3(0, 0.05, 0)],
		[Ironwork.box(Vector3(0.0095, 0.014, 0.0095), 0.0, Ironwork.BRASS), Vector3(0, 0.068, 0)],
		[Ironwork.spun([Vector2(0.0042, 0), Vector2(0.0026, 0.006), Vector2(0.0008, 0.012), Vector2(0.0005, 0.026)], Ironwork.BRASS, 10), Vector3(0, 0.075, 0)]]
	part(Ironwork.join(pieces), Vector3(at.x, TOP + 0.003, at.y)).name = "Tower"


func _make_glass() -> void:
	_glass = pivot(Vector3.ZERO)
	var handle_way := Vector3(0.62, 0, 0.785)
	part(Ironwork.join([
		[Shapes.tube(_ring(LENS, 0.018), 0.0065, Blocks.material(Ironwork.BRASS), 8), Vector3.ZERO],
		[Shapes.tube(_ring(LENS - 0.004, 0.026), 0.003, Blocks.material(Ironwork.BRASS), 6), Vector3.ZERO],
		[Ironwork.rod(handle_way * LENS + Vector3(0, 0.018, 0), handle_way * (LENS + 0.03) + Vector3(0, 0.018, 0), 0.006, Ironwork.BRASS), Vector3.ZERO],
		[Ironwork.spun([Vector2(0.007, 0), Vector2(0.01, 0.004), Vector2(0.008, 0.01), Vector2(0.0125, 0.05), Vector2(0.0115, 0.1), Vector2(0.006, 0.112), Vector2(0, 0.114)], "#3a2417 r0.35"),
			Transform3D(Basis(Quaternion(Vector3.UP, handle_way)), handle_way * (LENS + 0.028) + Vector3(0, 0.018, 0))]]), Vector3.ZERO, _glass)
	var lens := PlaneMesh.new()
	lens.size = Vector2.ONE * LENS * 2.0
	lens.material = _through
	part(lens, Vector3(0, 0.02, 0), _glass)


func _ring(radius: float, height: float) -> PackedVector3Array:
	var points: PackedVector3Array = []
	for i: int in 41:
		points.append(Vector3(cos(i * TAU / 40.0) * radius, height, sin(i * TAU / 40.0) * radius))
	return points


## A little brass wheel on a handle, that counts as it rolls.
func _make_wheel() -> void:
	_wheel = pivot(Vector3.ZERO)
	_tread = pivot(Vector3(0, 0.012, 0), _wheel)
	var spokes: Array[Array] = [[Shapes.tube(_ring(0.0105, 0), 0.0015, Blocks.material("#2a221a r0.6"), 6), Transform3D(Basis(Vector3.FORWARD, PI / 2.0), Vector3.ZERO)]]
	for i: int in 3:
		spokes.append([Ironwork.rod(Vector3(0, -0.01, 0).rotated(Vector3.RIGHT, i * PI / 3.0), Vector3(0, 0.01, 0).rotated(Vector3.RIGHT, i * PI / 3.0), 0.0008, Ironwork.BRASS, 5), Vector3.ZERO])
	part(Ironwork.join(spokes), Vector3.ZERO, _tread)
	var lean := Basis(Vector3.RIGHT, 0.5)
	part(Ironwork.join([
		[Ironwork.rod(Vector3(0.004, 0.012, 0), Vector3(0.004, 0.03, 0.008), 0.0016, Ironwork.BRASS), Vector3.ZERO],
		[Ironwork.spun([Vector2(0, -0.004), Vector2(0.019, -0.004), Vector2(0.021, 0), Vector2(0.019, 0.004), Vector2(0, 0.004)], Ironwork.BRASS), Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.004, 0.044, 0.014))],
		[Ironwork.spun([Vector2(0, 0.0045), Vector2(0.016, 0.0045), Vector2(0.016, 0.005), Vector2(0, 0.005)], "#ece6d2 r0.4"), Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.004, 0.044, 0.014))],
		[Ironwork.spun([Vector2(0.003, 0), Vector2(0.006, 0.01), Vector2(0.0055, 0.06), Vector2(0.003, 0.07), Vector2(0, 0.071)], "#3a2417 r0.35"), Transform3D(lean, Vector3(0.004, 0.06, 0.024))]]), Vector3.ZERO, _wheel)
	_rest_wheel()
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color("b3261c")
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail = MeshInstance3D.new()
	_trail.mesh = _trail_mesh
	_trail.material_override = ink
	_trail.position = Vector3(0, TOP + 0.005, 0)
	add_child(_trail)


func _rest_wheel() -> void:
	_wheel.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, 1.35), Vector3(0.5, TOP + 0.02, 1.19))


## A place on the sheet, from 0 to 1, in metres from the middle of the table.
func on_table(place: Vector2) -> Vector2:
	return (place - Vector2(0.5, 0.5)) * SIZE


func capture() -> Variant:
	return {"index": roundf(_goal), "seen": seen.duplicate(), "measured": measured}


func restore(state: Variant) -> void:
	_goal = clampf(state.index, 0, _maps.size() - 1)
	index = _goal
	measured = state.get("measured", 0.0)
	seen.assign(state.seen)
	_show_years()


## The dial goes one map on, and from the last to the first.
func turn_on() -> void:
	turn_to(fposmod(roundf(_goal) + 1.0, _maps.size()))


func turn_to(place: float) -> void:
	_goal = clampf(place, 0, _maps.size() - 1)
	for i: int in range(mini(int(index), int(_goal)), maxi(ceili(index), ceili(_goal)) + 1):
		_ask(i)
	sound("lib_maps_dial", DIAL, -8.0)
	set_process(true)


func _begin() -> void:
	_station.wants_mouse = false
	for i: int in _maps.size(): # All of them, or the dial would wait for each.
		_ask(i)
	_card.visible = true
	_write()
	_move(Vector2.ZERO)
	set_process(true)


func _finish() -> void:
	if _measuring:
		_put_down_wheel()
	_card.visible = false
	_goal = roundf(_goal)


func _process(delta: float) -> void:
	var held := 0.0
	if _station.in_use():
		held = float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
		if held != 0.0:
			_goal = clampf(_goal + held * delta * 0.8, 0, _maps.size() - 1)
			_rests = 0.35
		var way := _station.stick()
		if way != Vector2.ZERO:
			_move(way * delta * (0.22 if _measuring else 0.55))
		var eye := _glass.position + EYE
		_station.view.position = _station.view.position.lerp(eye - _station.position, 1.0 - exp(-7.0 * delta))
	_rests -= delta
	if held == 0.0 and _rests <= 0.0:
		_goal = roundf(_goal)
	if absf(index - _goal) > 0.0005:
		index = move_toward(lerpf(index, _goal, 1.0 - exp(-3.2 * delta)), _goal, delta * 0.12)
		_show_years()
	elif not _station.in_use():
		index = _goal
		_show_years()
		_let_go()
		set_process(false)
		var map: Dictionary = _maps[int(_goal)]
		Captions.say(self, map.title if int(_goal) == _maps.size() - 1 else "%s, %s" % [map.title, _year(int(_goal))], 3.0)


func _press(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_move((event as InputEventMouseMotion).screen_relative * 0.0009 * Settings.mouse_sensitivity)
	elif event is InputEventMouseButton and event.is_pressed():
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP or button == MOUSE_BUTTON_WHEEL_DOWN:
			_goal = clampf(_goal + (0.25 if button == MOUSE_BUTTON_WHEEL_UP else -0.25), 0, _maps.size() - 1)
			_rests = 0.7
	elif event.is_action_pressed(&"fire") and _station.is_held():
		if _measuring:
			_put_down_wheel()
		else:
			_pick_up_wheel()


## Moves the glass, or the wheel while it is in hand, by metres of table.
func _move(by: Vector2) -> void:
	var from := _at
	_at = (_at + by / SIZE).clamp(Vector2(0.015, 0.02), Vector2(0.985, 0.98))
	var at := on_table(_at)
	_glass.position = Vector3(at.x, TOP + 0.004, at.y)
	_through.set_shader_parameter(&"at", _at)
	if _measuring:
		_wheel.position = Vector3(at.x, TOP + 0.004, at.y)
		var step := (_at - from) * SIZE
		if step.length() > 0.0:
			measured += step.length() / SIZE.x * METRES
			_tread.rotate_object_local(Vector3.RIGHT, -step.length() / 0.012)
			_wheel.rotation.y = lerp_angle(_wheel.rotation.y, atan2(-step.x, -step.y), 0.25)
			if _path.is_empty() or (_path[-1] - at).length() > 0.004:
				_path.append(at)
				_draw_trail()
				if _path.size() % 5 == 0:
					sound("lib_maps_tick", _wheel.position, -22.0, 1.1)
			_write()


func _pick_up_wheel() -> void:
	_measuring = true
	measured = 0.0
	_path = [on_table(_at)]
	_glass.visible = false
	_wheel.transform = Transform3D(Basis.IDENTITY, _glass.position)
	_station.say_hint(HINT_WHEEL)
	sound("lib_maps_tool", _wheel.position, -14.0)
	_draw_trail()
	_write()


func _put_down_wheel() -> void:
	_measuring = false
	_glass.visible = true
	_rest_wheel()
	_station.say_hint(HINT)
	sound("lib_maps_tool", _wheel.position, -14.0, 0.9)
	_write()


func distance() -> String:
	var feet := measured * 3.28084
	var minutes := ceili(measured / 80.0)
	return "%s,  %d minute%s on foot" % ["%d feet" % int(feet) if feet < 1500.0 else "%.2f miles" % (feet / 5280.0), minutes, "" if minutes == 1 else "s"]


func _draw_trail() -> void:
	_trail_mesh.clear_surfaces()
	if _path.size() < 2:
		return
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in _path.size():
		var along := (_path[mini(i + 1, _path.size() - 1)] - _path[maxi(i - 1, 0)]).normalized().orthogonal() * 0.0016
		for side: float in [-1.0, 1.0]:
			_trail_mesh.surface_add_vertex(Vector3(_path[i].x + along.x * side, 0, _path[i].y + along.y * side))
	_trail_mesh.surface_end()


func _year(i: int) -> String:
	return str(int(_maps[i].year))


func _ask(i: int) -> void:
	if not _pictures.has(i) and not _asked.has(i):
		_asked[i] = LibMaps.FOLDER + "table/%s.webp" % _year(i)
		ResourceLoader.load_threaded_request(_asked[i])


func _picture(i: int) -> Texture2D:
	if not _pictures.has(i):
		_ask(i)
		_pictures[i] = ResourceLoader.load_threaded_get(_asked[i]) as Texture2D
		_asked.erase(i)
	return _pictures[i]


## Keeps only the maps that show, once the player has gone.
func _let_go() -> void:
	for i: int in _asked.keys():
		_picture(i)
	for i: int in _pictures.keys():
		if i != _pair.x and i != _pair.y:
			_pictures.erase(i)


func _exit_tree() -> void:
	for path: String in _asked.values():
		ResourceLoader.load_threaded_get(path)
	_asked.clear()


func _part(i: int) -> Vector4:
	if not (_maps[i] as Dictionary).has("rect"):
		return Vector4(0, 0, 1, 1)
	var r: Array = _maps[i].rect
	return Vector4(r[0] / PICTURE.x, r[1] / PICTURE.y, (r[2] - r[0]) / PICTURE.x, (r[3] - r[1]) / PICTURE.y)


func _show_years() -> void:
	var low := mini(floori(index), _maps.size() - 2)
	var pair := Vector2i(low, low + 1)
	if index == floorf(index): # One map alone, so only one need be in memory.
		pair = Vector2i(int(index), int(index))
	for look: ShaderMaterial in [_look, _through]:
		if pair != _pair:
			look.set_shader_parameter(&"older", _picture(pair.x))
			look.set_shader_parameter(&"newer", _picture(pair.y))
			look.set_shader_parameter(&"older_part", _part(pair.x))
			look.set_shader_parameter(&"newer_part", _part(pair.y))
			look.set_shader_parameter(&"grows", 1.0 if pair.y == _maps.size() - 1 and pair.x != pair.y else 0.0)
		look.set_shader_parameter(&"blend", index - pair.x)
	_pair = pair
	_hand.rotation.y = -(index - (_maps.size() - 1) / 2.0) * SWEEP
	var near := roundi(index)
	if absf(index - near) < 0.12 and is_inside_tree() and (_station.in_use() or is_processing()) and near not in seen:
		seen.append(near)
		if range(_maps.size() - 1).all(func(i: int) -> bool: return i in seen):
			Lanthorn.stamp(self, "map")
	_write()


func _write() -> void:
	if _card == null or not _card.visible:
		return
	var i := clampi(roundi(index), 0, _maps.size() - 1)
	var map: Dictionary = _maps[i]
	var more: String = map.here
	if _measuring or _path.size() > 1:
		more = distance()
	_card.write("%s, %s" % [map.title, _year(i)] if i < _maps.size() - 1 else String(map.title), map.maker, map.note, more)
