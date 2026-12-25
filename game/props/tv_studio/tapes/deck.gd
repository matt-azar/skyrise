class_name TapeDeck
extends Prop
## The viewing bay's tape machine. It takes a carried tape, threads it and plays
## it as the source "vtr", on this bay's monitor and anywhere else in the station.
## At the end it rewinds and plays again.

const GROUP := &"tv_tape_deck"
const SOURCE := &"vtr"
const LEFT := Vector3(-0.78, 1.32, 0.07)
const RIGHT := Vector3(-0.36, 1.32, 0.07)
const HUB := 0.045
const FULL := 0.155
const WIND := 9.0

enum State { STOP, PLAY, BACK, THREADING }

var tape := "ident"
var time := 0.0
var state := State.PLAY
## How fast the tape moves now: 1 is playing.
var speed := 0.0

var _picture: TapePicture
var _reels: Array[Node3D] = []
var _packs: Array[MeshInstance3D] = []
var _path: MeshInstance3D
var _knob: Node3D
var _drum: Node3D
var _slot: Interactable
var _play: Interactable
var _station: PropStation
var _lamps: Array[MeshInstance3D] = []
var _counter: Label3D
var _title: Label3D
var _whir: AudioStreamPlayer3D
var _voice: Voice
var _said := 0
var _heard := false


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_picture = TapePicture.new()
	TvNet.of(self).add_picture(SOURCE, "Tape player", _picture)
	for at: Vector3 in [LEFT, RIGHT]:
		_reels.append(_make_reel(at))
	_path = part(Shapes.tube(PackedVector3Array([
			LEFT + Vector3(-0.1, -0.12, 0.02), Vector3(-0.8, 1.0, 0.09), Vector3(-0.64, 0.99, 0.09), Vector3(-0.6, 1.05, 0.1),
			Vector3(-0.54, 1.05, 0.1), Vector3(-0.5, 0.99, 0.09), Vector3(-0.34, 1.0, 0.09), RIGHT + Vector3(0.1, -0.12, 0.02)]), 0.003,
			Blocks.material("#4a2c1c r0.3")), Vector3.ZERO)
	_drum = pivot(Vector3(-0.57, 1.03, 0.08))
	cylinder(0.055, 0.05, Vector3.ZERO, "chrome", _drum).rotation.x = PI / 2.0
	box(Vector3(0.012, 0.09, 0.004), Vector3(0, 0, 0.027), "#0f1013 r0.2", _drum)
	_slot = handle("", Vector3(0.92, 0.42, 0.12), Vector3(-0.57, 1.32, 0.1), _use_slot)
	_play = _button(0, "", "#4cff7a", func() -> void: _toggle())
	_button(1, "Rewind", "#ffae3c", func() -> void: _wind_back())
	_button(2, "Eject the tape", "#ff3a24", func() -> void: _eject())
	_knob = pivot(Vector3(-0.05, 0.79, 0.34))
	cylinder(0.065, 0.03, Vector3.ZERO, "#1a1b1f r0.4", _knob)
	cylinder(0.058, 0.004, Vector3(0, 0.017, 0), "chrome", _knob)
	ball(0.011, Vector3(0, 0.02, 0.038), "#0f1013 r0.5", _knob)
	_station = station("Jog and shuttle", "", Vector3(0.24, 0.12, 0.2), Vector3(-0.05, 0.82, 0.34), Vector3(0.12, 1.24, 0.98), Vector3(0.12, 1.16, 0.0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: _station.say_hint("[Space]  Play or stop      [A] [D]  Shuttle      [W] [S]  Jog a frame      [Esc]  Step away"))
	_counter = words("", 0.034, Vector3(-0.57, 0.9, 0.101), Color("#ff9a4a"), "terminal")
	_title = words("", 0.019, Vector3(0.5, 0.945, 0.151), Color("#f3ead3"), "typed")
	_whir = loop("loop_tv_tape", Vector3(-0.57, 1.2, 0.1), -20.0, 9.0)
	_voice = Voice.add_to(self, Vector3(0.5, 1.2, 0.1), -6.0)
	_voice.earshot = 6.0
	var screen := TvScreen.make(SOURCE, Vector2(0.8, 0.45))
	screen.position = Vector3(0.5, 1.3, 0.145)
	add_child(screen)
	_show()


func capture() -> Variant:
	return {"tape": tape, "time": time, "playing": state == State.PLAY}


func restore(saved: Variant) -> void:
	var old := saved as Dictionary
	tape = String(old.get("tape", "ident"))
	time = float(old.get("time", 0.0))
	state = State.PLAY if old.get("playing", true) and not tape.is_empty() else State.STOP
	_show()


## Puts a tape in and starts it once it is threaded.
func load_tape(id: String) -> void:
	tape = id
	time = 0.0
	_said = 0
	_heard = false
	state = State.THREADING
	sound("tv_thread", _drum.position, -8.0)
	_show()
	var tween := create_tween()
	for reel: Node3D in _reels:
		reel.scale = Vector3.ONE * 0.6
		tween.parallel().tween_property(reel, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(1.1)
	tween.tween_callback(func() -> void:
		if state == State.THREADING:
			state = State.PLAY
			_path.show()
			_show())


func length() -> float:
	return float(TapeStock.info(tape).seconds)


func _use_slot(player: Player) -> void:
	var hands := Hands.of(player)
	if TapeStock.is_tape(hands.item):
		var id := TapeStock.name_of(hands.item)
		var old := tape
		hands.discard()
		if not old.is_empty():
			hands.take(TapeStock.make(old))
		load_tape(id)
		fact("tape:" + id)
	else:
		_eject()


func _eject() -> void:
	if tape.is_empty():
		Captions.say(self, "The deck is empty. Bring a tape from the shelves.")
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	Hands.of(player).take(TapeStock.make(tape))
	tape = ""
	time = 0.0
	state = State.STOP
	_voice.quiet()
	sound("tv_clunk", _drum.position, -6.0)
	_show()


func _toggle() -> void:
	if tape.is_empty():
		Captions.say(self, "There is no tape in it.")
		return
	state = State.STOP if state == State.PLAY else State.PLAY
	if state == State.STOP:
		_voice.quiet()
	sound("tv_clunk", _drum.position, -8.0)
	_show()


func _wind_back() -> void:
	if not tape.is_empty():
		state = State.BACK
		_voice.quiet()
		sound("tv_clunk", _drum.position, -8.0)
		_show()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
		_toggle()
	elif event.is_action_pressed(&"forward", true) or event.is_action_pressed(&"back", true):
		if tape.is_empty():
			return
		if state != State.STOP:
			state = State.STOP
			_voice.quiet()
			_show()
		var way := 1.0 if event.is_action_pressed(&"forward", true) else -1.0
		time = clampf(time + way / 15.0, 0.0, length() - 0.01)
		_knob.rotation.y -= way * 0.3
		sound("click", _knob.position, -22.0, 1.4)
		_mark_said()


func _process(delta: float) -> void:
	var shuttle := _station.stick().x
	speed = 0.0
	if not tape.is_empty():
		if absf(shuttle) > 0.2:
			speed = shuttle * 6.0
			_voice.quiet()
		elif state == State.PLAY:
			speed = 1.0
		elif state == State.BACK:
			speed = -WIND
	if speed != 0.0:
		time += speed * delta
		if speed == 1.0:
			_speak()
		else:
			_mark_said()
		if time >= length():
			time = length() - 0.01
			if speed == 1.0:
				state = State.BACK
				_heard = true
		elif time <= 0.0:
			time = 0.0
			_said = 0
			if state == State.BACK:
				state = State.PLAY
				_show()
		var turn := delta * (2.4 if speed == 1.0 else speed * 2.0)
		_reels[0].rotate_object_local(Vector3.BACK, -turn)
		_reels[1].rotate_object_local(Vector3.BACK, -turn)
		_drum.rotate_object_local(Vector3.BACK, -delta * 16.0)
		_size_packs()
	if absf(shuttle) > 0.2:
		_knob.rotation.y = lerpf(_knob.rotation.y, -shuttle * 1.6, 1.0 - exp(-8.0 * delta))
	_picture.tape = tape if state != State.THREADING else "blank"
	_picture.time = time
	_picture.speed = speed
	_whir.pitch_scale = clampf(0.85 + absf(speed) * 0.15, 0.85, 2.0)
	if (speed != 0.0) != _whir.playing:
		if speed != 0.0:
			_whir.play()
		else:
			_whir.stop()
	_counter.text = "--:--" if tape.is_empty() else "%02d:%02d:%02d" % [int(time) / 60, int(time) % 60, int(fmod(time, 1.0) * 30.0)]


## The words on a tape, once. They are not spoken again when it repeats.
func _speak() -> void:
	if _heard:
		return
	var now := TapeStock.resolve(tape, time)
	var lines: Array = TapeStock.info(now[0]).get("lines", [])
	for i: int in lines.size():
		if now[1] >= lines[i][0] and now[1] < lines[i][0] + 0.5 and _said != hash([now[0], i]):
			_said = hash([now[0], i])
			_voice.speak("tv_tapes/" + String(lines[i][1]))


func _mark_said() -> void:
	_said = 0
	_heard = false


func _size_packs() -> void:
	var share := clampf(time / length(), 0.0, 1.0)
	for side: int in 2:
		var held := 1.0 - share if side == 0 else share
		var radius := sqrt(lerpf(HUB * HUB, FULL * FULL, 0.06 + held * 0.9))
		_packs[side].scale = Vector3(radius, 1.0, radius)


func _show() -> void:
	var has_tape := not tape.is_empty()
	for reel: Node3D in _reels:
		reel.visible = has_tape
	_path.visible = has_tape and state != State.THREADING
	_slot.prompt = "Take the tape off" if has_tape else "Thread a tape"
	_play.prompt = "Stop" if state == State.PLAY else "Play"
	_title.text = String(TapeStock.info(tape).title) if has_tape else "NO TAPE"
	for i: int in 3:
		_lamps[i].visible = [state == State.PLAY, state == State.BACK, not has_tape][i]
	_size_packs()


func _make_reel(at: Vector3) -> Node3D:
	var reel := pivot(at)
	var pack := cylinder(1.0, 0.026, Vector3.ZERO, "#3a2418 r0.35", reel)
	pack.rotation.x = PI / 2.0
	_packs.append(pack)
	for i: int in 3: # A clear flange would hide nothing, so three spokes and a rim.
		var spoke := pivot(Vector3(0, 0, 0.018), reel)
		spoke.rotation.z = TAU * i / 3.0
		box(Vector3(0.045, 0.13, 0.004), Vector3(0, 0.1, 0), "#d9cfb8 r0.3 m0.4", spoke)
	part(Shapes.tube(_circle(0.17), 0.006, Blocks.material("#d9cfb8 r0.3 m0.4"), 6), Vector3(0, 0, 0.018), reel)
	cylinder(0.04, 0.05, Vector3(0, 0, 0.01), "#c9652a r0.4", reel).rotation.x = PI / 2.0
	ball(0.012, Vector3(0, 0, 0.036), "chrome", reel)
	return reel


func _circle(radius: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for i: int in 33:
		ring.append(Vector3(cos(TAU * i / 32.0), sin(TAU * i / 32.0), 0) * radius)
	return ring


func _button(place: int, prompt: String, color: String, action: Callable) -> Interactable:
	var at := Vector3(-0.75 + place * 0.18, 0.775, 0.34)
	rounded(Vector3(0.11, 0.03, 0.07), 0.008, at, "#d9cfb8 r0.4")
	var lamp_part := box(Vector3(0.08, 0.004, 0.012), at + Vector3(0, 0.016, -0.018), color + " g2.5")
	_lamps.append(lamp_part)
	return handle(prompt, Vector3(0.14, 0.1, 0.12), at + Vector3(0, 0.02, 0), func(_player: Player) -> void: action.call())
