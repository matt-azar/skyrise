class_name HospitalConsultingHearing
extends HospitalConsultingProp
## The booth. Tones come in one ear and then the other, higher and higher, and each
## fainter than the last. The button is pressed when one is heard, and a pen draws the
## result. When it is over the machine is switched off, and there is one more tone.

const PITCHES: Array[int] = [250, 500, 1000, 2000, 4000]
const LOUD: Array[float] = [-8.0, -22.0, -35.0, -47.0] ## Of each step, in decibels.
const WINDOW := 1.7 ## Seconds in which a press counts, from the start of a tone.
const EYE := Vector3(-0.36, 1.24, 0)
const PAPER_SIZE := Vector2(0.36, 0.2)
const RED := "#b3261a r0.7"
const BLUE := "#17307f r0.7"

var phase: StringName = &""
var ear := 0 ## 0 is the right ear and 1 the left.
var pitch := 0
var level := 0
var is_sounding := false
var early := 0 ## Presses with nothing to hear.
var heard: Array[int] = [] ## How many of the four steps were heard, tone by tone.
var heard_extra := false

var _station: PropStation
var _tone: AudioStreamPlayer
var _pressed_now := false
var _face: Node3D
var _marks: Node3D
var _pen: Node3D
var _needle: Node3D
var _button: Node3D
var _phones: Node3D
var _lamp: MeshInstance3D
var _ears: Array[MeshInstance3D] = []


func _ready() -> void:
	_station = station("Sit in the booth", "", Vector3(0.7, 1.5, 0.35), Vector3(-0.4, 1.05, 0.5), EYE, Vector3(0.52, 1.03, 0))
	_station.field_of_view = 52.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			press_button())
	_tone = AudioStreamPlayer.new()
	add_child(_tone)
	_build()
	Hospital.listen_to(self, "loop_hospital_consulting_heard_hollow", "Quiet, kept in a box.")


func _build() -> void:
	_face = pivot(Vector3(0.51, 0.996, 0)) # The sloping front, with +Z toward whoever sits here.
	_face.rotation = Vector3(-0.785, -PI / 2.0, 0)
	var made := BowlingAssembly.new()
	made.rounded(Vector3(PAPER_SIZE.x + 0.02, PAPER_SIZE.y + 0.02, 0.006), 0.003, Vector3(-0.12, 0, 0.002), STEEL)
	made.box(Vector3(PAPER_SIZE.x, PAPER_SIZE.y, 0.002), Vector3(-0.12, 0, 0.005), PAPER)
	for i: int in 5:
		made.box(Vector3(0.0008, 0.15, 0.0004), Vector3(_across(i), -0.002, 0.0063), "#8fa6c8 r0.9")
		made.text(["250", "500", "1000", "2000", "4000"][i], 0.0085, Vector3(_across(i), 0.084, 0.0064), INK, "serif")
	for i: int in 5:
		made.box(Vector3(0.28, 0.0008, 0.0004), Vector3(-0.125, _down(i), 0.0063), "#8fa6c8 r0.9")
	made.text("LOUD", 0.007, Vector3(-0.281, _down(0), 0.0064), INK, "typed")
	made.text("FAINT", 0.007, Vector3(-0.281, _down(4), 0.0064), INK, "typed")
	made.text("VISITOR", 0.0085, Vector3(-0.27, 0.094, 0.0064), INK, "typed")
	# Dial, lamps and maker's plate
	made.cylinder(0.062, 0.008, Vector3(0.18, 0.03, 0.004), STEEL, Vector3(90, 0, 0), 28)
	made.cylinder(0.057, 0.01, Vector3(0.18, 0.03, 0.004), "#efe6cc r0.6", Vector3(90, 0, 0), 28)
	for i: int in 11:
		var turn := lerpf(-1.1, 1.1, i / 10.0)
		made.box(Vector3(0.0014, 0.009 if i % 5 else 0.014, 0.0005), Vector3(0.18 + sin(turn) * 0.047, 0.018 + cos(turn) * 0.047, 0.0095), INK, Vector3(0, 0, -rad_to_deg(turn)))
	made.text("DECIBELS", 0.007, Vector3(0.18, 0.003, 0.0095), INK, "sign")
	for i: int in 2:
		made.cylinder(0.011, 0.012, Vector3(0.145 + i * 0.07, -0.062, 0.004), STEEL, Vector3(90, 0, 0), 16)
		made.text(["LEFT", "RIGHT"][i], 0.008, Vector3(0.145 + i * 0.07, -0.084, 0.002), "#e9e4d4 r0.6", "sign")
	made.rounded(Vector3(0.12, 0.018, 0.002), 0.001, Vector3(0.18, -0.106, 0.001), BRASS)
	made.text("HALLORAN AUDIOMETER", 0.007, Vector3(0.18, -0.106, 0.0025), INK, "sign")
	for i: int in 3:
		made.cylinder(0.015, 0.02, Vector3(0.302, 0.06 - i * 0.055, 0.01), "#101112 r0.35", Vector3(90, 0, 0), 18)
		made.box(Vector3(0.002, 0.012, 0.001), Vector3(0.302, 0.064 - i * 0.055, 0.0205), "#e9e4d4 r0.6")
	made.box(Vector3(0.4, 0.007, 0.009), Vector3(-0.12, 0.113, 0.012), STEEL)
	part(made.build(), Vector3.ZERO, _face).visibility_range_end = 3.5 # Small print, in a booth
	for i: int in 2:
		_ears.append(ball(0.008, Vector3(0.145 + i * 0.07, -0.062, 0.011), "#3a2a1c r0.3", _face))
	_lamp = ball(0.008, Vector3(0.302, 0.103, 0.004), "#3a1510 r0.3", _face)
	_needle = pivot(Vector3(0.18, 0.018, 0.0105), _face)
	box(Vector3(0.0016, 0.05, 0.0006), Vector3(0, 0.024, 0), RED, _needle)
	_needle.rotation.z = 1.1
	_marks = pivot(Vector3.ZERO, _face)
	_pen = pivot(Vector3(_across(0), 0.09, 0), _face)
	var arm := BowlingAssembly.new()
	arm.rounded(Vector3(0.022, 0.016, 0.014), 0.003, Vector3(0, 0.022, 0.016), BRASS)
	arm.box(Vector3(0.003, 0.034, 0.002), Vector3(0, 0.006, 0.014), STEEL)
	arm.cylinder(0.0022, 0.012, Vector3(0, -0.011, 0.0105), "#101112 r0.4", Vector3(65, 0, 0), 8)
	part(arm.build(), Vector3.ZERO, _pen)
	# The button on its cord, and the headphones
	_button = pivot(Vector3(0.43, 0.776, 0.34))
	var grip := BowlingAssembly.new()
	grip.cylinder(0.02, 0.034, Vector3(0, 0.017, 0), "#101112 r0.35", Vector3.ZERO, 18)
	grip.cylinder(0.012, 0.012, Vector3(0, 0.038, 0), "#b3261a r0.3", Vector3.ZERO, 14)
	part(grip.build(), Vector3.ZERO, _button)
	tube([Vector3(0.44, 0.782, 0.35), Vector3(0.5, 0.782, 0.44), Vector3(0.6, 0.782, 0.47), Vector3(0.66, 0.8, 0.41)], 0.004, "#101112 r0.6")
	_phones = pivot(Vector3(0.44, 0.776, -0.4))
	_phones.rotation = Vector3(0, 0.6, 0)
	var set_ := BowlingAssembly.new()
	var bow: Array[Vector3] = []
	for i: int in 13:
		var turn := PI * i / 12.0
		bow.append(Vector3(cos(turn) * 0.085, 0.045 + sin(turn) * 0.095, 0))
	set_.tube(bow, 0.005, STEEL)
	for side: float in [-1.0, 1.0]:
		set_.cylinder(0.034, 0.024, Vector3(side * 0.083, 0.036, 0), "#101112 r0.4", Vector3(0, 0, 90), 20)
		set_.cylinder(0.036, 0.012, Vector3(side * 0.068, 0.036, 0), "#4c1712 r0.6", Vector3(0, 0, 90), 20)
	part(set_.build(), Vector3.ZERO, _phones)


func _across(which: float) -> float:
	return -0.245 + which * 0.06


func _down(which: float) -> float:
	return 0.066 - which * 0.034


func _begin() -> void:
	_round += 1
	phase = &"start"
	ear = 0
	pitch = 0
	early = 0
	heard = []
	heard_extra = false
	for mark: Node in _marks.get_children():
		mark.queue_free()
	_phones.hide()
	_station.say_hint("[Space]  Press when you hear a tone     [Esc]  Take them off")
	sound("hospital_consulting_relay", _face.position, -4.0)
	_lamp.mesh.surface_set_material(0, Blocks.material("#ff5a30 r0.3 g2.5"))
	say("hearing_start")
	if await still_here(5.2):
		_run()


func _finish() -> void:
	_round += 1
	phase = &""
	is_sounding = false
	_tone.stop()
	_phones.show()
	_light_ears(-1)
	_lamp.mesh.surface_set_material(0, Blocks.material("#3a1510 r0.3"))
	_needle.rotation.z = 1.1


func _run() -> void:
	phase = &"tones"
	var last := Vector3.ZERO
	for turn: int in 2:
		ear = turn
		_light_ears(ear)
		if turn == 1:
			say("hearing_other")
			if not await still_here(2.4):
				return
		for which: int in PITCHES.size():
			pitch = which
			_slide(Vector3(_across(which), 0.09, 0))
			var steps := 0
			for loud: int in LOUD.size():
				level = loud
				if not await still_here(randf_range(0.6, 1.5)):
					return
				var was_heard: bool = await _sound(PITCHES[which], LOUD[loud])
				if not _station.in_use() or phase != &"tones":
					return
				if not was_heard:
					break
				steps += 1
			heard.append(steps)
			var at := Vector3(_across(which), _down(steps), 0.0066)
			_mark(at, last if which > 0 else at)
			last = at
	_light_ears(-1)
	_switch_off()


## Plays one tone and says whether the button was pressed for it.
func _sound(hertz: int, volume: float) -> bool:
	var mine := _round
	_pressed_now = false
	is_sounding = true
	_tone.stream = Sounds.stream("hospital_consulting_tone_%d_%s" % [hertz, "r" if ear == 0 else "l"])
	_tone.volume_db = volume
	_tone.play()
	create_tween().tween_property(_needle, ^"rotation:z", lerpf(-0.9, 0.9, level / 3.0), 0.15)
	var left := WINDOW
	while left > 0.0 and not _pressed_now:
		await get_tree().process_frame
		if not is_inside_tree() or mine != _round:
			return false
		left -= get_process_delta_time()
	is_sounding = false
	create_tween().tween_property(_needle, ^"rotation:z", 1.1, 0.3)
	return _pressed_now


func press_button() -> void:
	if phase == &"":
		return
	sound("hospital_consulting_key", _button.position, -8.0)
	var tween := create_tween()
	tween.tween_property(_button, ^"scale:y", 0.84, 0.04)
	tween.tween_property(_button, ^"scale:y", 1.0, 0.12)
	if is_sounding:
		_pressed_now = true
	elif phase == &"tones":
		early += 1
		if early == 2:
			say("hearing_early")


func _switch_off() -> void:
	phase = &"off"
	sound("hospital_consulting_relay", _face.position, -2.0, 0.85)
	_lamp.mesh.surface_set_material(0, Blocks.material("#3a1510 r0.3"))
	_slide(Vector3(_across(0), 0.09, 0))
	write_on_chart("hearing", result())
	say("hearing_off")
	_station.say_hint("[Esc]  Take them off")
	if not await still_here(8.5):
		return
	ear = 0
	level = 1
	if not await _sound(1000, -20.0):
		return
	# The pen has no power, and draws a small cross past the end of the chart.
	heard_extra = true
	var at := Vector3(0.042, _down(2), 0.0066)
	_slide(Vector3(at.x, 0.09, 0))
	if not await still_here(0.8):
		return
	_mark(at, at)
	write_on_chart("hearing", result())
	say("hearing_extra")


func result() -> String:
	var total := 0
	for steps: int in heard:
		total += steps
	var most := maxi(heard.size() * LOUD.size(), 1)
	var line := "Hears a pin change its mind"
	if total < most * 0.55:
		line = "Hears what matters"
	elif total < most * 0.85:
		line = "Good in both ears"
	return line + (". Also a tone we didn't play" if heard_extra else ". %d of %d tones" % [total, most])


func _slide(to: Vector3) -> void:
	sound("hospital_consulting_ratchet", _face.position, -14.0)
	create_tween().tween_property(_pen, ^"position", to, 0.35).set_trans(Tween.TRANS_SINE)


## A red ring for the right ear and a blue cross for the left, joined to the one before.
func _mark(at: Vector3, from: Vector3) -> void:
	var color := RED if ear == 0 else BLUE
	var made := BowlingAssembly.new()
	if ear == 0 and not heard_extra:
		var ring: Array[Vector3] = []
		for i: int in 13:
			ring.append(at + Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0) * 0.0062)
		made.tube(ring, 0.0008, color, 4)
	else:
		for turn: float in [45.0, -45.0]:
			made.box(Vector3(0.0155, 0.0016, 0.0005), at, color, Vector3(0, 0, turn))
	var way := at - from
	if way.length() > 0.014:
		made.box(Vector3(way.length() - 0.013, 0.0012, 0.0004), (at + from) / 2.0, color, Vector3(0, 0, rad_to_deg(atan2(way.y, way.x))))
	part(made.build(), Vector3.ZERO, _marks)
	sound("hospital_consulting_pen", _face.position, -8.0, randf_range(0.95, 1.05))
	var tween := create_tween()
	tween.tween_property(_pen, ^"position", Vector3(at.x, at.y + 0.016, 0), 0.12)
	tween.tween_property(_pen, ^"position", Vector3(at.x, 0.09, 0), 0.3)


func _light_ears(which: int) -> void:
	for i: int in 2: # The left lamp is first.
		_ears[i].mesh.surface_set_material(0, Blocks.material("#ffb040 r0.3 g2.5" if i == 1 - which and which >= 0 else "#3a2a1c r0.3"))
