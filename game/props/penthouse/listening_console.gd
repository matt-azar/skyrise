extends Prop
## The record player. A record from the rack goes on the platter, the motor
## turns it, and the needle plays whatever part of the song it stands on.
##
## The music fills the room, and is muffled and faint outside it.

const SPEEDS: Array[int] = [33, 45, 78]
const DISC := Vector3(-0.3, 0.905, 0.02)
const ARM := Vector3(0.0, 0.945, -0.115)
const ARM_LENGTH := 0.28
const OUTER := 0.119
const INNER := 0.056
const LOUDNESS := -1.0
const HINT := "[A] [D]  Move the arm      [Space]  %s      [W] [S]  Speed %d      [Q]  %s      [Esc]  Step away"

## The room around the console, in its own directions. The music is loud in here.
@export var room := AABB(Vector3(-6.1, -0.3, -0.5), Vector3(12.2, 3.9, 10.2))

## What is on the platter, or "".
var disc := "all_alone"
var motor := true
var needle_down := false
var rpm := 78
## Where the needle stands, from 0 at the rim to 1 at the last groove.
var place := 1.0

var _length := 1.0
var _speed := 0.0 # Turns a minute, as the motor gets going or slows.
var _outside := 1.0
var _lift := 1.0
var _speaker: AudioStreamPlayer3D
var _crackle: AudioStreamPlayer3D
var _rotor: Node3D
var _arm: Node3D
var _head: Node3D
var _lever: Node3D
var _knob: Node3D
var _shelf: Node3D
var _speed_words: Label3D
var _platter_handle: Interactable
var _arm_handle: Interactable
var _motor_handle: Interactable
var _speed_handle: Interactable
var _station: PropStation


func _ready() -> void:
	add_to_group(PenthouseRecords.PLAYER)
	remember()
	_build()
	_crackle = loop("loop_penthouse_crackle", Vector3(0, 0.6, 0.3), -9.0, 30.0)
	_speaker = loop("loop_penthouse_crackle", Vector3(0, 0.6, 0.3), LOUDNESS, 34.0)
	_speaker.unit_size = 6.0
	_speaker.stream = null
	_load_disc()
	_speed = rpm if motor else 0
	_describe()


func capture() -> Variant:
	return {"disc": disc, "motor": motor, "down": needle_down, "rpm": rpm, "place": place}


func restore(state: Variant) -> void:
	disc = state.disc
	motor = state.motor
	needle_down = state.down
	rpm = int(state.rpm)
	place = state.place
	_speed = rpm if motor else 0
	_lift = 0.0 if needle_down else 1.0
	_load_disc()
	_describe()


## True while a record can be heard. The radio listens in on this.
func is_playing() -> bool:
	return needle_down and not disc.is_empty() and place < 1.0 and _speed > 3.0


## Seconds into the song.
func seconds() -> float:
	return place * _length


func put_on(id: String) -> void:
	disc = id
	place = 0.0
	_load_disc()
	_describe()


func take_off() -> String:
	var was := disc
	lift()
	disc = ""
	_load_disc()
	_describe()
	return was


func start(now := true) -> void:
	motor = now
	_describe()


func lower() -> void:
	if disc.is_empty():
		Captions.say(self, "There is no record under it.")
		return
	needle_down = true
	sound("penthouse_needle_down", DISC, -6.0)
	_describe()


func lift() -> void:
	if needle_down:
		sound("penthouse_needle_up", DISC, -8.0)
	needle_down = false
	_describe()


func set_speed(to: int) -> void:
	if to == rpm:
		return
	rpm = to
	sound("click", _knob.position, -8.0, 0.8)
	_describe()


func _process(delta: float) -> void:
	_speed = move_toward(_speed, float(rpm) if motor else 0.0, delta * 60.0)
	if _speed > 0.0:
		_rotor.rotation.y = fposmod(_rotor.rotation.y - _speed / 60.0 * TAU * delta, TAU)
	_lift = move_toward(_lift, 0.0 if needle_down else 1.0, delta * 3.0)
	if _station.in_use():
		_steer(delta)
	_play(delta)
	_pose_arm(delta)
	if Engine.get_process_frames() % 8 == 0 and PenthouseRecords.is_near(self):
		_describe_platter()


func _steer(delta: float) -> void:
	# The arm swings left, toward the middle, as the song goes on.
	var push := -_station.stick().x
	if absf(push) < 0.1:
		return
	if needle_down:
		lift()
	place = clampf(place + push * delta * 0.32, 0.0, 1.0)


func _play(delta: float) -> void:
	var on_disc := needle_down and _lift <= 0.0 and not disc.is_empty()
	var turning := _speed > 2.0
	var singing := on_disc and turning and place < 1.0
	if on_disc and turning and place >= 1.0:
		_crackle.pitch_scale = _speed / 78.0
		if not _crackle.playing:
			_crackle.play()
	elif _crackle.playing:
		_crackle.stop()
	if singing:
		var pitch := _speed / float(PenthouseRecords.find(disc).rpm)
		_speaker.pitch_scale = pitch
		if not _speaker.playing:
			_speaker.play(seconds())
		place = minf(place + delta * pitch / _length, 1.0)
	elif _speaker.playing:
		_speaker.stop()
	if on_disc and turning:
		_muffle(delta)


func _muffle(delta: float) -> void:
	var ears := get_viewport().get_camera_3d()
	if ears == null:
		return
	var goal := 0.0 if room.has_point(to_local(ears.global_position)) else 1.0
	_outside = move_toward(_outside, goal, delta * 1.5)
	for speaker: AudioStreamPlayer3D in [_speaker, _crackle]:
		speaker.volume_db = (LOUDNESS if speaker == _speaker else -9.0) - 13.0 * _outside
		speaker.attenuation_filter_cutoff_hz = lerpf(9000.0, 900.0, _outside)


func _pose_arm(delta: float) -> void:
	var angle := 0.0
	if not disc.is_empty() or _station.in_use():
		var from := Vector2(DISC.x - ARM.x, DISC.z - ARM.z)
		var away := from.length()
		var groove := lerpf(OUTER, INNER, place)
		angle = atan2(from.x, from.y) + acos(clampf(
				(away * away + ARM_LENGTH * ARM_LENGTH - groove * groove) / (2.0 * away * ARM_LENGTH), -1.0, 1.0))
	_arm.rotation.y = lerp_angle(_arm.rotation.y, angle, 1.0 - exp(-9.0 * delta))
	_head.rotation.x = -_lift * 0.09 + 0.012


func _load_disc() -> void:
	for old: Node in _rotor.get_children() + _shelf.get_children():
		if old.has_meta(&"record"):
			old.queue_free()
	if _speaker.playing:
		_speaker.stop()
	if disc.is_empty():
		return
	var platter := PenthouseRecords.disc(disc)
	platter.position.y = 0.0
	platter.set_meta(&"record", disc)
	_rotor.add_child(platter)
	var cover := PenthouseRecords.sleeve(disc)
	cover.set_meta(&"record", disc)
	_shelf.add_child(cover)
	var song := PenthouseRecords.music(disc)
	_speaker.stream = song
	_length = song.get_length()


func _describe() -> void:
	_lever.rotation.z = 0.45 if motor else -0.45
	_knob.rotation.y = [0.7, 0.0, -0.7][SPEEDS.find(rpm)]
	_speed_words.text = str(rpm)
	_motor_handle.prompt = "Stop the motor" if motor else "Start the motor"
	_arm_handle.prompt = "Lift the needle" if needle_down else "Lower the needle"
	_speed_handle.prompt = "Speed: %d" % rpm
	_station.say_hint(HINT % ["Lift the needle" if needle_down else "Lower the needle", rpm, "Stop the motor" if motor else "Start the motor"])
	_describe_platter()


func _describe_platter() -> void:
	var carried := PenthouseRecords.carried(self)
	if disc.is_empty():
		_platter_handle.enabled = true
		_platter_handle.prompt = "Put the record on" if not carried.is_empty() else "Platter is empty"
	else:
		_platter_handle.prompt = "Change the record" if not carried.is_empty() else "Take the record off"


func _use_platter(player: Player) -> void:
	var carried := PenthouseRecords.carried(self)
	if disc.is_empty() and carried.is_empty():
		Captions.say(self, "The records are on the wall.")
		return
	if not carried.is_empty():
		Hands.of(player).discard()
	if not disc.is_empty():
		Hands.of(player).take(PenthouseRecords.held(take_off()))
	if not carried.is_empty():
		put_on(carried)
	sound("page", DISC, -12.0, 0.7)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		if needle_down:
			lift()
		else:
			lower()
	elif event.is_action_pressed(&"extra"):
		_flip_motor()
	elif event.is_action_pressed(&"forward"):
		set_speed(SPEEDS[mini(SPEEDS.find(rpm) + 1, 2)])
	elif event.is_action_pressed(&"back"):
		set_speed(SPEEDS[maxi(SPEEDS.find(rpm) - 1, 0)])


func _flip_motor() -> void:
	sound("button", _lever.position, -10.0, 1.2)
	start(not motor)


func _build() -> void:
	_rotor = pivot(DISC)
	lathe([Vector2(0.138, -0.022), Vector2(0.142, -0.016), Vector2(0.142, -0.006), Vector2(0.136, -0.002), Vector2(0, -0.002)], Vector3.ZERO, "pent_brass", _rotor)
	lathe([Vector2(0.132, -0.003), Vector2(0.132, 0.0), Vector2(0, 0.0)], Vector3.ZERO, "pent_velvet", _rotor)
	for i: int in 24: # Dots on the rim show that it turns.
		box(Vector3(0.004, 0.005, 0.003), Vector3(sin(TAU * i / 24.0), 0, cos(TAU * i / 24.0)) * 0.1415 + Vector3.DOWN * 0.011, "#1a1714", _rotor)
	cylinder(0.0035, 0.018, DISC + Vector3.UP * 0.008, "chrome")

	# The arm: a brass post, a curved tube, and a heavy round sound head.
	cylinder(0.03, 0.012, Vector3(ARM.x, 0.889, ARM.z), "pent_brass")
	cylinder(0.012, 0.05, Vector3(ARM.x, 0.915, ARM.z), "pent_brass")
	_arm = pivot(ARM)
	_head = pivot(Vector3.ZERO, _arm)
	tube([Vector3(0, 0, -0.055), Vector3(0, 0, 0), Vector3(0.012, 0.004, 0.08), Vector3(0.014, 0.004, 0.16), Vector3(0.004, 0, 0.24)], 0.0065, "pent_brass", _head)
	cylinder(0.017, 0.03, Vector3(0, 0, -0.06), "pent_brass", _head).rotation.x = PI / 2.0
	ball(0.014, Vector3.ZERO, "pent_brass", _head)
	var box_head := rounded(Vector3(0.03, 0.02, 0.06), 0.007, Vector3(0.002, -0.006, 0.262), "#16120f r0.25", _head)
	box_head.rotation.x = 0.08
	box(Vector3(0.022, 0.003, 0.04), Vector3(0.002, 0.006, 0.262), "pent_brass", _head)
	tube([Vector3(0.017, -0.004, 0.27), Vector3(0.03, -0.002, 0.282), Vector3(0.034, 0.006, 0.286)], 0.002, "pent_brass", _head)
	cylinder(0.0012, 0.022, Vector3(0, -0.026, ARM_LENGTH), "chrome", _head)
	box(Vector3(0.012, 0.055, 0.012), Vector3(ARM.x, 0.91, ARM.z + 0.24), "pent_brass") # A rest for the arm.

	_lever = pivot(Vector3(0.14, 0.895, 0.13))
	cylinder(0.022, 0.012, Vector3(0.14, 0.889, 0.13), "pent_brass")
	cylinder(0.004, 0.05, Vector3(0, 0.025, 0), "pent_brass", _lever)
	ball(0.011, Vector3(0, 0.052, 0), "#e8dcc0 r0.3", _lever)
	_knob = pivot(Vector3(0.26, 0.896, 0.13))
	lathe([Vector2(0.026, -0.01), Vector2(0.026, 0.006), Vector2(0.02, 0.016), Vector2(0, 0.016)], Vector3.ZERO, "#16120f r0.25", _knob)
	box(Vector3(0.004, 0.003, 0.02), Vector3(0, 0.017, -0.01), "pent_brass", _knob)
	rounded(Vector3(0.1, 0.05, 0.03), 0.008, Vector3(0.2, 0.905, 0.045), "pent_brass").rotation.x = -0.5
	box(Vector3(0.076, 0.03, 0.002), Vector3(0.2, 0.9115, 0.0605), "#ffd090 g0.8").rotation.x = -0.5
	_speed_words = words("78", 0.026, Vector3(0.2, 0.9125, 0.0625), Color("2a1a10"), "deco")
	_speed_words.rotation.x = -0.5

	# The sleeve of whatever is playing leans here.
	_shelf = pivot(Vector3(0.56, 1.045, -0.06))
	_shelf.rotation.x = deg_to_rad(74)
	rounded(Vector3(0.36, 0.022, 0.05), 0.006, Vector3(0.56, 0.891, 0.01), "pent_walnut")
	box(Vector3(0.36, 0.004, 0.004), Vector3(0.56, 0.903, 0.033), "pent_brass")

	_platter_handle = handle("", Vector3(0.27, 0.05, 0.27), DISC + Vector3.UP * 0.01, _use_platter)
	_arm_handle = handle("", Vector3(0.05, 0.08, 0.13), Vector3(0, 0.0, 0.245), func(_player: Player) -> void:
		if needle_down:
			lift()
		else:
			lower(), _arm)
	_motor_handle = handle("", Vector3(0.07, 0.09, 0.09), Vector3(0.14, 0.92, 0.13), func(_player: Player) -> void: _flip_motor())
	_speed_handle = handle("", Vector3(0.09, 0.07, 0.1), Vector3(0.26, 0.91, 0.13), func(_player: Player) -> void:
		set_speed(SPEEDS[(SPEEDS.find(rpm) + 1) % 3]))
	_station = station("Use the record player", "", Vector3(0.5, 0.12, 0.05), Vector3(-0.3, 0.82, 0.3),
			Vector3(-0.1, 1.42, 0.36), Vector3(-0.1, 0.9, -0.02))
	_station.field_of_view = 58.0
	_station.pressed.connect(_on_pressed)
