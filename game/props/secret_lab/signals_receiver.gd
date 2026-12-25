class_name LabSignalsReceiver
extends Prop
## The receiver. A panorama of everything the antenna picks up, a bracket for the part
## that is let through, and what comes through on a tube, on paper and in the loudspeaker.

const GROUP := &"lab_signals_receiver"
const POINTS := 96
const SPAN := 9.0 # Megacycles across the panorama
const PAPER_STEP := 0.08
const CORD := 4.2

var desk: PropStation
var worn := false

var _net: LabSignals
var _pano: ShaderMaterial
var _wave: ShaderMaterial
var _paper: ShaderMaterial
var _pano_line := PackedFloat32Array()
var _wave_line := PackedFloat32Array()
var _paper_line := PackedFloat32Array()
var _slide := 0.0
var _tick := 0.0
var _frame := 0.0
var _knob: Node3D
var _band_knob: Node3D
var _volume_knob: Node3D
var _switch: Node3D
var _figures: Label3D
var _needle: Node3D
var _pen: Node3D
var _heard: MeshInstance3D
var _record: MeshInstance3D
var _phones: Node3D
var _phones_handle: Interactable
var _hiss: AudioStreamPlayer3D
var _message: AudioStreamPlayer3D
var _playing := ""
var _swing := 0.0
var _last_index := 0


func _ready() -> void:
	add_to_group(GROUP)
	for line: PackedFloat32Array in [_pano_line, _wave_line, _paper_line]:
		line.resize(POINTS)
	_pano_line.resize(POINTS)
	_wave_line.resize(POINTS)
	_paper_line.resize(POINTS)
	_wave_line.fill(0.5)
	_paper_line.fill(0.2)
	var upright := LabSignalsKit.plane(self, LabSignalsKit.UPRIGHT)
	var slope := LabSignalsKit.plane(self, LabSignalsKit.SLOPE)
	part(LabSignalsKit.panel("receiver_upright"), Vector3.ZERO, upright)
	part(LabSignalsKit.panel("receiver_slope"), Vector3.ZERO, slope)
	_pano = LabSignalsKit.screen(self, Vector2(0.58, 0.28), Vector3(-0.42, 0.005, 0.004), upright, {&"squares": Vector2(9, 5), &"trace": _pano_line})
	_wave = LabSignalsKit.screen(self, Vector2(0.38, 0.28), Vector3(0.17, 0.005, 0.004), upright, {&"squares": Vector2(8, 6), &"trace": _wave_line})
	_paper = LabSignalsKit.screen(self, Vector2(0.44, 0.26), Vector3(-0.5, 0.0, 0.004), slope, {&"squares": Vector2(12, 6), &"trace": _paper_line, &"paper": true})
	part(LabSignalsKit.panel("meter"), Vector3(0.565, 0.075, 0.003), upright)
	_needle = pivot(Vector3(0.565, 0.02, 0.008), upright)
	box(Vector3(0.0025, 0.105, 0.0015), Vector3(0, 0.0525, 0), "#8f1f5c r0.5", _needle)
	_heard = ball(0.017, Vector3(0.565, -0.13, 0.002), LabSignalsKit.DARK, upright)
	_pen = pivot(Vector3(-0.284, -0.13, 0.012), slope)
	box(Vector3(0.012, 0.012, 0.01), Vector3.ZERO, "#1c1a18 r0.4", _pen)
	tube([Vector3(0, 0, 0), Vector3(-0.004, 0.0, 0.004)], 0.0022, "#b9bcbd r0.3 m0.85", _pen)
	box(Vector3(0.004, 0.27, 0.004), Vector3(-0.278, 0, 0.012), "#b9bcbd r0.3 m0.85", slope)
	_figures = LabSignalsKit.digits(self, "", 0.046, Vector3(0, 0.153, 0.004), slope)
	_knob = LabSignalsKit.knob(self, Vector3(0, -0.05, 0.003), 0.072, slope)
	_band_knob = LabSignalsKit.knob(self, Vector3(0.39, -0.005, 0.003), 0.04, slope)
	_volume_knob = LabSignalsKit.knob(self, Vector3(0.655, 0.07, 0.003), 0.023, slope)
	_switch = pivot(Vector3(0.655, -0.075, 0.004), slope)
	lathe([Vector2(0.0045, 0), Vector2(0.0065, 0.03), Vector2(0.005, 0.034), Vector2(0, 0.035)], Vector3.ZERO, "#b9bcbd r0.25 m0.9", _switch).rotation.x = PI / 2.0
	cylinder(0.012, 0.006, Vector3(0.655, -0.075, 0.003), "#7f8486 r0.4 m0.8", slope).rotation.x = PI / 2.0
	_record = LabSignalsKit.button(self, Vector3(0.418, -0.195, 0.002), 0.012, "#5a1a3c r0.35", slope)

	desk = station("Tune the receiver", "[A] [D]  Tune     [W] [S]  Bandwidth     [Space]  Tape it     [Q]  Go to the antenna",
			Vector3(1.2, 0.8, 0.1), Vector3(-0.15, 1.18, 0.1), Vector3(0.0, 1.62, 0.78), Vector3(0.0, 1.14, -0.12))
	desk.field_of_view = 66.0
	desk.pressed.connect(_on_pressed)
	var loud := handle("Turn the loudspeaker off", Vector3(0.07, 0.09, 0.09), Vector3(0.655, -0.075, 0.12), func(_player: Player) -> void:
		_net.speaker_on = not _net.speaker_on
		sound("lab_signals_switch", Vector3(0.65, 0.95, 0), -4.0)
		_show(), slope)
	loud.name = "Loudspeaker"
	var turn := handle("Turn the volume up", Vector3(0.08, 0.08, 0.09), Vector3(0.655, 0.07, 0.12), func(_player: Player) -> void:
		_net.volume = fposmod(_net.volume + 0.3, 1.2)
		if _net.volume < 0.05:
			_net.volume = 0.1
		sound("lab_signals_detent", Vector3(0.65, 1.05, 0), -6.0)
		_show(), slope)
	turn.name = "Volume"
	_build_phones()
	_hiss = loop("loop_lab_signals_sky", Vector3(0.65, 1.0, 0.1), -60.0, 9.0)
	_message = loop("loop_lab_signals_count", Vector3(0.65, 1.0, 0.1), -60.0, 9.0)
	set_process(false)
	FloorManager.when_complete(_connect)


## Headphones on the desk, on a cord that is a little longer than it looks.
func _build_phones() -> void:
	_phones = pivot(Vector3(0.62, 0.785, 0.26))
	_phones.rotation = Vector3(0, 0.5, 0)
	var band: Array[Vector3] = []
	for i: int in 15:
		var turn := PI * i / 14.0
		band.append(Vector3(cos(turn) * 0.08, 0.02, -sin(turn) * 0.095))
	tube(band, 0.006, "#5a3c26 r0.7", _phones)
	for side: float in [-1.0, 1.0]:
		var cup := pivot(Vector3(side * 0.08, 0.022, 0.012), _phones)
		cup.rotation.z = -side * PI / 2.0
		lathe([Vector2(0.034, -0.02), Vector2(0.039, -0.012), Vector2(0.036, 0.004), Vector2(0.026, 0.016), Vector2(0, 0.018)], Vector3.ZERO, "#1c1a18 r0.35", cup)
		cylinder(0.033, 0.012, Vector3(0, -0.02, 0), "#2b211b r0.95", cup)
	var cord := Office80Weld.rounded(PackedVector3Array([Vector3(-0.08, 0.012, 0.05), Vector3(-0.07, 0.004, 0.13), Vector3(0.07, 0.004, 0.15), Vector3(0.16, 0.004, 0.05), Vector3(0.1, 0.004, -0.06), Vector3(0.02, 0.004, -0.17), Vector3(0.02, 0.05, -0.2)]), 0.07)
	var round_cord: Array[Vector3] = []
	round_cord.assign(cord)
	tube(round_cord, 0.003, "#1a1a1b r0.9", _phones)
	_phones_handle = handle("Put on the headphones", Vector3(0.24, 0.1, 0.24), Vector3(0.62, 0.82, 0.28), func(_player: Player) -> void: wear(not worn))
	_phones_handle.name = "Headphones"


func _connect() -> void:
	_net = LabSignals.of(self)
	if _net == null:
		return
	_net.changed.connect(_on_changed)
	_net.answered.connect(func(_id: String, _pattern: String) -> void: _paper_line.fill(0.2))
	_net.listen()
	_show()
	_figures.text = "%.3f" % _net.frequency
	set_process(true)


func _on_changed(what: StringName) -> void:
	if what in [&"band", &"speaker", &"taping"]:
		_show()
	elif what == &"step" and _net.is_near() and _volume() > 0.0 and _net.hearing.get("live", false):
		Sounds.play(self, "lab_signals_step", Vector3(0.65, 1.0, 0.1), linear_to_db(maxf(_net.clarity, 0.05) * _volume()) - 2.0, randf_range(0.95, 1.04))


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"forward"):
		_turn_band(1)
	elif event.is_action_pressed(&"back"):
		_turn_band(-1)
	elif event.is_action_pressed(&"fire"):
		record()
	elif event.is_action_pressed(&"extra"):
		var player := desk.player
		for node: Node in get_parent().get_children():
			var antenna := node as LabSignalsAntenna
			if antenna != null:
				desk.leave()
				(antenna.get_node(^"Station") as PropStation).use(player)


## Tuned in to a source, for a picture.
func show_off(id: String) -> void:
	_net.show_source(id, true)
	for i: int in POINTS:
		_paper_line[i] = 0.14 + randf() * 0.04 + (0.62 * _net.pulse(_net.clock - (POINTS - i) * PAPER_STEP) if i > 30 else 0.0)


## Narrower for a step up, wider for a step down.
func _turn_band(step: int) -> void:
	_net.set_band(_net.band + step)
	sound("lab_signals_detent", Vector3(0.39, 1, 0), -4.0)


func record() -> void:
	if _net.start_tape():
		LabSignalsKit.push(_record, 0.004)
		sound("lab_signals_button", Vector3(0.4, 0.85, 0.05), -4.0)
		if desk.in_use():
			desk.say_hint("Recording. Do not turn the dials.")
			await get_tree().create_timer(LabSignals.TAPING + 0.1, false).timeout
			if desk.in_use():
				desk.say_hint("Recorded. Take the reel from the recorder on the right.")


func wear(now: bool) -> void:
	if worn == now:
		return
	worn = now
	_phones.visible = not worn
	_phones_handle.prompt = "Take off the headphones" if worn else "Put on the headphones"
	if is_inside_tree():
		sound("lab_signals_phones", Vector3(0.6, 0.85, 0.3), -10.0)
	var bus := AudioServer.get_bus_index(Sounds.ROOM_BUS)
	AudioServer.set_bus_volume_db(bus, -16.0 if worn else 0.0)
	for speaker: AudioStreamPlayer3D in [_hiss, _message]:
		speaker.bus = &"Master" if worn else Sounds.ROOM_BUS


func _exit_tree() -> void:
	wear(false)


func _volume() -> float:
	return maxf(_net.volume, 0.9) if worn else (_net.volume if _net.speaker_on else 0.0)


func _show() -> void:
	_band_knob.rotation.z = deg_to_rad(120.0 - 48.0 * _net.band)
	_volume_knob.rotation.z = deg_to_rad(135.0 - 270.0 * clampf(_net.volume, 0.0, 1.0))
	_switch.rotation.x = -0.45 if _net.speaker_on else 0.45
	(get_node(^".").find_child("Loudspeaker", true, false) as Interactable).prompt = "Turn the loudspeaker off" if _net.speaker_on else "Turn the loudspeaker on"
	(get_node(^".").find_child("Volume", true, false) as Interactable).prompt = "Volume: %d" % roundi(_net.volume * 10.0)
	LabSignalsKit.paint(_record, "#ff3f8f g2" if _net.taping > 0.0 else "#5a1a3c r0.35")


func _process(delta: float) -> void:
	if not _net.is_near():
		if _hiss.playing:
			_hiss.stop()
			_message.stop()
			_playing = ""
		return
	if worn and _net._player.global_position.distance_to(global_position) > CORD:
		wear(false)
		Captions.say(self, "The headphone cord does not reach this far.")
	var stick := desk.stick().x
	if stick != 0.0:
		var speed := maxf(LabSignals.BANDS[_net.band] * 1.7, 130.0) / 1000.0 # The narrower, the finer.
		if Input.is_action_pressed(&"sprint"):
			speed *= 0.3
		_net.tune(stick * speed * delta)
	_knob.rotation.z = -_net.frequency * 1.9
	_figures.text = "%.3f" % _net.frequency
	_sound_out()
	_swing = lerpf(_swing, clampf(_net.clarity * (0.55 + 0.4 * _net.pulse(_net.clock)) + 0.05 + randf() * 0.03, 0.0, 1.0), 1.0 - exp(-14.0 * delta))
	_needle.rotation.z = deg_to_rad(50.0 - 100.0 * _swing)
	_tick += delta
	_slide += delta * 0.9
	while _tick >= PAPER_STEP:
		_tick -= PAPER_STEP
		_paper_line.remove_at(0)
		_paper_line.append(clampf(0.14 + randf() * 0.1 * (1.2 - _net.clarity) + 0.62 * _net.clarity * _net.pulse(_net.clock), 0.03, 0.96))
	_pen.position.y = lerpf(_pen.position.y, (_paper_line[-1] - 0.5) * 0.26, 0.5)
	_frame += delta
	if _frame > 0.045:
		_frame = 0.0
		_draw_lines()


func _draw_lines() -> void:
	var half := LabSignals.BANDS[_net.band] / 2000.0 / SPAN
	for i: int in POINTS:
		var at := _net.frequency + (i / float(POINTS - 1) - 0.5) * SPAN
		var level := 0.12 + randf() * 0.07
		for one: Dictionary in _net.sources():
			var off := (at - float(one.frequency)) / 0.16
			level += _net.beam(one) * 0.72 * exp(-off * off) * (0.82 + randf() * 0.18)
		_pano_line[i] = clampf(level, 0.02, 0.97)
	var noise := 0.36 * (1.0 - _net.clarity) + 0.02
	for i: int in POINTS:
		var bit := _net.pulse(_net.clock - (1.0 - i / float(POINTS)) * 0.75)
		_wave_line[i] = clampf(0.36 + bit * _net.clarity * 0.42 + randf_range(-noise, noise), 0.03, 0.97)
	_pano.set_shader_parameter(&"trace", _pano_line)
	_pano.set_shader_parameter(&"bracket", maxf(half, 0.006))
	_wave.set_shader_parameter(&"trace", _wave_line)
	_paper.set_shader_parameter(&"trace", _paper_line)
	_paper.set_shader_parameter(&"slide", _slide)
	LabSignalsKit.paint(_heard, "#7dffa0 g2" if _net.clarity > 0.5 else "#ffb347 g1.4" if _net.presence > 0.12 else LabSignalsKit.DARK)


func _sound_out() -> void:
	var loud := _volume() * (1.0 if desk.in_use() or worn or _net.hearing.get("live", false) else 0.45)
	if not _hiss.playing:
		_hiss.play()
	var wide := sqrt(LabSignals.BANDS[_net.band] / 1000.0)
	_hiss.volume_db = linear_to_db(maxf(loud * (0.1 + 0.32 * wide) * (1.0 - 0.75 * _net.clarity), 0.0001)) - 6.0
	_hiss.pitch_scale = 0.72 + 0.4 * wide
	var id: String = _net.hearing.get("id", "")
	if _net.hearing.get("live", false):
		id = ""
	if id != _playing:
		_playing = id
		_message.stop()
		if not id.is_empty():
			_message.stream = Sounds.stream("loop_lab_signals_" + id)
			_message.play(fmod(_net.clock, _message.stream.get_length()))
	if not id.is_empty():
		_message.volume_db = linear_to_db(maxf(loud * (0.06 * _net.presence + 0.9 * _net.clarity), 0.0001)) - 3.0
