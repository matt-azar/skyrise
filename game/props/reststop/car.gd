class_name RestStopCar
extends Prop
## A two-door from about 1976, at the pump with nobody in it. Everything on the
## dashboard works. It needs gasoline before it will start.
##
## Its nose is at +Z and the driver sits on the +X side.

const PAINT := "#a8481c r0.22 m0.25"
const TRIM := "#cfd4d4 r0.2 m0.95"
const INSIDE := "#2f6664 r0.75"
const HINGE_Z := 0.78
const DOOR_LONG := 1.28
const SPLIT := Vector3(0.78, 0.0, 0.0)
const LAYER := 1 << 8 # So a camera can fail to see it.
const FILLER := Vector3(0.905, 0.72, -1.72)
const NEEDS := 0.12 # How full the tank must be to start.

var tank := 0.0
var running := false
var headlights := false
var wiping := false
var radio: RestStopRadio

var _doors: Array[Node3D] = []
var _door_handles: Array[Interactable] = []
var _open: Array[bool] = [false, false]
var _beams: Array[SpotLight3D] = []
var _lenses: Array[MeshInstance3D] = []
var _halos: Array[MeshInstance3D] = []
var _blades: Array[Node3D] = []
var _wipe := 0.0
var _engine: AudioStreamPlayer3D
var _key: Node3D
var _gauge: Node3D
var _dash: OmniLight3D
var _face: MeshInstance3D
var _needle: Node3D
var _tuner: PropStation
var _power: Interactable
var _glove: Node3D
var _glove_open := false
var _papers: RestStopPaper
var _flap: Node3D
var _mouth: Node3D
var _shake := 0.0


func _ready() -> void:
	remember()
	for side: float in [1.0, -1.0]:
		_make_door(side)
	_make_dash()
	_make_lights()
	_make_filler()
	for i: int in 2:
		var blade := pivot(Vector3(0.55 - i * 0.62, 0.925, 0.99))
		blade.rotation.x = -0.93
		box(Vector3(0.014, 0.42, 0.014), Vector3(0, 0.22, 0.01), "#141616 r0.5", blade)
		blade.rotation.z = 1.4
		_blades.append(blade)
	_engine = loop("loop_reststop_engine", Vector3(0, 0.6, 1.4), -11.0, 18.0)
	_paint_layer(self)
	_show()


func capture() -> Variant:
	return {"tank": tank, "lights": headlights, "dial": radio.dial, "radio": radio.on, "doors": _open}


func restore(state: Variant) -> void:
	tank = float(state.tank)
	headlights = bool(state.lights)
	radio.dial = float(state.dial)
	if state.radio:
		radio.switch(true)
	for i: int in 2:
		if state.doors[i]:
			_swing(i, true)
	_show()


func _paint_layer(root: Node) -> void:
	for node: Node in root.find_children("*", "VisualInstance3D", true, false):
		if not node is Light3D:
			(node as VisualInstance3D).layers = LAYER


## One of the two long doors, hinged at its front edge.
func _make_door(side: float) -> void:
	var door := pivot(Vector3(side * 0.9, 0, HINGE_Z))
	var middle := -DOOR_LONG / 2.0
	rounded(Vector3(0.07, 0.58, DOOR_LONG - 0.02), 0.02, Vector3(-side * 0.035, 0.56, middle), PAINT, door)
	rounded(Vector3(0.03, 0.48, DOOR_LONG - 0.12), 0.012, Vector3(-side * 0.085, 0.57, middle), INSIDE, door)
	rounded(Vector3(0.06, 0.05, 0.42), 0.02, Vector3(-side * 0.12, 0.62, middle), INSIDE, door)
	box(Vector3(0.012, 0.02, DOOR_LONG - 0.02), Vector3(side * 0.004, 0.46, middle), TRIM, door)
	rounded(Vector3(0.02, 0.025, 0.14), 0.008, Vector3(side * 0.012, 0.74, -DOOR_LONG + 0.18), TRIM, door)
	# Glass in a thin frame, leaning in a little.
	var pane := part(Shapes.prism(PackedVector2Array([Vector2(0.02, 0), Vector2(1.24, 0), Vector2(1.1, 0.40), Vector2(0.50, 0.40)]), 0.008, Blocks.material("#9cc0c0 r0.03 a0.14")), Vector3(-side * 0.05, 0.86, 0), door)
	pane.rotation = Vector3(0, PI / 2.0, 0)
	pane.rotation.z = 0.0
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tube([Vector3(-side * 0.05, 0.86, -0.02), Vector3(-side * 0.09, 1.265, -0.50), Vector3(-side * 0.09, 1.265, -1.1), Vector3(-side * 0.05, 0.86, -1.24)], 0.012, TRIM, door)
	var which := _doors.size()
	_doors.append(door)
	_door_handles.append(handle("Open the car door", Vector3(0.16, 1.0, DOOR_LONG), Vector3(-side * 0.04, 0.8, middle), func(_player: Player) -> void:
		_swing(which), door))
	handle("Sit in the car", Vector3(0.5, 0.5, 0.7), Vector3(side * 0.42, 0.6, -0.05), func(player: Player) -> void:
		_seat(side).use(player)).name = "GetIn%d" % which


func _seat(side: float) -> Seat:
	return get_node(^"Seat1" if side > 0.0 else ^"Seat2") as Seat


func _swing(which: int, instant := false) -> void:
	_open[which] = not _open[which]
	var turn := (-1.05 if which == 0 else 1.05) if _open[which] else 0.0
	_door_handles[which].prompt = "Close the car door" if _open[which] else "Open the car door"
	if instant:
		_doors[which].rotation.y = turn
		return
	var id := "reststop_car_open" if _open[which] else "reststop_car_shut"
	sound(id, _doors[which].position + Vector3.UP * 0.7, -5.0)
	RestStop.of(self).heard.emit(id)
	create_tween().tween_property(_doors[which], "rotation:y", turn, 0.55).set_trans(Tween.TRANS_SINE)
	_show_dash()


func _make_dash() -> void:
	var wheel := pivot(Vector3(0.42, 0.80, 0.47))
	wheel.rotation.x = -1.05
	var rim := TorusMesh.new()
	rim.inner_radius = 0.172
	rim.outer_radius = 0.196
	rim.rings = 32
	rim.ring_segments = 8
	rim.material = Blocks.material("#e4e0d2 r0.35")
	part(rim, Vector3.ZERO, wheel)
	for angle: float in [0.0, PI]:
		box(Vector3(0.17, 0.01, 0.03), Vector3(cos(angle) * 0.09, -0.01, 0.02), TRIM, wheel)
	cylinder(0.05, 0.03, Vector3(0, 0, 0), INSIDE, wheel)
	handle("Sound the horn", Vector3(0.13, 0.08, 0.13), Vector3.ZERO, func(_player: Player) -> void:
		sound("reststop_horn", Vector3(0, 0.6, 2.3), 0.0)
		RestStop.of(self).heard.emit("reststop_horn"), wheel)
	# Dials behind the wheel.
	var cluster := pivot(Vector3(0.42, 0.815, 0.735))
	cluster.rotation = Vector3(0.18, PI, 0)
	box(Vector3(0.36, 0.1, 0.01), Vector3.ZERO, "#0a0d0e r0.3", cluster)
	words("0  20  40  60  72", 0.018, Vector3(0.05, 0.012, 0.007), Color(0.45, 0.95, 0.9), "sign_light", cluster)
	words("E      F", 0.018, Vector3(-0.12, -0.02, 0.007), Color(0.45, 0.95, 0.9), "sign_light", cluster)
	_gauge = pivot(Vector3(-0.12, -0.034, 0.008), cluster)
	box(Vector3(0.002, 0.036, 0.001), Vector3(0, 0.018, 0), "#ff6a28 g2", _gauge)
	_key = pivot(Vector3(0.245, 0.735, 0.70))
	box(Vector3(0.006, 0.03, 0.03), Vector3(0, 0, -0.02), "#c8b070 r0.3 m1", _key)
	box(Vector3(0.002, 0.05, 0.02), Vector3(0, -0.04, -0.03), "#12807e r0.4", _key)
	handle("Turn the key", Vector3(0.08, 0.12, 0.09), Vector3(0.245, 0.73, 0.67), func(_player: Player) -> void: turn_key())
	var knobs: Array[Array] = [["Headlights", 0.70, func() -> void: switch_lights()], ["Wipers", 0.62, func() -> void: switch_wipers()]]
	for entry: Array in knobs:
		var at := Vector3(entry[1], 0.72, 0.70)
		cylinder(0.014, 0.03, at, TRIM).rotation.x = PI / 2.0
		handle(entry[0], Vector3(0.07, 0.09, 0.09), at + Vector3(0, 0, -0.02), func(_player: Player) -> void:
			sound("reststop_toggle", at, -10.0)
			(entry[2] as Callable).call())
	# The radio.
	radio = RestStopRadio.new()
	radio.name = "Radio"
	radio.position = Vector3(0, 0.74, 0.7)
	add_child(radio)
	var set_ := pivot(Vector3(0.03, 0.745, 0.712))
	set_.rotation = Vector3(0.12, PI, 0)
	box(Vector3(0.24, 0.075, 0.012), Vector3.ZERO, "#1a1d1e r0.35 m0.4", set_)
	_face = box(Vector3(0.165, 0.032, 0.004), Vector3(0, 0.012, 0.006), "#e8a850 r0.6", set_)
	words("54   70   90   110   140   160", 0.0085, Vector3(0, 0.019, 0.0085), Color(0.12, 0.06, 0.02), "sign", set_)
	_needle = pivot(Vector3(0, 0.008, 0.009), set_)
	box(Vector3(0.0016, 0.024, 0.0006), Vector3.ZERO, "#d02010 r0.5", _needle)
	for x: float in [-0.103, 0.103]:
		cylinder(0.013, 0.022, Vector3(x, 0.0, 0.014), TRIM, set_).rotation.x = PI / 2.0
	for i: int in 5:
		box(Vector3(0.026, 0.012, 0.012), Vector3((i - 2) * 0.032, -0.022, 0.008), "#dcd8cc r0.5", set_)
	_tuner = station("Tune the radio", "[A] [D]  Tune      [Esc]  Lean back", Vector3(0.2, 0.09, 0.06), Vector3(0.03, 0.745, 0.69), Vector3(0.10, 0.93, 0.30), Vector3(0.03, 0.745, 0.71))
	_tuner.field_of_view = 48.0
	_tuner.began.connect(func() -> void:
		if not radio.on:
			_radio_on(true))
	_power = handle("Turn on the radio", Vector3(0.05, 0.06, 0.07), Vector3(0.15, 0.735, 0.685), func(_player: Player) -> void: _radio_on(not radio.on))
	# The glove box, on the passenger's side.
	_glove = pivot(Vector3(-0.42, 0.64, 0.715))
	rounded(Vector3(0.36, 0.15, 0.014), 0.006, Vector3(0, 0.075, 0), INSIDE, _glove)
	box(Vector3(0.03, 0.012, 0.012), Vector3(0, 0.13, -0.01), TRIM, _glove)
	handle("Open the glove box", Vector3(0.36, 0.15, 0.04), Vector3(0, 0.075, -0.01), func(_player: Player) -> void:
		_glove_open = not _glove_open
		sound("reststop_toggle", _glove.position, -8.0, 0.8)
		create_tween().tween_property(_glove, "rotation:x", -1.45 if _glove_open else 0.0, 0.3)
		_papers.enabled = _glove_open, _glove)
	_papers = RestStopPaper.new()
	_papers.text = "reststop/registration"
	_papers.position = Vector3(-0.42, 0.70, 0.76)
	_papers.rotation.y = PI
	add_child(_papers)
	_papers.enabled = false
	_dash = lamp(Vector3(0.2, 0.9, 0.45), Color("8ff0e4"), 0.35, 1.2)


func _radio_on(now: bool) -> void:
	sound("reststop_toggle", radio.position, -10.0, 1.3)
	radio.switch(now)
	_show()


func _make_lights() -> void:
	for x: float in [-0.66, 0.66]:
		var lens := cylinder(0.085, 0.02, Vector3(x, 0.62, 2.425), "#dfe8e8 r0.1")
		lens.rotation.x = PI / 2.0
		_lenses.append(lens)
		_halos.append(RestStop.add_halo(self, Vector3(x, 0.62, 2.5), 1.3, Color(1.0, 0.9, 0.65, 0.6)))
		var beam := SpotLight3D.new()
		beam.position = Vector3(x, 0.62, 2.46)
		beam.rotation = Vector3(-0.05, PI, 0)
		beam.spot_range = 15.0
		beam.spot_angle = 26.0
		beam.light_color = Color("ffe6b0")
		beam.light_energy = 5.0
		beam.light_bake_mode = Light3D.BAKE_DISABLED
		add_child(beam)
		_beams.append(beam)


func _make_filler() -> void:
	_flap = pivot(FILLER + Vector3(0.004, 0, 0.075))
	rounded(Vector3(0.01, 0.15, 0.15), 0.004, Vector3(0, 0, -0.075), PAINT, _flap)
	_mouth = pivot(FILLER)
	_mouth.rotation.y = PI / 2.0
	_mouth.set_meta(&"car", self)
	cylinder(0.03, 0.02, Vector3(0, 0, -0.012), "#15181a r0.5", _mouth).rotation.x = PI / 2.0
	var spot := handle("Open the fuel door", Vector3(0.22, 0.36, 0.36), FILLER + Vector3(0.1, 0.05, 0), _use_filler)
	spot.name = "Filler"


func _use_filler(player: Player) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"reststop_pump"):
		var pump := node as RestStopPump
		if pump.get(&"_in") == _mouth:
			pump.pull(player)
			return
		if Hands.carried(self) != null and pump.get(&"_nozzle") == Hands.carried(self):
			create_tween().tween_property(_flap, "rotation:y", 1.7, 0.25)
			Hands.of(player).give()
			pump.fill(_mouth)
			_mouth.process_mode = Node.PROCESS_MODE_INHERIT
			return
	var open := _flap.rotation.y < 0.5
	sound("reststop_toggle", FILLER, -8.0, 0.8)
	create_tween().tween_property(_flap, "rotation:y", 1.7 if open else 0.0, 0.25)
	if open:
		Captions.say(self, "It smells empty.")


func take_fuel(share: float) -> void:
	tank = minf(tank + share, 1.0)
	_show_dash()


func turn_key() -> void:
	if running:
		running = false
		_engine.stop()
		sound("reststop_engine_stop", Vector3(0, 0.6, 1.4), -8.0)
		_show()
		return
	var turned := create_tween()
	turned.tween_property(_key, "rotation:z", 0.7, 0.12)
	turned.tween_interval(1.2)
	turned.tween_property(_key, "rotation:z", 0.0, 0.15)
	_shake = 1.3
	if tank < NEEDS:
		sound("reststop_crank", Vector3(0, 0.6, 1.4), -5.0)
		RestStop.of(self).heard.emit("reststop_crank")
		Captions.say(self, "It tries. The needle is on E.")
		return
	sound("reststop_start", Vector3(0, 0.6, 1.4), -5.0)
	running = true
	_engine.play()
	_show()
	fact("reststop_engine")
	Captions.say(self, "It runs. It is already where it was going.")


func switch_lights() -> void:
	headlights = not headlights
	_show()


func switch_wipers() -> void:
	wiping = not wiping


func _show() -> void:
	for i: int in 2:
		_beams[i].visible = headlights
		_halos[i].visible = headlights
		_lenses[i].material_override = Blocks.material("#fff0c8 g4 r0.2") if headlights else null
	RestStop.of(self).light("headlights", headlights)
	_power.prompt = "Turn off the radio" if radio.on else "Turn on the radio"
	_face.material_override = Blocks.material("#ffb050 g1.3") if radio.on else null
	_show_dash()


func _show_dash() -> void:
	_dash.visible = headlights or running or radio.on or _open.has(true)
	_gauge.rotation.z = lerpf(0.9, -0.9, tank)


func _process(delta: float) -> void:
	if _tuner.in_use():
		radio.dial = clampf(radio.dial + _tuner.stick().x * delta * 9.0, RestStopRadio.LOW, RestStopRadio.HIGH)
	_needle.position.x = remap(radio.dial, RestStopRadio.LOW, RestStopRadio.HIGH, -0.076, 0.076)
	if wiping or _wipe > 0.0:
		var before := _wipe
		_wipe += delta * 0.75
		if before < 0.5 and _wipe >= 0.5:
			sound("reststop_wiper", Vector3(0, 0.95, 0.9), -14.0, 0.92)
		if _wipe >= 1.0:
			sound("reststop_wiper", Vector3(0, 0.95, 0.9), -14.0)
			_wipe = _wipe - 1.0 if wiping else 0.0
		for blade: Node3D in _blades:
			blade.rotation.z = lerpf(1.4, -0.35, 0.5 - 0.5 * cos(_wipe * TAU))
	if _shake > 0.0:
		_shake -= delta
	if running or _shake > 0.0: # The gauges tremble.
		_gauge.rotation.z = lerpf(0.9, -0.9, tank) + sin(Time.get_ticks_msec() * 0.05) * 0.02
