extends Prop
## The board that works the lamps over studio A. Faders are dragged with the
## mouse, or picked with A and D and slid with W and S.

const SLOPE := deg_to_rad(17.4)
const FACE := Vector3(0, 0.853, 0.115) # The middle of the sloping panel.
const TRAVEL := 0.19
const FADERS: Array[StringName] = [&"key", &"fill", &"back", &"set", &"weather", &"house", &"master"]
const CAPS: Array[String] = ["#d9cfb8 r0.4", "#d9cfb8 r0.4", "#c79a3a r0.4", "#d06a28 r0.4", "#2f6f73 r0.4", "#5b5e63 r0.4", "#b8301f r0.4"]
const HINT := "[Mouse]  Slide and press     [A] [D]  Pick a fader     [W] [S]  Slide it     [1-5]  Scenes     [C]  Set color     [X]  Desk or corner     [Esc]  Step back"

var _face: Node3D
var _station: PropStation
var _caps: Array[Node3D] = []
var _lights: Array[StandardMaterial3D] = []
var _marker: Node3D
var _buttons: Array[Dictionary] = [] # Each has "at", "size", "press", "cap" and "glow".
var _reading: Label3D
var _picked := 0
var _dragging := -1
var _screen: TvScreen
var _rig: LightRig


func _ready() -> void:
	_face = pivot(FACE)
	_face.rotation.x = SLOPE
	_build_faders()
	_build_buttons()
	# A small monitor, so the lamps can be judged as the camera sees them.
	_screen = TvScreen.make(&"cam1", Vector2(0.352, 0.198))
	_screen.position = Vector3(-0.56, 1.222, -0.168)
	add_child(_screen)
	var clock := words("5:59", 0.05, Vector3(0.10, 1.027, -0.194), Color("#ffae3c"), "bold")
	clock.rotation.x = -atan2(0.1, 0.145)
	lamp(Vector3(0.52, 1.30, -0.06), Color("#ffd9a0"), 0.5, 1.6)
	ball(0.022, Vector3(0.545, 1.385, -0.102), "#ffd9a0 g3")
	_station = station("Work the lights", HINT, Vector3(1.6, 0.6, 0.6), Vector3(0, 1.0, 0.22), Vector3(0.02, 1.72, 0.66), Vector3(0.02, 0.98, -0.18))
	_station.wants_mouse = true
	_station.field_of_view = 62.0
	_station.pressed.connect(_on_input)
	_station.finished.connect(func() -> void: _dragging = -1)
	_rig = LightRig.of(self)
	_follow()


func _build_faders() -> void:
	rounded(Vector3(1.60, 0.008, 0.40), 0.004, Vector3(0, 0.0, 0), "#121316 r0.8", _face)
	for i: int in FADERS.size():
		var x := _fader_x(i)
		box(Vector3(0.010, 0.003, TRAVEL + 0.03), Vector3(x, 0.0045, 0), "#0a0a0b r0.9", _face)
		for tick: int in 11:
			var long := tick % 5 == 0
			box(Vector3(0.020 if long else 0.011, 0.001, 0.0016), Vector3(x + 0.032, 0.0045, TRAVEL * (0.5 - tick / 10.0)), "#d9cfb8 r0.75", _face)
		var cap := pivot(Vector3(x, 0, 0), _face)
		rounded(Vector3(0.036, 0.020, 0.05), 0.005, Vector3(0, 0.018, 0), CAPS[i], cap)
		box(Vector3(0.037, 0.003, 0.004), Vector3(0, 0.0275, 0), "#14213d r0.7", cap)
		_caps.append(cap)
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color("#2a1a08")
		glow.emission_enabled = true
		glow.emission = Color("#ffae3c")
		_lights.append(glow)
		part(Shapes.sphere(Vector3(0.016, 0.010, 0.016), glow, 12), Vector3(x, 0.006, -0.128), _face)
		_flat("Master" if i == 6 else LightRig.TITLES[i], 0.030, Vector3(x, 0.0048, 0.142), Color("#d9cfb8"))
	_marker = pivot(Vector3.ZERO, _face)
	box(Vector3(0.09, 0.002, 0.005), Vector3(0, 0.0045, 0.166), "#e07a2c g1.5", _marker)


func _build_buttons() -> void:
	_flat("SCENES", 0.021, Vector3(0.36, 0.0048, -0.178), Color("#c9652a"))
	for i: int in LightRig.PRESETS.size():
		var at := Vector3(0.42 + 0.0 * i, 0.0, -0.142 + i * 0.047)
		_add_button(at, Vector2(0.036, 0.030), "#d9cfb8", _use_preset.bind(i))
		var label := _flat(String(LightRig.PRESETS[i].title), 0.026, at + Vector3(-0.03, 0.0048, 0), Color("#d9cfb8"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_flat("SET COLOR", 0.021, Vector3(0.62, 0.0048, -0.178), Color("#c9652a"))
	for i: int in LightRig.TINTS.size():
		_add_button(Vector3(0.50 + i * 0.057, 0, -0.135), Vector2(0.042, 0.042), "#" + LightRig.TINTS[i].to_html(false), _use_tint.bind(i))
	_flat("KEY AND FILL TO", 0.021, Vector3(0.62, 0.0048, -0.055), Color("#c9652a"))
	for i: int in 2:
		var at := Vector3(0.545 + i * 0.13, 0, -0.015)
		_add_button(at, Vector2(0.05, 0.034), "#c79a3a", _use_corner.bind(i == 1))
		_flat(["News desk", "Corner"][i], 0.024, at + Vector3(0, 0.0048, 0.034), Color("#d9cfb8"))
	rounded(Vector3(0.30, 0.006, 0.062), 0.003, Vector3(0.615, 0.004, 0.115), "#1b2744 r0.1", _face)
	_reading = _flat("", 0.028, Vector3(0.615, 0.008, 0.115), Color("#ffae3c"))
	_reading.no_depth_test = false


func _flat(text: String, height: float, at: Vector3, color: Color) -> Label3D:
	var label := words(text, height, at, color, "bold", _face)
	label.rotation.x = -PI / 2.0
	return label


func _add_button(at: Vector3, size: Vector2, color: String, press: Callable) -> void:
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(color).darkened(0.35)
	glow.roughness = 0.35
	glow.emission = Color(color)
	glow.emission_energy_multiplier = 1.1
	var cap := part(Blocks.rounded_mesh(Vector3(size.x, 0.016, size.y), 0.004, "#d9cfb8"), at + Vector3(0, 0.010, 0), _face)
	cap.material_override = glow
	_buttons.append({"at": at, "size": size, "press": press, "cap": cap, "glow": glow})


func _fader_x(i: int) -> float:
	return -0.735 + i * 0.118 + (0.035 if i == 6 else 0.0)


func _use_preset(which: int) -> void:
	_rig.use_preset(which)
	fact("lighting:" + String(LightRig.PRESETS[which].title).to_snake_case())
	if which == LightRig.SIX:
		_say("5:59")
	else:
		_say(LightRig.PRESETS[which].title)


func _use_tint(which: int) -> void:
	_rig.set_tint(which)
	_say("Set: " + LightRig.TINT_TITLES[which])


func _use_corner(now: bool) -> void:
	_rig.set_corner(now)
	_say("To the corner" if now else "To the desk")


func _say(text: String) -> void:
	_reading.text = text


func _on_input(event: InputEvent) -> void:
	if _rig == null:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if event.is_pressed():
			_press_at(_spot((event as InputEventMouseButton).position))
		else:
			_dragging = -1
	elif event is InputEventMouseMotion and _dragging >= 0:
		_slide_to(_spot((event as InputEventMouseMotion).position))
	elif event is InputEventKey and event.is_pressed():
		var code := (event as InputEventKey).physical_keycode
		var picked := Captions.picked(event)
		if picked >= 0 and picked < LightRig.PRESETS.size():
			_push(picked)
		elif code == KEY_C and not event.is_echo():
			_push(LightRig.PRESETS.size() + posmod(_rig.tint + 1, LightRig.TINTS.size()))
		elif code == KEY_X and not event.is_echo():
			_push(LightRig.PRESETS.size() + LightRig.TINTS.size() + (0 if _rig.corner else 1))
		elif not event.is_echo() and event.is_action_pressed(&"left"):
			_pick(_picked - 1)
		elif not event.is_echo() and event.is_action_pressed(&"right"):
			_pick(_picked + 1)
	elif event.is_action_pressed(&"left"):
		_pick(_picked - 1)
	elif event.is_action_pressed(&"right"):
		_pick(_picked + 1)


func _pick(which: int) -> void:
	_picked = posmod(which, FADERS.size())
	sound("click", FACE, -22.0, 1.5)
	_read_fader()


## Where a point on the screen falls on the sloping panel, as x and z.
func _spot(at: Vector2) -> Vector2:
	var eye := _station.player.camera
	var from := _face.to_local(eye.project_ray_origin(at))
	var way := _face.global_basis.inverse() * eye.project_ray_normal(at)
	if way.y > -0.01:
		return Vector2.INF
	var hit := from + way * ((0.015 - from.y) / way.y)
	return Vector2(hit.x, hit.z)


func _press_at(spot: Vector2) -> void:
	for i: int in FADERS.size():
		if absf(spot.x - _fader_x(i)) < 0.05 and absf(spot.y) < TRAVEL / 2.0 + 0.05:
			_dragging = i
			_picked = i
			_slide_to(spot)
			return
	for i: int in _buttons.size():
		var button := _buttons[i]
		var away := spot - Vector2(button.at.x, button.at.z)
		if absf(away.x) < button.size.x / 2.0 + 0.008 and absf(away.y) < button.size.y / 2.0 + 0.007:
			_push(i)
			return


func _push(which: int) -> void:
	var button := _buttons[which]
	sound("tv_desk_button", FACE, -14.0)
	var cap := button.cap as Node3D
	cap.position.y = 0.004
	create_tween().tween_property(cap, "position:y", 0.010, 0.18)
	(button.press as Callable).call()


func _slide_to(spot: Vector2) -> void:
	if spot == Vector2.INF:
		return
	_set_fader(_dragging, 0.5 - spot.y / TRAVEL)


func _set_fader(which: int, level: float) -> void:
	var before := roundi(_rig.level_of(FADERS[which]) * 20.0)
	_rig.set_level(FADERS[which], level)
	if roundi(_rig.level_of(FADERS[which]) * 20.0) != before:
		sound("tv_fader", FACE, -26.0, randf_range(0.95, 1.05))
	_read_fader()


func _read_fader() -> void:
	var title := "Master" if _picked == 6 else LightRig.TITLES[_picked]
	_say("%s  %d" % [title, roundi(_rig.level_of(FADERS[_picked]) * 100.0)])


func _process(delta: float) -> void:
	if _rig == null:
		_rig = LightRig.of(self)
		return
	if _station.in_use():
		var push := _station.stick().y
		if absf(push) > 0.1:
			_set_fader(_picked, _rig.level_of(FADERS[_picked]) - push * 0.55 * delta)
	_follow()


## Puts the faders and lamps on the board where the rig says they are.
func _follow() -> void:
	if _rig == null:
		return
	for i: int in FADERS.size():
		var level := _rig.level_of(FADERS[i])
		_caps[i].position.z = TRAVEL * (0.5 - level)
		_lights[i].emission_energy_multiplier = 3.0 * (level if i == 6 else _rig.brightness(FADERS[i]))
	_marker.position.x = _fader_x(_picked)
	_marker.visible = _station.in_use()
	var scenes := LightRig.PRESETS.size()
	var tints := LightRig.TINTS.size()
	for i: int in _buttons.size():
		var lit := i == _rig.preset if i < scenes else (i - scenes == _rig.tint if i < scenes + tints else (i - scenes - tints == 1) == _rig.corner)
		(_buttons[i].glow as StandardMaterial3D).emission_enabled = lit
	# The monitor looks where the light is meant to go.
	var wanted := &"cam3" if _rig.preset == 1 else (&"cam4" if _rig.corner else &"cam1")
	if _screen.source != wanted:
		_screen.source = wanted
