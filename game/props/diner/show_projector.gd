class_name DinerShowProjector
extends Prop
## One of the two carbon arc projectors in the drive-in's booth. Hang a reel in the upper
## magazine, thread it, strike the arc, start the motor, and at the second dot in the
## corner of the picture open this machine's shutter, which shuts the other's.
##
## It faces +Z, toward the port. The operator works at its +X side.

@export_range(0, 1) var side := 0

const TOP := Vector3(0.09, 2.45, 0.14)
const BOTTOM := Vector3(0.09, 1.2, 0.2)
const FACE_X := 0.126
const PATH: Array[Vector2] = [ # Where the film goes, as [z, y] on the machine's side
	Vector2(0.10, 2.12), Vector2(0.19, 2.06), Vector2(0.21, 1.95), Vector2(0.19, 1.84), Vector2(0.10, 1.77), Vector2(0.2, 1.66), Vector2(0.1, 1.58),
]
const GATE := Vector3(FACE_X, 1.86, 0.15)

var _show: DinerShow
var _magazine: Interactable
var _gate: ThreadStation
var _motor: Interactable
var _arc: Interactable
var _change: Interactable
var _trim: Interactable
var _lens: PropStation
var _motor_arm: Node3D
var _arc_arm: Node3D
var _shutter: Node3D
var _spools: Array[Node3D] = []
var _strip: MeshInstance3D
var _window: StandardMaterial3D
var _needle: Node3D
var _hum: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _carried := ""


func _ready() -> void:
	_magazine = handle("", Vector3(0.12, 0.5, 0.5), TOP + Vector3(0.02, 0, 0), _use_magazine)
	_magazine.name = "Magazine"
	for i: int in 2:
		var spool := Reels.spool(1.0 - i)
		spool.rotation.y = PI / 2.0
		spool.position = [TOP, BOTTOM][i]
		add_child(spool)
		_spools.append(spool)
	_gate = ThreadStation.new()
	_gate.name = "Gate"
	_gate.position = GATE
	_gate.rotation.y = PI / 2.0
	_gate.points = PATH.map(func(at: Vector2) -> Vector3: return Vector3(-(at.x - GATE.z), at.y - GATE.y, 0.024))
	add_child(_gate)
	_gate.threaded.connect(_threaded)
	_gate.began.connect(func() -> void: _hands_on())
	for at: Vector2 in PATH:
		cylinder(0.02, 0.034, Vector3(FACE_X + 0.012, at.y, at.x), "chrome").rotation.z = PI / 2.0
	_strip = part(null, Vector3.ZERO)
	_motor_arm = _lever(Vector3(FACE_X, 1.52, 0.3), "#17191d r0.4")
	_motor = handle("", Vector3(0.12, 0.17, 0.12), Vector3(FACE_X + 0.05, 1.55, 0.3), _use_motor)
	_motor.name = "Motor"
	_label("MOTOR", Vector3(FACE_X + 0.002, 1.475, 0.3))
	_arc_arm = _lever(Vector3(0.235, 1.62, -0.5), "#c4202b r0.3")
	_arc = handle("", Vector3(0.12, 0.17, 0.13), Vector3(0.285, 1.65, -0.5), _use_arc)
	_arc.name = "Arc"
	_label("ARC", Vector3(0.237, 1.575, -0.5))
	_window = Blocks.paint("#2a0a06 r0.2").duplicate() as StandardMaterial3D
	_window.emission_enabled = true
	_window.emission = Color(1.0, 0.36, 0.12)
	_window.emission_energy_multiplier = 0.0
	var ruby := box(Vector3(0.006, 0.075, 0.12), Vector3(0.236, 1.95, -0.32), "metal")
	(ruby.mesh as BoxMesh).material = _window
	_trim = handle("Trim the carbons", Vector3(0.08, 0.12, 0.13), Vector3(0.27, 1.77, -0.24), _use_trim)
	_trim.name = "Trim"
	var knob := cylinder(0.026, 0.05, Vector3(0.26, 1.77, -0.24), "#17191d r0.4")
	knob.rotation.z = PI / 2.0
	_label("CARBONS", Vector3(0.237, 1.725, -0.24))
	# The shutter's knob, on the front plate, with a dot that says which picture is up
	_shutter = pivot(Vector3(FACE_X + 0.006, 1.72, 0.34))
	cylinder(0.034, 0.016, Vector3.ZERO, "chrome", _shutter).rotation.z = PI / 2.0
	rounded(Vector3(0.02, 0.09, 0.02), 0.008, Vector3(0.014, 0.02, 0), "#f1e7d0 r0.4", _shutter)
	_change = handle("", Vector3(0.1, 0.13, 0.12), Vector3(FACE_X + 0.04, 1.735, 0.35), _use_change)
	_change.name = "Change"
	_label("CHANGE-OVER", Vector3(FACE_X + 0.002, 1.67, 0.345), 0.012)
	_needle = pivot(Vector3(0.241, 2.075, -0.32))
	box(Vector3(0.002, 0.036, 0.003), Vector3(0, 0.018, 0), "#c4202b r0.4", _needle)
	_lens = station("Focus the picture", "[A] [D]  Turn the lens", Vector3(0.2, 0.2, 0.22), Vector3(0.05, 1.95, 0.5), Vector3(0.3, 1.95, 0.4), Vector3(0, 1.95, 2.0))
	_lens.name = "Lens"
	_lens.field_of_view = 50.0
	_lens.began.connect(func() -> void:
		_hands_on()
		if _show != null: # Out through the port, near enough to judge
			_lens.aim(Transform3D(Basis.IDENTITY, _show.to_global(Vector3(0, DinerShow.MIDDLE, 9.5))).looking_at(_show.to_global(Vector3(0, DinerShow.MIDDLE, 0)))))
	_hum = loop("loop_projector", Vector3(0, 1.8, 0.1), -9.0, 9.0)
	_hiss = loop("loop_diner_show_arc", Vector3(0, 1.9, -0.35), -19.0, 5.0)
	Blocks.light_from_probes(self)
	FloorManager.when_complete(_setup)


func _setup() -> void:
	_show = DinerShow.of(self)
	if _show == null:
		return
	_show.changed.connect(_update)
	_update()


func _lever(at: Vector3, knob: String) -> Node3D:
	var arm := pivot(at)
	cylinder(0.022, 0.02, Vector3(0.008, 0, 0), "metal_dark", arm).rotation.z = PI / 2.0
	box(Vector3(0.01, 0.085, 0.012), Vector3(0.016, 0.043, 0), "chrome", arm)
	ball(0.015, Vector3(0.016, 0.09, 0), knob, arm)
	return arm


func _label(text: String, at: Vector3, high := 0.015) -> void:
	var made := words(text, high, at, Color("e8dcb8"), "sign")
	made.rotation.y = PI / 2.0
	made.visibility_range_end = 4.0


func _process(delta: float) -> void:
	if _show == null:
		return
	if DinerShowReels.carried(self) != _carried:
		_label_magazine()
	var turn := 1.0 - exp(-14.0 * delta)
	_motor_arm.rotation.x = lerp_angle(_motor_arm.rotation.x, 0.6 if _show.motors[side] else -0.6, turn)
	_arc_arm.rotation.x = lerp_angle(_arc_arm.rotation.x, 0.6 if _show.arcs[side] else -0.6, turn)
	_shutter.rotation.x = lerp_angle(_shutter.rotation.x, 0.0 if _show.active == side else PI / 2.0, turn)
	var glow := _show.trim[side] if _show.arcs[side] else 0.0
	_window.emission_energy_multiplier = glow * 5.0
	_needle.rotation.x = lerpf(_needle.rotation.x, lerpf(-0.8, 0.8, glow), turn * 0.4)
	if _lens.in_use():
		_show.focus = clampf(_show.focus + _lens.stick().x * delta * 0.3, 0.0, 1.0)
	if not _show.motors[side] or not _show.threaded[side]:
		return
	var along := clampf(_show.gone[side] / maxf(DinerShow.length_of(_show.reels[side]), 1.0), 0.0, 1.0)
	_spools[0].rotate_object_local(Vector3.BACK, -delta * lerpf(1.4, 5.0, along))
	_spools[1].rotate_object_local(Vector3.BACK, -delta * lerpf(5.0, 1.4, along))
	Reels.fill(_spools[0], 1.0 - along)
	Reels.fill(_spools[1], along)


func _hands_on() -> void:
	if _show != null:
		_show.hands_on()


func _use_magazine(player: Player) -> void:
	if _show == null:
		return
	var carried := DinerShowReels.carried(self)
	if carried.is_empty() and _show.reels[side].is_empty():
		Captions.say(self, "Empty. The reels are in the rack.")
		return
	if _show.motors[side] and _show.active == side and not _show.is_out(side):
		Captions.say(self, "It's running. Stop the motor first.")
		return
	_hands_on()
	if not carried.is_empty():
		Hands.of(player).discard()
	var was := _show.take_off(side)
	if not carried.is_empty():
		_show.hang(side, carried)
	if not was.is_empty() and not DinerShow.DRAWN.has(was):
		Hands.of(player).take(DinerShowReels.held(was))
	sound("film_can", TOP, -8.0)


func _threaded() -> void:
	_show.thread(side)
	if not _show.arcs[side]:
		Captions.say(self, "Threaded. Strike the arc, then start the motor.")


func _use_motor(_player: Player) -> void:
	if _show == null:
		return
	_hands_on()
	sound("switch", Vector3(0.2, 1.55, 0.3), -8.0)
	if not _show.motors[side] and not _show.threaded[side]:
		Captions.say(self, "There is no film in it." if _show.reels[side].is_empty() else "The film still has to be threaded.")
		return
	_show.set_motor(side, not _show.motors[side])
	if _show.motors[side] and _show.active != side:
		Captions.say(self, "Running. At the second dot in the corner of the picture, change over.")


func _use_arc(_player: Player) -> void:
	if _show == null:
		return
	_hands_on()
	_show.set_arc(side, not _show.arcs[side])
	sound("diner_show_strike" if _show.arcs[side] else "switch", Vector3(0.2, 1.9, -0.3), -8.0)


func _use_trim(_player: Player) -> void:
	if _show == null:
		return
	_hands_on()
	sound("diner_show_trim", Vector3(0.2, 1.8, -0.3), -12.0)
	if not _show.arcs[side]:
		Captions.say(self, "Two carbon rods, a finger's width apart. They only burn when the arc is struck.")
	elif _show.trim[side] > 0.95:
		Captions.say(self, "The arc is as white as it gets.")
	else:
		_show.trim[side] = 1.0
		Captions.say(self, "The light is white again.")


func _use_change(_player: Player) -> void:
	if _show == null or _show.active == side:
		return
	_hands_on()
	_show.change_over(side)
	if not _show.is_playing():
		Captions.say(self, "The shutter is open, and the screen is dark." if not _show.arcs[side] else "The shutter is open. Start the motor.")


func _update() -> void:
	var has_reel := not _show.reels[side].is_empty()
	var running := _show.motors[side]
	_label_magazine()
	_gate.enabled = has_reel and not _show.threaded[side]
	_gate.collision_layer = Interactable.LAYER if _gate.enabled else 0 # Or it hides what is behind it.
	_motor.prompt = "Stop the motor" if running else "Start the motor"
	_arc.prompt = "Put out the arc" if _show.arcs[side] else "Strike the arc"
	_change.enabled = _show.active != side
	_change.prompt = "Change over to this projector" if _change.enabled else "This picture is on the screen"
	_spools[0].visible = has_reel
	_strip.visible = has_reel and _show.threaded[side]
	if _strip.visible and _strip.mesh == null:
		var path: Array[Vector3] = [TOP + Vector3(0.03, -0.17, 0.0)]
		for at: Vector2 in PATH:
			path.append(Vector3(FACE_X + 0.018, at.y, at.x + 0.016))
		path.append(BOTTOM + Vector3(0.03, 0.17, 0.0))
		_strip.mesh = Projector.ribbon(path)
	var along := clampf(_show.gone[side] / maxf(DinerShow.length_of(_show.reels[side]), 1.0), 0.0, 1.0)
	Reels.fill(_spools[0], 1.0 - along)
	Reels.fill(_spools[1], along if has_reel else 0.0)
	_play(_hum, running)
	_play(_hiss, _show.arcs[side])


func _play(speaker: AudioStreamPlayer3D, on: bool) -> void:
	if on and not speaker.playing:
		speaker.play()
	elif not on and speaker.playing:
		speaker.stop()


func _label_magazine() -> void:
	_carried = DinerShowReels.carried(self)
	var on := _show.reels[side]
	var title := DinerShow.title_of(_carried)
	if on.is_empty():
		_magazine.prompt = "Hang a reel" if title.is_empty() else "Hang " + title
	else:
		_magazine.prompt = "Take off " + DinerShow.title_of(on) if title.is_empty() else "Change to " + title
