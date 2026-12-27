extends Prop
## The company's model of its line. A lever runs the car round the town, and the
## drawer of the table is unlocked while the car stands at Tallow Street.

const DATA := "res://data/basement_subway/model.json"
const SPEED := 15.0 ## Of the real line, in meters a second.
const NEAR := 16.0 ## How far from a stop the car may be when it is halted there.
const DRAWER := Vector3(0, 0.4, 1.37)
const OUT := 0.6
const CARD := Vector3(0.1, 0.0016, 0.064)

var running := false
var at_stop: StringName = SubwayLine.HOME
var is_open := false
var has_pass := true

var _s: float = SubwayLine.STOPS[SubwayLine.HOME]
var _way := 1.0
var _speed := 0.0
var _wait := 0.0
var _scale := Vector2.ONE
var _middle := Vector2.ZERO
var _rails := 0.0
var _water := 0.0
var _car: Node3D
var _ferry: Node3D
var _lever: Node3D
var _switch: Interactable
var _drawer: Node3D
var _pull: Interactable
var _push: Interactable
var _letter: Document
var _pass: Interactable
var _card: Node3D
var _town: ShaderMaterial
var _hum: AudioStreamPlayer3D
var _layer := 0
var _clock := 0.0
var _sliding: Tween


func _ready() -> void:
	remember()
	var data: Dictionary = Building.read_json(DATA)
	_scale = Vector2(data.scale[0], data.scale[1])
	_middle = Vector2(data.middle[0], data.middle[1])
	_rails = data.rails
	_water = data.water
	_car = pivot(Vector3.ZERO)
	part(SubwayModels.mesh("company_model", "Car"), Vector3.ZERO, _car)
	_ferry = pivot(Vector3.ZERO)
	part(SubwayModels.mesh("company_model", "Ferry"), Vector3.ZERO, _ferry)
	_light_the_town(data.houses)
	for id: String in data.stations:
		var spot: Array = data.stations[id]
		var label := words(SubwayLine.NAMES[StringName(id)], 0.022, Vector3(spot[0], 0.853, float(spot[2]) + (0.075 if id == "larkspur" else 0.085)), Color("2a1c10"), "serif_bold")
		label.rotation.x = -PI / 2.0
		box(Vector3(0.24, 0.004, 0.034), Vector3(label.position.x, 0.851, label.position.z), "#d8c58f r0.5")
	_make_lever()
	_make_drawer()
	_hum = loop("loop_subway_motor", Vector3(0, 0.9, 0), -26.0, 7.0)
	_hum.pitch_scale = 1.7
	_hum.stream_paused = true
	_place_car()
	_place_ferry()
	_show()
	Blocks.light_from_probes(self)


func _process(delta: float) -> void:
	_clock += delta
	_place_ferry()
	if _wait > 0.0:
		_wait -= delta
		return
	if not running and at_stop.is_empty() and _speed <= 0.0:
		return
	if not running and at_stop.is_empty():
		_speed = maxf(0.0, _speed - delta * 30.0)
	elif not running:
		# Rolls the last of the way to the platform.
		var stop: float = SubwayLine.STOPS[at_stop]
		if is_equal_approx(_s, stop):
			return
		_s = move_toward(_s, stop, delta * SPEED * 0.6)
		_place_car()
		if is_equal_approx(_s, stop):
			_speed = 0.0
			sound("subway_carriage_bell", _car.position, -16.0, 1.9)
			_show()
		return
	else:
		_speed = minf(SPEED, _speed + delta * 12.0)
	_s += _speed * _way * delta
	if _s >= SubwayLine.STOPS[SubwayLine.FAR] or _s <= SubwayLine.STOPS[SubwayLine.HOME]:
		_s = clampf(_s, SubwayLine.STOPS[SubwayLine.HOME], SubwayLine.STOPS[SubwayLine.FAR])
		_way = 1.0 if _s < 100.0 else -1.0
		_speed = 0.0
		_wait = 1.6
		sound("subway_carriage_bell", _car.position, -18.0, 1.9)
	_place_car()


## Whether the car stands at a station, and which.
func standing_at() -> StringName:
	return at_stop if not running and not at_stop.is_empty() and is_equal_approx(_s, SubwayLine.STOPS[at_stop]) else &""


func work_lever() -> void:
	running = not running
	at_stop = &""
	if running:
		_speed = 0.0
		if is_open:
			_slide(false)
	else:
		for id: StringName in SubwayLine.STOPS:
			if absf(SubwayLine.STOPS[id] - _s) < NEAR:
				at_stop = id
		_wait = 0.0
	sound("subway_notch", _lever.position, -10.0, 1.4)
	_show()
	fact("subway_company_model")


func capture() -> Variant:
	return [running, _s, String(at_stop), is_open, has_pass]


func restore(state: Variant) -> void:
	var saved: Array = state
	running = saved[0]
	_s = saved[1]
	at_stop = StringName(str(saved[2]))
	has_pass = saved[4]
	_place_car()
	_slide(bool(saved[3]), true)
	_show()


func _show() -> void:
	_lever.rotation.z = -0.55 if running else 0.55
	_switch.prompt = "Stop the car" if running else "Start the car"
	_hum.stream_paused = not running
	_town.set_shader_parameter(&"lit", 1.0 if running or standing_at() != &"" else 0.35)
	for one: Interactable in [_pull, _push] as Array[Interactable]:
		one.enabled = is_open == (one == _push)
		one.collision_layer = _layer if one.enabled else 0
	_letter.enabled = is_open
	_pass.enabled = is_open and has_pass
	_card.visible = has_pass


func _place_car() -> void:
	var back := _on_table(SubwayLine.point(_s - 3.0))
	var front := _on_table(SubwayLine.point(_s + 3.0))
	var way := front - back
	_car.position = (back + front) / 2.0
	_car.rotation.y = atan2(-way.z, way.x)


func _on_table(at: Vector3) -> Vector3:
	return Vector3((at.x - _middle.x) * _scale.x, _rails, (at.z - _middle.y) * _scale.y)


## The ferry crosses the harbor and comes back.
func _place_ferry() -> void:
	var along := sin(_clock * 0.09)
	_ferry.position = Vector3(0.1 + 0.62 * along, _water + 0.001 * sin(_clock * 1.7), 1.08 - 0.05 * along * along)
	_ferry.rotation = Vector3(0.03 * sin(_clock * 1.1), 0.0 if cos(_clock * 0.09) > 0.0 else PI, 0)


func _make_lever() -> void:
	var foot := Vector3(0.62, 0.83, 1.38)
	rounded(Vector3(0.12, 0.03, 0.08), 0.008, foot + Vector3(0, 0.01, 0), "brass")
	_lever = pivot(foot + Vector3(0, 0.03, 0))
	cylinder(0.006, 0.11, Vector3(0, 0.055, 0), "brass", _lever)
	ball(0.014, Vector3(0, 0.115, 0), "#241a14 r0.3", _lever)
	_switch = handle("Start the car", Vector3(0.22, 0.2, 0.16), foot + Vector3(0, 0.09, 0), func(_player: Player) -> void: work_lever())
	_switch.name = "Lever"
	box(Vector3(0.34, 0.003, 0.05), Vector3(0, 0.8315, 1.5), "brass")
	var plate := words("The drawer opens when the car stands at Tallow Street.", 0.0105, Vector3(0, 0.834, 1.5), Color("22180c"), "serif_bold")
	plate.rotation.x = -PI / 2.0
	plate.visibility_range_end = 5.0


func _make_drawer() -> void:
	var dark := "#33200f r0.45"
	var wood := "#5b3820 r0.4"
	_drawer = pivot(DRAWER)
	_drawer.name = "Drawer"
	rounded(Vector3(0.94, 0.46, 0.03), 0.01, Vector3(0, 0, -0.012), dark, _drawer)
	rounded(Vector3(0.82, 0.34, 0.03), 0.012, Vector3.ZERO, wood, _drawer)
	box(Vector3(0.8, 0.012, 0.64), Vector3(0, -0.1, -0.34), dark, _drawer)
	for x: float in [-0.4, 0.4]:
		box(Vector3(0.014, 0.16, 0.64), Vector3(x, -0.03, -0.34), dark, _drawer)
	box(Vector3(0.8, 0.16, 0.014), Vector3(0, -0.03, -0.655), dark, _drawer)
	box(Vector3(0.77, 0.003, 0.62), Vector3(0, -0.092, -0.34), "#3c4a3a r1", _drawer)
	for x: float in [-0.2, 0.2]:
		tube([Vector3(x - 0.05, 0, 0.012), Vector3(x - 0.05, -0.02, 0.035), Vector3(x + 0.05, -0.02, 0.035), Vector3(x + 0.05, 0, 0.012)], 0.006, "brass", _drawer)
	# The table's top hangs over the drawer, so its edge opens it too.
	_pull = handle("Open the drawer", Vector3(0.9, 0.62, 0.42), DRAWER + Vector3(0, 0.15, 0.19), func(_player: Player) -> void: _on_drawer())
	_pull.name = "Pull"
	_layer = _pull.collision_layer
	_push = handle("Close the drawer", Vector3(0.9, 0.4, 0.09), Vector3(0, 0, 0.02), func(_player: Player) -> void: _on_drawer(), _drawer)
	_push.name = "Push"
	_letter = Document.new()
	_letter.name = "Letter"
	_letter.text = "basement_subway/model_letter"
	_letter.position = Vector3(-0.15, -0.086, -0.2)
	_letter.rotation.y = 0.06
	_drawer.add_child(_letter)
	_card = pivot(Vector3(0.18, -0.088, -0.2), _drawer)
	_card.rotation.y = -0.15
	_draw_pass(_card)
	_pass = handle("Take the pass", Vector3(0.14, 0.03, 0.1), Vector3(0.18, -0.08, -0.2), _on_pass_taken, _drawer)
	_pass.name = "Pass"


func _on_drawer() -> void:
	if not is_open and standing_at() != SubwayLine.GHOST:
		sound("subway_lever_stuck", DRAWER, -14.0, 1.5)
		return
	_slide(not is_open)
	_show()


func _slide(now: bool, instant := false) -> void:
	is_open = now
	if _sliding != null:
		_sliding.kill()
	var to := DRAWER + Vector3(0, 0, OUT if now else 0.0)
	if instant:
		_drawer.position = to
		return
	sound("drawer_open" if now else "drawer_close", DRAWER, -8.0)
	_sliding = create_tween().set_trans(Tween.TRANS_SINE)
	_sliding.tween_property(_drawer, ^"position", to, 0.6)


func _on_pass_taken(player: Player) -> void:
	has_pass = false
	var held := Held.new(&"subway_pass", "Pass No. 1", CARD)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.03, -0.06, -0.22))
	held.precious = true
	_draw_pass(held)
	Hands.of(player).take(held)
	sound("subway_ticket", _drawer.position, -10.0)
	_show()


func _draw_pass(parent: Node3D) -> void:
	box(CARD, Vector3.ZERO, "#d9cba0 r0.7", parent)
	var rows: Array[Array] = [["LARKSPUR & HARBOR RAILWAY", 0.0048, -0.022], ["PASS No. 1", 0.0095, -0.009], ["Good on all cars", 0.0052, 0.007], ["Not transferable", 0.0042, 0.021]]
	for row: Array in rows:
		var line := words(row[0], row[1], Vector3(0, 0.0012, row[2]), Color("3a1512"), "serif_bold", parent)
		line.rotation.x = -PI / 2.0
		line.visibility_range_end = 4.0


## Four walls of windows for every house, in one mesh.
func _light_the_town(houses: Array) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in houses.size():
		var h: Array = houses[i]
		var middle := Vector3(h[0], h[1], h[2])
		var size := Vector3(h[3], h[4], h[5])
		for side: int in 4:
			var turn := Basis(Vector3.UP, PI / 2.0 * side)
			var wide := size.x if side % 2 == 0 else size.z
			var deep := size.z if side % 2 == 0 else size.x
			var across := maxf(1.0, roundf(wide / 0.013))
			var up := maxf(1.0, roundf(size.y / 0.016))
			tool.set_normal(turn * Vector3.BACK)
			tool.set_uv2(Vector2(i * 4 + side, 0))
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)] as Array[Vector2]:
				tool.set_uv(Vector2(corner.x * across, corner.y * up))
				tool.add_vertex(middle + turn * Vector3((corner.x - 0.5) * wide, corner.y * size.y, deep / 2.0 + 0.0008))
	_town = ShaderMaterial.new()
	_town.shader = load("res://game/props/basement/subway/windows.gdshader")
	tool.set_material(_town)
	part(tool.commit(), Vector3.ZERO)
