extends Prop
## The great searchlight. The desk stands by the railing, and the lamp hangs from
## a ring rail over it, so it can shine into any cell on any tier.
##
## Where the beam rests for a while, the cell may answer: with a sound, or by
## sending back as many flashes as it was sent.

signal answered(number: int, flashes: int)

const RING := 3.9
const HIGH := 2.92
const LOWEST := -1.1 # Radians below level.
const HIGHEST := 0.12
const TURN := 0.75 # Radians a second, at most.
const REST := 2.6 # Seconds of stillness before an answer.
const CELL_OUT := 13.0
const FILTERS: Array[Array] = [["Clear", "fff0cc"], ["Amber", "ffa838"], ["Red", "ff3626"], ["Green", "46ff84"], ["Blue", "5a86ff"]]
const SOUNDS: Array[Array] = [["security_lamp_knock", "Two knocks come back."], ["security_lamp_scrape", "A chair moves."], ["security_lamp_tap", "Somebody taps a pencil, four times."]]

var is_on := true
var color := 0
## Which way the lamp points: around the tower from the east, and up from level.
var around := 0.9
var tilt := -0.5
var is_shut := false
## How often the shutter closed since the beam last moved.
var flashes := 0
## The numbers of the cells that have answered.
var heard: Array[int] = []

var _net: SecurityNet
var _floor: Node3D # Its origin is the middle of the lowest storey.
var _carriage: Node3D
var _head: Node3D
var _lens: MeshInstance3D
var _beam: MeshInstance3D
var _paint := ShaderMaterial.new()
var _light: SpotLight3D
var _spark: MeshInstance3D
var _station: PropStation
var _wheel: Node3D
var _switch: Interactable
var _hum: AudioStreamPlayer3D
var _gear: AudioStreamPlayer3D
var _speed := Vector2.ZERO
var _still := 0.0
var _is_done := false # This cell has had its say.
var _cell: Dictionary = {}
var _busy := false


func _ready() -> void:
	remember()
	_net = SecurityNet.of(self)
	_floor = pivot(Vector3.ZERO)
	_floor.transform = transform.affine_inverse()
	_carriage = pivot(Vector3.ZERO, _floor)
	_make_lamp()
	_spark = ball(0.075, Vector3.ZERO, "#fff2c0 r0.5 g6", _floor)
	_spark.visibility_range_end = 0.0
	_spark.hide()
	words("GREAT LAMP", 0.034, Vector3(0, 0.695, 0.14), Color("1c1408"), "deco")
	_wheel = pivot(Vector3(-0.36, 0.78, -0.03))
	lathe([Vector2(0.11, 0), Vector2(0.125, 0), Vector2(0.125, 0.016), Vector2(0.11, 0.016)] as Array[Vector2], Vector3.ZERO, "hotel_brass", _wheel).rotation.z = PI / 2.0
	for i: int in 3:
		box(Vector3(0.012, 0.23, 0.014), Vector3(-0.008, 0, 0), "hotel_brass", _wheel).rotation.x = i * PI / 3.0
	cylinder(0.014, 0.08, Vector3(-0.05, 0.1, 0), "#2e1d13 r0.4", _wheel).rotation.z = PI / 2.0
	_station = station("Work the great lamp", "", Vector3(0.6, 0.4, 0.4), Vector3(0, 0.98, 0), Vector3(0, 1.7, 0.6), Vector3(0, 1.2, -2))
	_station.field_of_view = 62.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_station.finished.connect(_on_left)
	_switch = handle("", Vector3(0.14, 0.2, 0.12), Vector3(0.24, 0.72, 0.19), func(_player: Player) -> void: switch_on(not is_on))
	_switch.name = "Switch"
	box(Vector3(0.09, 0.14, 0.03), Vector3(0.24, 0.72, 0.145), "#1c1a18 r0.3")
	var lever := box(Vector3(0.02, 0.07, 0.02), Vector3(0.24, 0.72, 0.17), "hotel_brass")
	lever.name = "Lever"
	_hum = loop("loop_security_lamp_hum", Vector3.ZERO, -24.0, 9.0, _head)
	_gear = loop("loop_security_lamp_gear", Vector3.ZERO, -20.0, 14.0, _carriage)
	set_process(false)
	_show()
	_pose()


func _make_lamp() -> void:
	var paint := "#4c5a55 r0.45 m0.4"
	var iron := "security_iron"
	for side: float in [-1.0, 1.0]: # A fork, hanging from two wheels on the rail.
		box(Vector3(0.05, 0.5, 0.09), Vector3(side * 0.43, HIGH + 0.2, 0), iron, _carriage)
	box(Vector3(0.91, 0.06, 0.12), Vector3(0, HIGH + 0.46, 0), iron, _carriage)
	for side: float in [-1.0, 1.0]:
		cylinder(0.06, 0.05, Vector3(side * 0.2, HIGH + 0.53, 0.09), "hotel_brass", _carriage).rotation.x = PI / 2.0
	_head = pivot(Vector3(0, HIGH, 0), _carriage)
	var drum: Array[Vector2] = [Vector2(0, -0.34), Vector2(0.16, -0.32), Vector2(0.3, -0.2), Vector2(0.36, -0.02), Vector2(0.37, 0.3), Vector2(0.4, 0.3), Vector2(0.4, 0.36), Vector2(0.35, 0.36), Vector2(0.33, 0.1)]
	lathe(drum, Vector3.ZERO, paint, _head).rotation.x = -PI / 2.0
	for z: float in [-0.12, 0.08]:
		lathe([Vector2(0.37, 0), Vector2(0.385, 0.005), Vector2(0.385, 0.02), Vector2(0.37, 0.025)] as Array[Vector2], Vector3(0, 0, -z), "hotel_brass", _head).rotation.x = -PI / 2.0
	for i: int in 3: # Vents on top
		box(Vector3(0.16, 0.07, 0.03), Vector3(0, 0.37, -0.12 + i * 0.1), paint, _head)
	for side: float in [-1.0, 1.0]:
		cylinder(0.05, 0.09, Vector3(side * 0.4, 0, 0), "hotel_brass", _head).rotation.z = PI / 2.0
	_lens = part(Shapes.lathe(PackedVector2Array([Vector2(0.35, 0), Vector2(0.2, 0.02), Vector2(0, 0.03)]), null), Vector3(0, 0, -0.33), _head)
	_lens.rotation.x = -PI / 2.0
	for i: int in 5: # The shutter's slats, on edge until it shuts.
		var slat := box(Vector3(0.68 * sin(acos(clampf((i - 2) * 0.36, -1.0, 1.0))), 0.13, 0.008), Vector3(0, (i - 2) * 0.13, -0.385), "#2a322f r0.5 m0.3", _head)
		slat.name = "Slat%d" % i
	_light = SpotLight3D.new()
	_light.position = Vector3(0, 0, -0.4)
	_light.spot_range = 26.0
	_light.spot_angle = 9.5
	_light.spot_angle_attenuation = 0.7
	_light.spot_attenuation = 0.4
	_light.light_energy = 7.0
	_light.light_specular = 0.15
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_light.shadow_enabled = false
	_head.add_child(_light)
	_paint.shader = load("res://game/props/security/lamp/beam.gdshader") as Shader
	var cone := CylinderMesh.new()
	cone.bottom_radius = 2.0
	cone.top_radius = 0.33
	cone.height = 11.0
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 40
	cone.rings = 0
	cone.material = _paint
	_beam = part(cone, Vector3(0, 0, -5.9), _head)
	_beam.rotation.x = PI / 2.0
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func switch_on(now: bool) -> void:
	is_on = now
	sound("security_lamp_switch", Vector3(0.24, 0.72, 0.15), -8.0)
	_show()


## Moves the lamp at once, or by a part of its speed, in radians.
func turn_to(new_around: float, new_tilt: float) -> void:
	around = wrapf(new_around, 0.0, TAU)
	tilt = clampf(new_tilt, LOWEST, HIGHEST)
	_pose()


## The way to a cell: around, and up.
static func way_to(cell: Dictionary) -> Vector2:
	var drop := Building.lift("security", int(cell.tier)) - Building.lift("security", 3) + 1.45 - HIGH
	return Vector2(TAU * int(cell.side) / SecurityNet.SIDES, atan2(drop, CELL_OUT - RING))


## The cell in the beam, or nothing.
func aimed_at() -> Dictionary:
	for cell: Dictionary in _net.cells:
		var way := way_to(cell)
		if absf(angle_difference(around, way.x)) < 0.1 and absf(tilt - way.y) < 0.075:
			return cell
	return {}


func _on_began() -> void:
	if not is_on:
		switch_on(true)
	_hum.play()
	_gear.play()
	_gear.stream_paused = true
	_moved()
	_say()
	_show()
	set_process(true)


func _on_left() -> void:
	set_process(false)
	_speed = Vector2.ZERO
	_shut(false)
	_hum.stop()
	_gear.stop()
	_show()


func _on_pressed(event: InputEvent) -> void:
	var pick := Captions.picked(event)
	if pick >= 0 and pick < FILTERS.size() and pick != color:
		color = pick
		sound("security_lamp_filter", Vector3(0, 0.95, 0), -10.0)
		_show()
		_say()
	elif event.is_action_pressed(&"extra"):
		switch_on(not is_on)


func _say() -> void:
	var where := "Cell %d   %s     " % [int(_cell.number), _cell.title] if not _cell.is_empty() else ""
	_station.say_hint(where + "[Arrows] Aim   [Space] Shutter   [1]-[5] Filter: %s   [Q] Lamp" % FILTERS[color][0])


func _shut(now: bool) -> void:
	if is_shut == now:
		return
	is_shut = now
	sound("security_lamp_shutter", transform.affine_inverse() * (_floor.transform.affine_inverse() * _carriage.position), -6.0, 1.0 if now else 1.1)
	if not now and _station.in_use():
		flashes += 1
		_still = 0.0
		_is_done = false
	_show()


func _moved() -> void:
	_still = 0.0
	flashes = 0
	_is_done = false


func _process(delta: float) -> void:
	var push := _station.stick()
	_speed = _speed.move_toward(Vector2(push.x, -push.y) * TURN * Vector2(1.0, 0.7), delta * 2.4)
	_shut(_station.is_held())
	if _speed.length() > 0.01:
		turn_to(around + _speed.x * delta, tilt + _speed.y * delta)
		_moved()
		_wheel.rotation.x += _speed.x * delta * 5.0
	_gear.stream_paused = _speed.length() < 0.04
	_gear.pitch_scale = 0.7 + _speed.length() * 0.5
	var now := aimed_at()
	if now.get("number", -1) != _cell.get("number", -1):
		_cell = now
		_say()
	_still += delta
	if _still > REST and is_on and not is_shut and not _is_done and not _cell.is_empty() and not _busy:
		_is_done = true
		_answer(_cell, flashes)


## Vacant cells send one flash too many. So does 51, and it does not wait to be
## sent any.
func _answer(cell: Dictionary, sent: int) -> void:
	var number := int(cell.number)
	var is_vacant := int(cell.count) == 0
	var back := 0
	if number == 51:
		back = sent + 1
	elif sent > 0:
		back = sent + (1 if is_vacant else 0)
	elif is_vacant:
		return # Nobody is there.
	if number not in heard:
		heard.append(number)
	var spot := transform.affine_inverse() * (_net.place_of(cell) * Vector3(0.5, 1.4, 0.2))
	if back == 0:
		var reply: Array = SOUNDS[number % SOUNDS.size()]
		sound(reply[0], spot, 4.0)
		Captions.say(self, reply[1])
		answered.emit(number, 0)
		return
	_busy = true
	_spark.position = _net.place_of(cell) * Vector3(0.95, 2.45, 1.16)
	for i: int in back:
		_spark.show()
		sound("security_lamp_blink", spot, 0.0)
		await get_tree().create_timer(0.3, false).timeout
		_spark.hide()
		await get_tree().create_timer(0.28, false).timeout
		if not is_inside_tree():
			return
	_busy = false
	Captions.say(self, "Cell %d: %s." % [number, "one flash" if back == 1 else "%d flashes" % back])
	answered.emit(number, back)


func _show() -> void:
	var tint := Color(String(FILTERS[color][1]))
	var shines := is_on and not is_shut
	_light.visible = shines
	_light.light_color = tint
	_beam.visible = shines
	_paint.set_shader_parameter(&"tint", tint)
	_paint.set_shader_parameter(&"strength", 0.05 if _station.in_use() else 0.2)
	_lens.material_override = Blocks.material("#%s r0.2 g%s" % [String(FILTERS[color][1]), "4" if is_on else "0.05"])
	for i: int in 5:
		(_head.get_node("Slat%d" % i) as Node3D).rotation.x = 0.0 if is_shut else PI / 2.0
	_switch.prompt = "Switch the lamp off" if is_on else "Switch the lamp on"
	(get_node(^"Lever") as Node3D).rotation.x = -0.5 if is_on else 0.5


func _pose() -> void:
	var out := Vector3(cos(around), 0, sin(around))
	_carriage.transform = Transform3D(Basis.looking_at(out), out * RING + Vector3.UP * position.y)
	_head.rotation.x = tilt
	var eye := Vector3(0, 0.95, 1.35)
	_station.view.global_transform = _head.global_transform * Transform3D(Basis.looking_at(Vector3(0, 0, -9.0) - eye), eye)


func capture() -> Dictionary:
	return {"on": is_on, "color": color, "around": around, "tilt": tilt, "heard": heard.duplicate()}


func restore(state: Dictionary) -> void:
	is_on = bool(state.get("on", true))
	color = clampi(int(state.get("color", 0)), 0, FILTERS.size() - 1)
	heard.assign((state.get("heard", []) as Array).map(func(one: Variant) -> int: return int(one)))
	turn_to(float(state.get("around", around)), float(state.get("tilt", tilt)))
	_show()
