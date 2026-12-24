extends Prop
## The mixing desk: a fader and an ON button for each channel, and a master.
## The needles follow what RadioAir is really letting through.

const STRIPS: Array[float] = [-0.44, -0.275, -0.11, 0.055, 0.22, 0.42]
const MASTER := 5
const PANEL := Vector3(0, 0.07, 0.27)
const PANEL_TILT := -78.0
const BRIDGE := Vector3(0, 0.175, -0.165)
const BRIDGE_TILT := -18.0
const SLOT_FROM := 0.115
const SLOT_LONG := 0.17
const SWING := 0.86 # Radians either side of upright.
const FADE_SPEED := 0.9
const NEAR := 9.0
const ON_PAINT := "#ff5a2a r0.35 g0.9"
const OFF_PAINT := "#4a1c12 r0.4"

var strip := 2

var _station: PropStation
var _panel: Node3D
var _caps: Array[Node3D] = []
var _buttons: Array[Interactable] = []
var _lenses: Array[MeshInstance3D] = []
var _letters: Array[Label3D] = []
var _needles: Array[Node3D] = []
var _heights: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _speeds: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _pointer: MeshInstance3D
var _air: RadioAir


func _ready() -> void:
	_panel = pivot(PANEL)
	_panel.rotation_degrees.x = PANEL_TILT
	for i: int in STRIPS.size():
		_add_fader(i)
		if i != MASTER:
			_add_button(i)
		_add_needle(i)
	_pointer = part(Shapes.prism(PackedVector2Array([Vector2(-0.012, 0.018), Vector2(0.012, 0.018), Vector2(0, 0)]), 0.006,
			Blocks.material("#ffb04a g2.5")), Vector3(STRIPS[strip], 0.306, 0.008), _panel)
	_pointer.hide()
	_station = station("Work the desk", "", Vector3(1.12, 0.2, 0.3), Vector3(0, 0.2, -0.18), Vector3(0, 0.66, 0.52), Vector3(0, 0.12, -0.03))
	Blocks.add_shape(_station, "Panel", Vector3(1.12, 0.07, 0.42), Vector3(0, -0.13, 0.26))
	_station.field_of_view = 62.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_pointer.show()
		_describe())
	_station.finished.connect(_pointer.hide)
	FloorManager.when_complete(_connect)


func _connect() -> void:
	_air = RadioAir.on(self)
	if _air != null:
		_air.desk_changed.connect(_show)
		_show()


func _add_fader(i: int) -> void:
	words("MASTER" if i == MASTER else RadioAir.NAMES[i], 0.021, Vector3(STRIPS[i], 0.396, 0.0045), Color("#2a221a"), "sign", _panel)
	var cap := pivot(Vector3(STRIPS[i], SLOT_FROM, 0.012), _panel)
	rounded(Vector3(0.034, 0.05, 0.02), 0.005, Vector3.ZERO, "#1c1a18 r0.45" if i != MASTER else "#8a2c18 r0.45", cap)
	box(Vector3(0.03, 0.003, 0.001), Vector3(0, 0, 0.0105), "#f0e4c8 r0.5", cap)
	_caps.append(cap)


func _add_button(i: int) -> void:
	var lens := rounded(Vector3(0.056, 0.04, 0.018), 0.006, Vector3(STRIPS[i], 0.052, 0.012), OFF_PAINT, _panel)
	_lenses.append(lens)
	_letters.append(words("ON", 0.017, Vector3(STRIPS[i], 0.052, 0.0217), Color("#fff0d8"), "bold", _panel))
	var button := handle("", Vector3(0.09, 0.07, 0.05), Vector3(STRIPS[i], 0.052, 0.02), func(_player: Player) -> void: toggle(i), _panel)
	button.name = "On%d" % i
	_buttons.append(button)


func _add_needle(i: int) -> void:
	var bridge := pivot(BRIDGE)
	bridge.rotation_degrees.x = BRIDGE_TILT
	var needle := pivot(Vector3(STRIPS[i], 0.028, 0.0178), bridge)
	box(Vector3(0.0022, 0.066, 0.001), Vector3(0, 0.036, 0), "#1a1208 r0.5", needle)
	needle.rotation.z = SWING
	_needles.append(needle)


## Presses a channel's ON button.
func toggle(channel: int) -> void:
	if _air == null:
		return
	_air.set_switch(channel, not _air.switches[channel])
	sound("radio_ctl_button", _panel.position, -6.0, randf_range(0.96, 1.04))


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0:
		strip = posmod(strip + step, STRIPS.size())
		sound("click", _panel.position, -20.0, 1.5)
		_describe()
	elif event.is_action_pressed(&"fire"):
		if strip == MASTER:
			Captions.say(self, "The master has no switch. Somebody decided that on purpose.")
		else:
			toggle(strip)
			_describe()


func _describe() -> void:
	_pointer.position.x = STRIPS[strip]
	var title := "MASTER" if strip == MASTER else RadioAir.NAMES[strip]
	var keys := "[A] [D]  Channel   [W] [S]  Fader"
	if strip != MASTER:
		keys += "   [Space]  " + ("Switch off" if _air != null and _air.switches[strip] else "Switch on")
	_station.say_hint(title + "      " + keys)


func _show() -> void:
	for i: int in STRIPS.size():
		var amount := _air.master if i == MASTER else _air.faders[i]
		_caps[i].position.y = SLOT_FROM + SLOT_LONG * amount
		if i != MASTER:
			var on := _air.switches[i]
			_lenses[i].set_surface_override_material(0, Blocks.material(ON_PAINT if on else OFF_PAINT))
			_letters[i].modulate = Color("#4a1408" if on else "#c8a898")
			_buttons[i].prompt = "%s: %s" % [RadioAir.NAMES[i], "on" if on else "off"]


func _process(delta: float) -> void:
	if _air == null:
		return
	if _station.in_use():
		var push := -_station.stick().y
		if absf(push) > 0.2:
			if strip == MASTER:
				_air.set_master(_air.master + push * FADE_SPEED * delta)
			else:
				_air.set_fader(strip, _air.faders[strip] + push * FADE_SPEED * delta)
	var eye := get_viewport().get_camera_3d()
	if eye == null or eye.global_position.distance_to(global_position) > NEAR:
		return
	delta = minf(delta, 0.05)
	for i: int in STRIPS.size():
		# A real needle is slow, and swings a little past.
		var goal := pow(_air.program_level() if i == MASTER else _air.level(i), 0.6)
		_speeds[i] += ((goal - _heights[i]) * 190.0 - _speeds[i] * 17.0) * delta
		_heights[i] = clampf(_heights[i] + _speeds[i] * delta, 0.0, 1.08)
		_needles[i].rotation.z = SWING * (1.0 - 2.0 * _heights[i])
