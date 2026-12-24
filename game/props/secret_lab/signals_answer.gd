class_name LabSignalsAnswer
extends Prop
## The panel that answers: forty lamps, each a tone, played from left to right and sent
## wherever the antenna points. What comes back plays on the same lamps.

const PITCHES: Array[float] = [2.0, 1.6818, 1.4983, 1.2599, 1.0]
const FIRST := Vector2(-0.4385, 0.142)
const STEP := Vector2(0.078, 0.069)
const BEAT := 0.24
const OFF := Color(0.16, 0.12, 0.07)
const LIT := Color(1.9, 1.25, 0.5)
const PLAYED := Color(3.0, 2.6, 1.7)
const FOREIGN := Color(1.3, 1.1, 2.4) # What comes back is not quite the color of a lamp.

var _net: LabSignals
var _station: PropStation
var _lamps: MultiMesh
var _frame: Node3D
var _spot := Vector2i(0, 4)
var _buttons: Dictionary[String, MeshInstance3D] = {}
var _on_air: MeshInstance3D
var _counts: Array[Label3D] = []
var _shown := "" # What the lamps show while something plays, or "" for the player's own
var _beat := -1
var _tone_color := PLAYED
var _playing := 0


func _ready() -> void:
	var upright := LabSignalsKit.plane(self, LabSignalsKit.UPRIGHT)
	var slope := LabSignalsKit.plane(self, LabSignalsKit.SLOPE)
	part(LabSignalsKit.panel("answer_upright"), Vector3.ZERO, upright)
	part(LabSignalsKit.panel("answer_slope"), Vector3.ZERO, slope)
	_lamps = MultiMesh.new()
	_lamps.transform_format = MultiMesh.TRANSFORM_3D
	_lamps.use_colors = true
	var cap := StandardMaterial3D.new()
	cap.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cap.vertex_color_use_as_albedo = true
	_lamps.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.021, 0), Vector2(0.021, 0.005), Vector2(0.017, 0.012), Vector2(0.008, 0.016), Vector2(0, 0.017)]), cap, 14)
	_lamps.instance_count = LabSignals.COLUMNS * LabSignals.ROWS
	for i: int in _lamps.instance_count:
		var at := _place(Vector2i(i % LabSignals.COLUMNS, i / LabSignals.COLUMNS))
		_lamps.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(at.x, at.y, 0.003)))
		_lamps.set_instance_color(i, OFF)
	var many := MultiMeshInstance3D.new()
	many.multimesh = _lamps
	slope.add_child(many)
	_buttons["hear"] = LabSignalsKit.button(self, Vector3(0.29, 0.13, 0.002), 0.03, "#8d8b80 r0.4", slope)
	_buttons["clear"] = LabSignalsKit.button(self, Vector3(0.48, 0.13, 0.002), 0.03, "#8d8b80 r0.4", slope)
	_buttons["send"] = LabSignalsKit.button(self, Vector3(0.385, -0.055, 0.002), 0.062, "#a81f6b r0.35", slope)
	_frame = pivot(Vector3.ZERO, slope)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.003, 0.063, 0.004), Vector3(side * 0.03, 0, 0), "#ffb347 g2", _frame)
		box(Vector3(0.063, 0.003, 0.004), Vector3(0, side * 0.03, 0), "#ffb347 g2", _frame)
	_frame.visible = false
	# The on-air sign and a loudspeaker's grille
	rounded(Vector3(0.36, 0.12, 0.03), 0.01, Vector3(-0.36, 0.08, 0.012), "#1c1a18 r0.4", upright)
	_on_air = box(Vector3(0.32, 0.085, 0.006), Vector3(-0.36, 0.08, 0.028), "#4a3412 r0.3", upright)
	words("TRANSMITTING", 0.034, Vector3(-0.36, 0.08, 0.032), Color("1c1a18"), "sign", upright)
	for i: int in 7:
		box(Vector3(0.3, 0.006, 0.008), Vector3(-0.36, -0.045 - i * 0.018, 0.004), "#2b2c2b r0.7", upright)
	for x: float in [0.13, 0.4]:
		_counts.append(LabSignalsKit.digits(self, "", 0.055, Vector3(x, 0.092, 0.003), upright))
	_station = station("Write an answer", "[W] [A] [S] [D]  Move     [Space]  Press     Send with the big button",
			Vector3(1.1, 0.8, 0.1), Vector3(0, 1.18, 0.1), Vector3(0, 1.62, 0.66), Vector3(0, 1.13, -0.14))
	_station.field_of_view = 62.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_frame.visible = true
		_move(Vector2i.ZERO))
	_station.finished.connect(func() -> void: _frame.visible = false)
	FloorManager.when_complete(_connect)


func _place(spot: Vector2i) -> Vector2:
	return FIRST + Vector2(spot.x * STEP.x, -spot.y * STEP.y)


func _connect() -> void:
	_net = LabSignals.of(self)
	if _net == null:
		return
	_net.changed.connect(func(what: StringName) -> void:
		if what in [&"pattern", &"sent", &"answered"]:
			_show())
	_net.answered.connect(_on_answered)
	_show()


func _on_pressed(event: InputEvent) -> void:
	for step: Array in [[&"left", Vector2i.LEFT], [&"right", Vector2i.RIGHT], [&"forward", Vector2i.UP], [&"back", Vector2i.DOWN]]:
		if event.is_action_pressed(step[0]):
			_move(step[1])
			return
	if event.is_action_pressed(&"fire"):
		press_here()


## Some lamps lit, for a picture.
func show_off() -> void:
	_net.pattern = "0000000100000100000100000100010010001001".rpad(40, "0")
	_show()


## Past the eighth lamp are the three buttons: hear and clear side by side, send below.
func _move(step: Vector2i) -> void:
	var last := LabSignals.COLUMNS
	if step.y != 0 and _spot.x >= last:
		_spot = Vector2i(last, 4) if step.y > 0 else Vector2i(last, 0)
	elif step.x < 0 and _spot == Vector2i(last, 4):
		_spot = Vector2i(last - 1, 3)
	else:
		_spot = (_spot + step).clamp(Vector2i.ZERO, Vector2i(last + (1 if _spot.y < 2 else 0), LabSignals.ROWS - 1))
		if _spot.x >= last:
			_spot.y = 0 if _spot.y < 2 else 4
	var at := _place(_spot)
	_frame.scale = Vector3.ONE
	match button_here():
		"hear":
			at = Vector2(0.29, 0.13)
			_frame.scale = Vector3.ONE * 1.25
		"clear":
			at = Vector2(0.48, 0.13)
			_frame.scale = Vector3.ONE * 1.25
		"send":
			at = Vector2(0.385, -0.055)
			_frame.scale = Vector3.ONE * 2.3
	_frame.position = Vector3(at.x, at.y, 0.012)
	if step != Vector2i.ZERO:
		sound("lab_signals_detent", Vector3(at.x, 1.0, 0), -14.0, 1.4)


func button_here() -> String:
	if _spot.x < LabSignals.COLUMNS:
		return ""
	return "send" if _spot.y >= 2 else "hear" if _spot.x == LabSignals.COLUMNS else "clear"


## Presses whatever the frame is on.
func press_here() -> void:
	var name_here := button_here()
	if name_here.is_empty():
		if _playing > 0 and not _shown.is_empty():
			return
		if _net.toggle(_spot.x, _spot.y):
			_tone(_spot.y, 1.0)
		else:
			sound("lab_signals_detent", Vector3(0, 1, 0), -6.0)
		return
	LabSignalsKit.push(_buttons[name_here], 0.008)
	sound("lab_signals_button", Vector3(0.38, 1, 0), -4.0)
	match name_here:
		"hear":
			play(_net.pattern, 1.0, PLAYED)
		"clear":
			_net.clear_pattern()
		"send":
			if _net.send():
				play(_net.pattern, 1.0, PLAYED)
				_station.say_hint("Sent. Now wait.")
			elif not _net.waiting.is_empty():
				_station.say_hint("The last one is still on its way.")


func _tone(row: int, pitch: float, loud := -7.0) -> void:
	sound("lab_signals_tone", Vector3(-0.36, 1.3, -0.2), loud, PITCHES[row] * pitch)


## Plays forty lamps, a column at a time.
func play(pattern: String, pitch: float, color: Color) -> void:
	_playing += 1
	var ticket := _playing
	_shown = pattern
	_tone_color = color
	for column: int in LabSignals.COLUMNS:
		_beat = column
		_show()
		for row: int in LabSignals.ROWS:
			if pattern[row * LabSignals.COLUMNS + column] == "1":
				_tone(row, pitch)
		await get_tree().create_timer(BEAT, false).timeout
		if ticket != _playing:
			return
	_beat = -1
	_show()
	await get_tree().create_timer(1.6, false).timeout
	if ticket == _playing:
		_shown = ""
		_playing = 0
		_show()


func _on_answered(id: String, pattern: String) -> void:
	sound("lab_signals_bell", Vector3(0, 1.4, -0.2), -6.0)
	await play(pattern, 1.0595, FOREIGN)
	if id == "steps":
		_walk_up()


## Whoever that was has come to look. There is nobody, only the steps.
func _walk_up() -> void:
	var from := to_local(Vector3(-14.5, global_position.y, 2.4))
	var player := _net._player
	if player == null:
		return
	var to := to_local(player.global_position + player.global_basis.z * 1.3)
	to.y = 0.0
	for i: int in 9:
		await get_tree().create_timer(0.62, false).timeout
		Sounds.play(self, "step_hard_%d" % (i % 7), from.lerp(to, minf(i / 8.0, 1.0)), -11.0, 0.93)
	await get_tree().create_timer(1.0, false).timeout
	Captions.say(self, "The steps stop just behind you.", 3.0)


func _show() -> void:
	var lamps := _shown if not _shown.is_empty() else _net.pattern
	for i: int in _lamps.instance_count:
		var color := OFF
		if lamps[i] == "1":
			color = _tone_color if i % LabSignals.COLUMNS == _beat else FOREIGN * 0.7 if _tone_color == FOREIGN and not _shown.is_empty() else LIT
		_lamps.set_instance_color(i, color)
	_counts[0].text = "%04d" % _net.sent
	_counts[1].text = "%04d" % _net.replies
	LabSignalsKit.paint(_on_air, "#ffb347 g1.8" if _net.transmitting > 0.0 else "#5a4622 r0.3")
