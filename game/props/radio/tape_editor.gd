extends Prop
## The tape editing bench. An interview hangs on hooks in eight pieces. They
## splice together in any order, at any speed and either way round, and the
## result plays here, goes out on the air, or leaves in the player's hands.

const RATE := 22050
const SPEEDS: Dictionary[int, float] = {-1: 0.72, 0: 1.0, 1: 1.38}
const PITCH := 0.165
const HOOKS := Vector3(0, 1.845, -0.335)
const RAIL := Vector3(0, 0.915, 0.2)
const RAIL_LEAN := -0.75
const REELS: Array[Vector3] = [Vector3(-0.33, 1.2, -0.055), Vector3(0.05, 1.2, -0.055)]
const METER := Vector3(0.44, 1.235, -0.05)
const HINT := "[1]-[8]  Splice a cut in or out      [A] [D]  Choose      [Space]  Play      [Enter]  Take the tape"
## Silence between cuts, and before the one that nobody recorded.
const GAP := 0.06
const PAUSE := 1.7
const GHOST := 9

## What is on the tape, in order: {"clip": 1 to 9, "speed": -1 to 1, "back": bool}.
var cuts: Array[Dictionary] = [{"clip": 6, "speed": 0, "back": false}, {"clip": 4, "speed": 0, "back": false}]
var chosen := 0
var on_air := false
## True once the ninth cut has been heard. It hangs on the last hook after that.
var found := false
var playing := false

var _station: PropStation
var _speaker: AudioStreamPlayer3D
var _reel_noise: AudioStreamPlayer3D
var _cards: Array[Node3D] = []
var _marks: Array[Label3D] = []
var _reels: Array[Node3D] = []
var _pointer: Node3D
var _needle: Node3D
var _counter: Label3D
var _air_light: MeshInstance3D
var _air_lever: Node3D
var _air_handle: Interactable
var _tape: Dictionary = {}
var _elapsed := 0.0
var _cue := -1
var _spin := 0.0

static var _sounds: Dictionary[String, PackedByteArray] = {}


func _ready() -> void:
	remember()
	add_to_group(RadioNews.WATCHED)
	_station = station("Edit the tape", HINT, Vector3(1.6, 1.0, 0.5), Vector3(-0.05, 1.42, -0.05),
			Vector3(-0.04, 1.4, 0.86), Vector3(-0.04, 1.24, -0.3))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_refresh)
	_station.finished.connect(_refresh)
	_speaker = AudioStreamPlayer3D.new()
	_speaker.bus = Sounds.ROOM_BUS
	_speaker.unit_size = 4.0
	_speaker.max_distance = 20.0
	_speaker.position = Vector3(-0.62, 1.1, 0)
	add_child(_speaker)
	_reel_noise = loop("loop_radio_news_reels", REELS[0], -20.0, 6.0)
	for i: int in GHOST:
		_make_card(i + 1)
	for at: Vector3 in REELS:
		_reels.append(_make_reel(at))
	_pointer = pivot(Vector3.ZERO)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.014, -0.012), Vector2(0.014, -0.012), Vector2(0, 0.012)]), 0.006, Blocks.material("#ffb04a g2")), Vector3.ZERO, _pointer)
	_make_panel()
	lamp(Vector3(-0.83, 1.33, 0.12), Color("ffc070"), 0.8, 2.6)
	_refresh(true)
	set_process(false)


func room_says() -> String:
	return "" if cuts.is_empty() else "tape"


func capture() -> Variant:
	return {"cuts": cuts, "on_air": on_air, "found": found}


func restore(state: Variant) -> void:
	cuts.clear()
	for cut: Dictionary in state.cuts:
		cuts.append({"clip": int(cut.clip), "speed": int(cut.speed), "back": bool(cut.back)})
	on_air = bool(state.on_air)
	found = bool(state.found)
	_refresh(true)


## Splices a cut onto the end of the tape, or hangs it back on its hook.
func toggle(clip: int) -> void:
	if clip == GHOST and not found:
		return
	stop()
	var at := _place_of(clip)
	if at >= 0:
		cuts.remove_at(at)
		sound("radio_tear", RAIL, -20.0, 1.6)
		chosen = clampi(chosen, 0, maxi(cuts.size() - 1, 0))
	else:
		cuts.append({"clip": clip, "speed": 0, "back": false})
		chosen = cuts.size() - 1
		sound("radio_splice", RAIL, -8.0)
	_refresh()


func move(step: int) -> void:
	var to := chosen + step
	if cuts.is_empty() or to < 0 or to >= cuts.size():
		return
	stop()
	var cut := cuts[chosen]
	cuts[chosen] = cuts[to]
	cuts[to] = cut
	chosen = to
	sound("radio_splice", RAIL, -10.0, 1.1)
	_refresh()


func change_speed(step: int) -> void:
	if cuts.is_empty():
		return
	stop()
	cuts[chosen].speed = clampi(int(cuts[chosen].speed) + step, -1, 1)
	sound("click", RAIL, -10.0, 1.0 + 0.2 * step)
	_refresh()


func turn_over() -> void:
	if cuts.is_empty():
		return
	stop()
	cuts[chosen].back = not cuts[chosen].back
	sound("radio_splice", RAIL, -10.0, 0.9)
	_refresh()


func set_air(now: bool) -> void:
	stop()
	on_air = now
	sound("breaker", Vector3(0.93, 1.0, 0.1), -12.0, 1.5)
	_refresh()


## True if the tape is in the order it was said in, at its own speed.
func is_uncut() -> bool:
	var wanted: Array = RadioNews.data().uncut
	if cuts.size() != wanted.size():
		return false
	for i: int in cuts.size():
		if cuts[i].clip != int(wanted[i]) or cuts[i].speed != 0 or cuts[i].back:
			return false
	return true


## What the tape says, as a sentence.
func words_of(count := cuts.size()) -> String:
	var said := PackedStringArray()
	for cut: Dictionary in cuts.slice(0, count):
		said.append(_words(cut))
	return _sentence(said)


## Joins the cuts into one recording, with the time that each starts.
func make_tape() -> Dictionary:
	var sound_so_far := PackedByteArray()
	var cues: Array[Array] = []
	var number := ""
	for i: int in cuts.size():
		cues.append([sound_so_far.size() / 2.0 / RATE, words_of(i + 1)])
		sound_so_far.append_array(_recording(cuts[i]))
		sound_so_far.resize(sound_so_far.size() + int(GAP * RATE) * 2)
		number += str(cuts[i].clip)
	var uncut := is_uncut()
	if uncut:
		sound_so_far.resize(sound_so_far.size() + int(PAUSE * RATE) * 2)
		cues.append([sound_so_far.size() / 2.0 / RATE, Voice.text_of(_line(GHOST))])
		sound_so_far.append_array(_recording({"clip": GHOST, "speed": 0, "back": false}))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = sound_so_far
	var words_said := words_of()
	if uncut:
		words_said += " " + Voice.text_of(_line(GHOST))
	return {"id": "tape:cut_" + number, "stream": stream, "cues": cues, "words": words_said,
			"seconds": sound_so_far.size() / 2.0 / RATE, "ghost": uncut}


func play_tape() -> void:
	if cuts.is_empty():
		Captions.say(self, "Nothing is on the tape yet.")
		return
	_tape = make_tape()
	_elapsed = 0.0
	_cue = -1
	playing = true
	sound("radio_tape_button", REELS[1], -4.0)
	_reel_noise.play()
	var air := RadioAir.on(self)
	if on_air and air != null:
		air.play(RadioAir.Channel.CART, _tape.stream, &"tape", _tape.id, _speaker.global_position)
	else:
		_speaker.stream = _tape.stream
		_speaker.play()
	set_process(true)


func stop() -> void:
	if not playing:
		return
	playing = false
	_speaker.stop()
	_reel_noise.stop()
	sound("radio_tape_button", REELS[1], -6.0, 0.85)
	var air := RadioAir.on(self)
	if air != null and air.speaker(RadioAir.Channel.CART).stream == _tape.stream:
		air.stop(RadioAir.Channel.CART)
	_light_card(-1)


func take_tape(player: Player) -> void:
	if cuts.is_empty():
		Captions.say(self, "Nothing is on the tape yet.")
		return
	stop()
	var tape := make_tape()
	var held := Held.new(StringName(String(tape.id)), "Tape, %d cut%s" % [cuts.size(), "" if cuts.size() == 1 else "s"], Vector3(0.19, 0.03, 0.19))
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.2, -0.24, -0.45))
	held.data = {"stream": tape.stream, "words": tape.words, "cues": tape.cues, "seconds": tape.seconds}
	_reel_shape(held, 0.09, 0.07)
	words("PETRAKIS", 0.014, Vector3(0, 0.0165, 0.056), RadioNews.INK, "hand", held).rotation.x = -PI / 2.0
	sound("radio_tear", REELS[1], -14.0, 1.4)
	_station.leave()
	Hands.of(player).take(held)


func _on_pressed(event: InputEvent) -> void:
	var clip := Captions.picked(event) + 1
	if clip > 0:
		toggle(clip)
		return
	var key := event as InputEventKey
	if key != null:
		if not key.pressed or key.echo:
			return
		match key.physical_keycode:
			KEY_Q: move(-1)
			KEY_E: move(1)
			KEY_W, KEY_UP: change_speed(1)
			KEY_S, KEY_DOWN: change_speed(-1)
			KEY_A, KEY_LEFT: _choose(-1)
			KEY_D, KEY_RIGHT: _choose(1)
			KEY_R: turn_over()
			KEY_T: set_air(not on_air)
			KEY_ENTER, KEY_KP_ENTER: take_tape(_station.player)
			KEY_SPACE: _play_or_stop()
	elif event.is_action_pressed(&"fire"):
		_play_or_stop()
	elif event.is_action_pressed(&"left"):
		_choose(-1)
	elif event.is_action_pressed(&"right"):
		_choose(1)


func _play_or_stop() -> void:
	if playing:
		stop()
	else:
		play_tape()


func _choose(step: int) -> void:
	if cuts.is_empty():
		return
	chosen = clampi(chosen + step, 0, cuts.size() - 1)
	sound("click", RAIL, -18.0, 1.4)
	_refresh()


func _process(delta: float) -> void:
	if playing:
		_elapsed += delta
		var cues: Array = _tape.cues
		if _cue + 1 < cues.size() and _elapsed >= float(cues[_cue + 1][0]):
			_cue += 1
			var until: float = cues[_cue + 1][0] if _cue + 1 < cues.size() else float(_tape.seconds) + 3.5
			var player := get_tree().get_first_node_in_group(&"player") as Node3D
			if player != null and (on_air or player.global_position.distance_to(global_position) < 9.0):
				Captions.say(self, String(cues[_cue][1]), until - _elapsed + 0.6)
			_light_card(_cue)
		if _elapsed >= float(_tape.seconds) + 0.4:
			var heard_ghost: bool = _tape.ghost
			stop()
			if heard_ghost and not found:
				found = true
				fact("radio_ninth_cut")
				_refresh()
	_spin = move_toward(_spin, 1.0 if playing else 0.0, delta * 2.2)
	for reel: Node3D in _reels:
		reel.rotation.z -= _spin * delta * 3.4
	var loud := _loudness() if playing else 0.0
	_needle.rotation.z = lerpf(_needle.rotation.z, lerpf(0.75, -0.75, loud), 1.0 - exp(-14.0 * delta))
	_counter.text = "%d:%04.1f" % [int(_elapsed) / 60, fmod(_elapsed, 60.0)]
	if not playing and _spin <= 0.0 and absf(_needle.rotation.z - 0.75) < 0.01:
		set_process(false)


func _loudness() -> float:
	var data := (_tape.stream as AudioStreamWAV).data
	var from := int(_elapsed * RATE)
	var top := 0
	for i: int in 24:
		var at := (from + i * 37) * 2
		if at + 1 < data.size():
			top = maxi(top, absi(data.decode_s16(at)))
	return clampf(top / 32768.0 * 2.4, 0.0, 1.0)


func _place_of(clip: int) -> int:
	for i: int in cuts.size():
		if cuts[i].clip == clip:
			return i
	return -1


static func _line(clip: int) -> String:
	return String(RadioNews.data().clips[clip - 1].line)


static func _words(cut: Dictionary) -> String:
	var said := Voice.text_of(_line(cut.clip))
	if not cut.back:
		return said
	var turned := ""
	for i: int in said.length():
		turned = said[i] + turned
	return turned.lstrip(",.").to_lower()


static func _sentence(said: PackedStringArray) -> String:
	var text := ""
	for part_of: String in said:
		var ended := text.is_empty() or text.ends_with(".")
		text += ("" if text.is_empty() else " ") + (part_of[0].to_upper() + part_of.substr(1) if ended else part_of)
	text = text.rstrip(",. ")
	return text + "." if not text.is_empty() else ""


## A cut's sound at its speed, forward or backward, as plain samples.
static func _recording(cut: Dictionary) -> PackedByteArray:
	var key := "%d %d %s" % [cut.clip, cut.speed, cut.back]
	if _sounds.has(key):
		return _sounds[key]
	var bytes := PackedByteArray()
	var path := Voice.RECORDINGS + _line(cut.clip) + ".ogg"
	if not ResourceLoader.exists(path):
		bytes.resize(RATE * 3)
		return bytes
	var stream := load(path) as AudioStream
	var speed := SPEEDS[int(cut.speed)]
	var count := int(stream.get_length() / speed * RATE)
	var playback := stream.instantiate_playback()
	playback.start(0.0)
	var frames := playback.mix_audio(speed * AudioServer.get_mix_rate() / RATE, count)
	playback.stop()
	bytes.resize(frames.size() * 2)
	var last := frames.size() - 1
	for i: int in frames.size():
		var frame := frames[last - i if cut.back else i]
		bytes.encode_s16(i * 2, clampi(int(frame.x * 32767.0), -32768, 32767))
	_sounds[key] = bytes
	return bytes


## Moves every card to its hook or its place on the rail.
func _refresh(instant := false) -> void:
	for clip: int in range(1, GHOST + 1):
		var card := _cards[clip - 1]
		var place := _place_of(clip)
		var goal := Transform3D(Basis.IDENTITY, HOOKS + Vector3((clip - 5) * PITCH, -0.045, 0.012))
		if place >= 0:
			var lifted := 0.012 if place == chosen and _station.in_use() else 0.0
			goal = Transform3D(Basis(Vector3.RIGHT, RAIL_LEAN), RAIL + Vector3((place - 4) * PITCH, 0.02 + lifted, 0.02))
			var cut := cuts[place]
			_marks[clip - 1].text = ["SLOW", "", "FAST"][int(cut.speed) + 1] + (" " if cut.speed != 0 and cut.back else "") + ("BACKWARD" if cut.back else "")
		else:
			_marks[clip - 1].text = ""
		(card.get_node(^"Tail") as Node3D).visible = place < 0
		card.visible = clip != GHOST or found
		if instant or not is_inside_tree():
			card.transform = goal
		elif not card.transform.is_equal_approx(goal):
			create_tween().tween_property(card, "transform", goal, 0.22).set_trans(Tween.TRANS_SINE)
	_pointer.visible = not cuts.is_empty() and _station.in_use()
	_pointer.transform = Transform3D(Basis(Vector3.RIGHT, RAIL_LEAN), RAIL + Vector3((chosen - 4) * PITCH, -0.028, 0.05))
	_air_light.mesh.surface_set_material(0, Blocks.material("#ff3018 g2.6" if on_air else "#4a1510 r0.3"))
	_air_lever.rotation.x = -0.5 if on_air else 0.5
	_air_handle.prompt = "Switch off the air" if on_air else "Switch to send to air"


func _light_card(place: int) -> void:
	for clip: int in range(1, GHOST + 1):
		var lit := place >= 0 and _place_of(clip) == place
		(_cards[clip - 1].get_node(^"Face") as MeshInstance3D).material_override = Blocks.material("#ffd890 g0.9") if lit else null


func _make_card(clip: int) -> void:
	var card := pivot(HOOKS)
	_cards.append(card)
	var face := box(Vector3(0.152, 0.056, 0.002), Vector3.ZERO, "#efe6cc r0.8", card)
	face.name = "Face"
	var tint: String = ["#b8532a", "#1f4a4c", "#c89030"][clip % 3] if clip < GHOST else "#efe6cc"
	box(Vector3(0.152, 0.009, 0.0024), Vector3(0, 0.0235, 0), tint + " r0.7", card)
	if clip < GHOST:
		words(str(clip), 0.034, Vector3(-0.061, -0.004, 0.0016), RadioNews.RED, "sign", card)
		var title := words(RadioNews.data().clips[clip - 1].name, 0.021, Vector3(0.011, -0.001, 0.0016), RadioNews.INK, "typed", card)
		title.width = 200.0
	else:
		words("9", 0.042, Vector3(0, -0.004, 0.0016), RadioNews.INK, "hand", card)
	_marks.append(words("", 0.0135, Vector3(0.011, -0.0205, 0.0016), RadioNews.RED, "sign", card))
	var tail := pivot(Vector3(0, -0.028, -0.002), card)
	tail.name = "Tail"
	var long: float = [0.2, 0.15, 0.21, 0.19, 0.12, 0.16, 0.18, 0.2, 0.23][clip - 1]
	box(Vector3(0.011, long, 0.0008), Vector3(0.0, -long / 2.0, 0), "#4a2a1a r0.25", tail)


func _make_reel(at: Vector3) -> Node3D:
	var reel := pivot(at)
	var flat := pivot(Vector3.ZERO, reel)
	flat.rotation.x = PI / 2.0
	_reel_shape(flat, 0.132, 0.1)
	return reel


## An aluminum reel with three windows, lying flat, and brown tape between.
func _reel_shape(parent: Node3D, radius: float, tape: float) -> void:
	cylinder(tape, 0.009, Vector3(0, 0.007, 0), "#3a2014 r0.35", parent)
	cylinder(radius, 0.0015, Vector3(0, 0.001, 0), "#8a8c8c r0.35 m0.7", parent)
	var rim: Array[Vector2] = [Vector2(radius * 0.88, 0.0132), Vector2(radius, 0.0132), Vector2(radius, 0.0148), Vector2(radius * 0.88, 0.0148), Vector2(radius * 0.88, 0.0132)]
	lathe(rim, Vector3.ZERO, "#c4c6c4 r0.3 m0.7", parent)
	cylinder(radius * 0.34, 0.0024, Vector3(0, 0.014, 0), "#c4c6c4 r0.3 m0.7", parent)
	cylinder(radius * 0.14, 0.01, Vector3(0, 0.018, 0), "metal_dark", parent)
	for i: int in 3:
		var arm := pivot(Vector3.ZERO, parent)
		arm.rotation.y = TAU * i / 3.0
		box(Vector3(radius * 0.3, 0.0018, radius * 0.66), Vector3(0, 0.014, radius * 0.6), "#c4c6c4 r0.3 m0.7", arm)


func _make_panel() -> void:
	words("REMOVE NOTHING", 0.012, Vector3(-0.14, 1.012, -0.058), Color("6a6050"), "sign")
	words("VU", 0.018, METER + Vector3(0, -0.022, 0.004), RadioNews.INK, "sign")
	_needle = pivot(METER + Vector3(0, -0.034, 0.005))
	box(Vector3(0.002, 0.066, 0.001), Vector3(0, 0.033, 0), "#a03018 r0.4", _needle)
	_needle.rotation.z = 0.75
	_counter = words("0:00.0", 0.03, Vector3(0.44, 1.115, -0.047), Color("ffb04a"), "terminal")
	var keys := words("1 - 8     SPLICE\nA  D      CHOOSE\nQ  E      MOVE\nW  S      SPEED\nR          FLIP IT\nSPACE   PLAY\nT          TO AIR\nENTER   TAKE IT", 0.0205, Vector3(0.605, 1.255, -0.046), RadioNews.INK, "typed")
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	keys.position.x = 0.545
	keys.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words("W. PETRAKIS, NIGHT SUPERINTENDENT", 0.03, Vector3(0, 1.965, -0.325), Color("f0dca8"), "sign")
	words("SEND TO AIR", 0.022, Vector3(0.93, 1.005, 0.095), Color("f0dca8"), "sign")
	_air_light = ball(0.02, Vector3(0.93, 1.05, 0.092), "#4a1510 r0.3")
	_air_lever = pivot(Vector3(0.93, 0.95, 0.09))
	cylinder(0.007, 0.05, Vector3(0, 0, 0.025), "chrome", _air_lever).rotation.x = PI / 2.0
	ball(0.012, Vector3(0, 0, 0.052), "#b8532a r0.3", _air_lever)
	_air_handle = handle("", Vector3(0.22, 0.26, 0.1), Vector3(0.93, 1.0, 0.12), func(_player: Player) -> void: set_air(not on_air))
