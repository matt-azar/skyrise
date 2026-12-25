class_name MoonSuitsBench
extends MoonSuitsWorks
## Pokorny's bench, with a music box to mend. Four wheels go on four pins so that each
## touches the next, and then the crank turns the little Moon round the little Earth.

const TOOTH := 0.0066 # Between two teeth, across a wheel: a wheel of 16 teeth is 16 of these wide.
const MIDDLE := Vector3(-0.1, 1.11, 0.268) # Of the brass plate
const FIRST := Vector2(-0.215, -0.01) # The crank's wheel
const TEETH_FIRST := 12
const TEETH_LAST := 16
const RIGHT: Array[int] = [16, 8, 24, 12] # What belongs on each pin
const TURNS: Array[float] = [40.0, -50.0, 38.0, -40.0, 45.0] # Which way each next pin lies, in degrees
const TRAY: Array[Vector3] = [Vector3(-0.32, 0.934, 0.40), Vector3(-0.20, 0.934, 0.415), Vector3(-0.04, 0.934, 0.395), Vector3(0.12, 0.934, 0.41)]
const WHEELS: Array[int] = [8, 24, 12, 16] # As they lie in the tray
const PAINTS: Array[String] = ["#d2571e r0.4", "#c9a24e r0.3 m0.8", "#8fa392 r0.4", "#b4b9bb r0.3 m0.8"]
const LONG := 31.0 # Seconds of music

## Which wheel is on each pin, or -1.
var pins: Array[int] = [-1, -1, -1, -1]
var is_mended := false
var angle := 0.0

var _station: PropStation
var _spots: Array[Vector2] = [] # The crank's wheel, the four pins and the last wheel
var _wheels: Array[Node3D] = []
var _first: Node3D
var _last: Node3D
var _crank: Node3D
var _moon: Node3D
var _mark: Node3D
var _picked := 0
var _turned := 0.0
var _tune: AudioStreamPlayer3D
var _playing := 0.0
var _tick := 0.0
var _lamp: SpotLight3D
var _shade: StandardMaterial3D
var _is_lit := true


func _ready() -> void:
	_spots.append(FIRST)
	var teeth: Array[int] = [TEETH_FIRST]
	teeth.append_array(RIGHT)
	teeth.append(TEETH_LAST)
	for i: int in 5:
		var a := deg_to_rad(TURNS[i])
		_spots.append(_spots[i] + Vector2(cos(a), sin(a)) * (teeth[i] + teeth[i + 1]) * TOOTH / 2.0)
	_first = _gear(TEETH_FIRST, "#c08a4a r0.3 m0.8")
	_first.position = _place(0)
	_last = _gear(TEETH_LAST, "#c08a4a r0.3 m0.8")
	_last.position = _place(5)
	for i: int in 4:
		cylinder(0.005, 0.034, _place(i + 1) + Vector3(0, 0, 0.006), STEEL).rotation.x = PI / 2.0
		_wheels.append(_gear(WHEELS[i], PAINTS[i]))
	_crank = pivot(Vector3.ZERO, _first)
	box(Vector3(0.012, 0.07, 0.006), Vector3(0, 0.028, 0.022), STEEL, _crank)
	cylinder(0.008, 0.035, Vector3(0, 0.058, 0.04), ORANGE, _crank).rotation.x = PI / 2.0
	# The Earth, and the Moon on its arm
	var home := MIDDLE + Vector3(0.205, -0.01, 0.0)
	tube([_place(5) + Vector3(0, 0.03, 0.004), home + Vector3(0, 0.022, 0.004)], 0.002, BLACK)
	tube([_place(5) + Vector3(0, -0.03, 0.004), home + Vector3(0, -0.022, 0.004)], 0.002, BLACK)
	cylinder(0.022, 0.008, home + Vector3(0, 0, 0.004), "#c08a4a r0.3 m0.8").rotation.x = PI / 2.0
	cylinder(0.005, 0.05, home + Vector3(0, 0, 0.025), STEEL).rotation.x = PI / 2.0
	ball(0.026, home + Vector3(0, 0, 0.055), "#3f73a8 r0.4")
	_moon = pivot(home + Vector3(0, 0, 0.045))
	tube([Vector3.ZERO, Vector3(0, 0.075, 0), Vector3(0, 0.082, 0.01)], 0.0018, STEEL, _moon)
	ball(0.0095, Vector3(0, 0.082, 0.014), "#c9c6bc r0.9", _moon)
	_mark = pivot(Vector3.ZERO)
	tube(_ring(0.013), 0.0022, "#ff8a30 g1.6", _mark)
	_mark.hide()
	_tune = loop("moon_suits_clair", MIDDLE, -6.0, 14.0)
	(_tune.stream as AudioStreamOggVorbis).loop = false
	_station = station("Repair the music box", "[A] [D]  Pin      [W] [S]  Try a wheel      Hold [Space]  Turn the crank      [Esc]  Leave",
			Vector3(0.62, 0.42, 0.34), Vector3(-0.1, 1.12, 0.36), MIDDLE + Vector3(0, 0.16, 0.62), MIDDLE + Vector3(0, -0.02, 0))
	_station.field_of_view = 46.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: _mark.show())
	_station.finished.connect(func() -> void: _mark.hide())
	_make_bench()
	remember()
	_show()
	join()


func _make_bench() -> void:
	# A lamp on an arm
	cylinder(0.06, 0.02, Vector3(0.42, 0.92, 0.16), SAGE_DARK)
	tube([Vector3(0.42, 0.92, 0.16), Vector3(0.50, 1.25, 0.12), Vector3(0.22, 1.52, 0.24)], 0.008, ALUMINUM)
	var head := pivot(Vector3(0.20, 1.52, 0.26))
	head.rotation = Vector3(0.25, 0, -0.45)
	lathe([Vector2(0.02, 0.05), Vector2(0.075, -0.05), Vector2(0.071, -0.05), Vector2(0.015, 0.045)], Vector3.ZERO, ORANGE, head)
	_shade = bead(Vector3(0, -0.015, 0), 0.028, head)
	_lamp = SpotLight3D.new()
	_lamp.position = Vector3(0.16, 1.44, 0.30)
	_lamp.light_color = Color("ffd9a6")
	_lamp.light_energy = 1.3
	_lamp.spot_range = 1.6
	_lamp.spot_angle = 52.0
	_lamp.light_bake_mode = Light3D.BAKE_DISABLED
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 7.0
	add_child(_lamp)
	_lamp.basis = Basis.looking_at(Vector3(-0.35, -1.0, 0.05), Vector3.FORWARD)
	handle("Switch the lamp", Vector3(0.2, 0.2, 0.2), Vector3(0.20, 1.52, 0.26), func(_player: Player) -> void:
		_light(not _is_lit)
		sound("moon_suits_click", Vector3(0.2, 1.5, 0.3), -8.0))
	_light(true)
	# Three drawers on the right
	for i: int in 3:
		var y := 0.33 + 0.19 * i
		var drawer := pivot(Vector3(0.78, y, 0.69))
		rounded(Vector3(0.47, 0.17, 0.016), 0.006, Vector3(0, 0, 0.008), PANEL, drawer)
		box(Vector3(0.44, 0.012, 0.5), Vector3(0, -0.07, -0.25), SAGE_DARK, drawer)
		rounded(Vector3(0.12, 0.016, 0.02), 0.006, Vector3(0, 0.03, 0.026), ORANGE, drawer)
		tape(["CORD ENDS", "CORD", "WASHERS"][i], 0.016, Vector3(0, -0.025, 0.018), drawer)
		if i == 0:
			for k: int in 7:
				ball(0.018, Vector3(-0.16 + 0.05 * k, -0.045, -0.1 - 0.05 * (k % 3)), ["#c9b67e r1", "#d2571e r1", "#e8e2d0 r1"][k % 3], drawer)
		elif i == 1:
			for k: int in 3:
				ball(0.05, Vector3(-0.13 + 0.12 * k, -0.02, -0.14), ["#e8e2d0 r1", "#c9b67e r1", "#8fa392 r1"][k], drawer)
		else:
			for k: int in 8:
				cylinder(0.012 + 0.002 * (k % 3), 0.003, Vector3(-0.16 + 0.045 * k, -0.062, -0.08 - 0.05 * (k % 3)), STEEL, drawer)
		var is_out := [false]
		var pull := handle("Open the drawer", Vector3(0.47, 0.17, 0.08), Vector3(0, 0, 0.03), func(_player: Player) -> void:
			is_out[0] = not is_out[0]
			sound("drawer_open" if is_out[0] else "drawer_close", drawer.position, -9.0)
			turn_to(drawer, "position:z", 0.97 if is_out[0] else 0.69, 0.35), drawer)
		pull.name = "Drawer%d" % i
	# The vise
	var jaw := pivot(Vector3(-0.95, 0.95, 0.66))
	box(Vector3(0.12, 0.09, 0.03), Vector3(0, 0.045, 0), SAGE_DARK, jaw)
	cylinder(0.011, 0.14, Vector3(0, 0.02, 0.07), STEEL, jaw).rotation.x = PI / 2.0
	var bar := pivot(Vector3(0, 0.02, 0.14), jaw)
	cylinder(0.006, 0.15, Vector3.ZERO, STEEL, bar)
	var shut := [true]
	handle("Turn the vise", Vector3(0.18, 0.2, 0.26), Vector3(-0.95, 0.99, 0.72), func(_player: Player) -> void:
		shut[0] = not shut[0]
		sound("moon_suits_valve", jaw.position, -8.0, 0.8)
		turn_to(bar, "rotation:z", 0.0 if shut[0] else -TAU * 2.0, 0.8)
		turn_to(jaw, "position:z", 0.66 if shut[0] else 0.70, 0.8))


func _light(on: bool) -> void:
	_is_lit = on
	_lamp.visible = on
	light_up(_shade, Color("ffd9a6"), 2.6 if on else 0.05)


func _place(spot: int, off := 0.0) -> Vector3:
	return MIDDLE + Vector3(_spots[spot].x, _spots[spot].y, 0.012 + off)


func _ring(radius: float) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in 17:
		path.append(Vector3(sin(TAU * i / 16.0), cos(TAU * i / 16.0), 0) * radius)
	return path


## A wheel whose first tooth points along +X.
func _gear(teeth: int, material: String) -> Node3D:
	var hub := pivot(Vector3.ZERO)
	var outline := PackedVector2Array()
	var middle := teeth * TOOTH / 2.0
	for i: int in teeth * 4:
		var part_way: float = [-0.30, -0.14, 0.14, 0.30][i % 4]
		var reach := middle + (TOOTH * 0.42 if i % 4 in [1, 2] else -TOOTH * 0.5)
		var a := TAU * ((i / 4) + part_way) / teeth
		outline.append(Vector2(cos(a), sin(a)) * reach)
	part(Shapes.prism(outline, 0.010, Blocks.material(material)), Vector3.ZERO, hub)
	cylinder(0.011, 0.018, Vector3.ZERO, STEEL, hub).rotation.x = PI / 2.0
	if teeth >= 12: # Holes, so that one can see it turn
		var holes := 3 if teeth < 20 else 5
		for i: int in holes:
			var a := TAU * i / holes + 0.3
			cylinder(middle * 0.18, 0.0106, Vector3(cos(a), sin(a), 0) * middle * 0.58, "#2a2118 r0.9", hub).rotation.x = PI / 2.0
	return hub


func _on_pressed(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		_picked = posmod(_picked + (1 if event.is_action_pressed(&"right") else -1), 4)
		sound("moon_suits_tick", MIDDLE, -12.0)
		_show()
	elif event.is_action_pressed(&"forward"):
		try_wheel(_picked, 1)
	elif event.is_action_pressed(&"back"):
		try_wheel(_picked, -1)


## Puts the next loose wheel on a pin, or none after the last.
func try_wheel(pin: int, step: int) -> void:
	var choices: Array[int] = [-1]
	for i: int in 4:
		if i not in pins or pins[pin] == i:
			choices.append(i)
	put(pin, choices[posmod(choices.find(pins[pin]) + step, choices.size())])


func put(pin: int, wheel_id: int) -> void:
	pins[pin] = wheel_id
	is_mended = false
	_turned = 0.0
	_tune.stop()
	_playing = 0.0
	sound("moon_suits_gear", _place(pin + 1), -8.0, 1.0 if wheel_id < 0 else 1.5 - WHEELS[wheel_id] * 0.025)
	if wheel_id >= 0 and _too_wide(pin):
		Captions.say(self, "This wheel is too large for this pin.")
	_show()


func _teeth(spot: int) -> int:
	if spot == 0:
		return TEETH_FIRST
	if spot == 5:
		return TEETH_LAST
	return WHEELS[pins[spot - 1]] if pins[spot - 1] >= 0 else 0


func _too_wide(pin: int) -> bool:
	for other: int in 6:
		if other != pin + 1 and _teeth(other) > 0:
			if _spots[other].distance_to(_spots[pin + 1]) < (_teeth(other) + _teeth(pin + 1)) * TOOTH / 2.0 - TOOTH * 0.4:
				return true
	return false


## How many wheels in a row turn with the crank. All six when it is right.
func train() -> int:
	var count := 1
	while count < 6:
		var gap := _spots[count].distance_to(_spots[count - 1]) - (_teeth(count) + _teeth(count - 1)) * TOOTH / 2.0
		if _teeth(count) == 0 or absf(gap) > TOOTH * 0.4 or (count < 5 and _too_wide(count - 1)):
			break
		count += 1
	return count


func _show() -> void:
	for i: int in 4:
		var pin := pins.find(i)
		_wheels[i].transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), TRAY[i]) if pin < 0 else Transform3D(Basis.IDENTITY, _place(pin + 1, 0.012 if _too_wide(pin) else 0.0))
	_mark.position = _place(_picked + 1, 0.026)
	_turn_all()


## Every wheel follows the one before it, tooth in gap.
func _turn_all() -> void:
	var angles: Array[float] = [angle]
	var count := train()
	_first.rotation.z = angle
	for i: int in range(1, count):
		var way := (_spots[i] - _spots[i - 1]).angle()
		var teeth := float(_teeth(i))
		angles.append(way + PI - PI / teeth + (way - angles[i - 1]) * _teeth(i - 1) / teeth)
		var node := _last if i == 5 else _wheels[pins[i - 1]]
		node.rotation.z = angles[i]
	if count == 6:
		_moon.rotation.z = angles[5] * 0.5


func _process(delta: float) -> void:
	if _playing > 0.0:
		_playing -= delta
		angle -= delta * 1.6 * clampf(_playing, 0.15, 1.0)
		_turn_all()
	elif _station.in_use() and _station.is_held():
		angle -= delta * 3.0
		_tick += delta * 3.0
		_turn_all()
		if _tick > TAU / 12.0:
			_tick = 0.0
			sound("moon_suits_tick", _place(train() - 1), -16.0, randf_range(0.9, 1.1))
		if train() == 6:
			_turned += delta
			if _turned > 2.2:
				play()


func play() -> void:
	is_mended = true
	_turned = 0.0
	_playing = LONG
	_tune.play()
	_station.say_hint("[Esc]  Leave")
	MoonBase.enter(self, "suits_music")


func capture() -> Dictionary:
	return {"pins": pins, "mended": is_mended}


func restore(state: Dictionary) -> void:
	var saved: Array = state.get("pins", [])
	for i: int in mini(saved.size(), 4):
		pins[i] = clampi(int(saved[i]), -1, 3)
	is_mended = bool(state.get("mended", false))
	_show()
