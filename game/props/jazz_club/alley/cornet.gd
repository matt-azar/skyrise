class_name LullAlleyCornet
extends Prop
## A battered cornet left on a crate. The alley makes anybody sound good, and gives each note back
## twice. Stop for a breath, and the window across the way answers: note for note at first, and
## then with ideas of its own.

const HINT := "[1] to [9]  Blow, and hold      Stop, and listen      [Esc]  Put it down"
const NOTES: Array[int] = [58, 61, 63, 64, 65, 68, 70, 73, 75] # A blues scale in B flat.
const LOWEST := 55
const STEP := 4
const REST := 1.5 # A breath, before the answer.
const MOST := 16
const ECHOES: Array[Vector2] = [Vector2(0.24, -11.0), Vector2(0.52, -18.0)] # Seconds later, how much softer.
const BELL := Vector3(0.0, 0.62, 0.05)
const LYING := Vector3(0, 0.622, 0)

var turns := 0

var _station: PropStation
var _horn: Node3D
var _valves: Array[MeshInstance3D] = []
var _players: Array[AudioStreamPlayer3D] = []
var _down := -1 # Which of NOTES is sounding.
var _phrase: Array = []
var _started := 0.0
var _clock := 0.0
var _quiet := 0.0
var _answering := 0.0
var _last_answer: Array[int] = []


func _ready() -> void:
	remember()
	_horn = pivot(LYING)
	_build(_horn)
	for i: int in 3: # The note, and the walls saying it again.
		var speaker := AudioStreamPlayer3D.new()
		speaker.bus = Sounds.ROOM_BUS
		speaker.unit_size = 4.0
		speaker.max_distance = 30.0
		speaker.position = [Vector3(0, 1.4, 0.4), Vector3(4.5, 2.5, 4.0), Vector3(-4.0, 3.5, 2.0)][i]
		add_child(speaker)
		_players.append(speaker)
	_station = station("Pick up the cornet", HINT, Vector3(0.5, 0.2, 0.3), Vector3(0, 0.66, 0), Vector3(0.0, 1.62, 0.55), Vector3(0.1, 2.1, 4.5))
	_station.field_of_view = 62.0
	_station.began.connect(func() -> void:
		_phrase.clear()
		_answering = 0.0
		_lift(true)
		set_process(true))
	_station.finished.connect(func() -> void:
		_let_go()
		_lift(false)
		set_process(false))
	_station.pressed.connect(_on_pressed)
	set_process(false)


func _build(on: Node3D) -> void:
	var gold := "#b08a46 r0.34 m0.85"
	var bell := part(Shapes.lathe(PackedVector2Array([Vector2(0.006, 0.0), Vector2(0.0085, 0.12), Vector2(0.013, 0.2), Vector2(0.024, 0.255), Vector2(0.044, 0.288), Vector2(0.06, 0.3), Vector2(0.061, 0.302), Vector2(0.043, 0.292), Vector2(0.022, 0.258), Vector2(0.0, 0.2)]), Blocks.material(gold), 26), Vector3(0, 0.045, -0.02), on)
	bell.rotation.z = -PI / 2.0
	var tubes: Array[Array] = [
		[Vector3(0.0, 0.045, -0.02), Vector3(-0.09, 0.045, -0.02), Vector3(-0.12, 0.03, -0.02), Vector3(-0.12, 0.0, -0.01), Vector3(-0.09, -0.015, 0.0), Vector3(0.05, -0.015, 0.0)],
		[Vector3(-0.27, 0.045, 0.02), Vector3(0.09, 0.045, 0.02), Vector3(0.125, 0.03, 0.02), Vector3(0.125, 0.0, 0.01), Vector3(0.09, -0.015, 0.0), Vector3(0.03, -0.015, 0.0)],
		[Vector3(0.03, 0.01, 0.0), Vector3(0.03, 0.01, 0.05), Vector3(0.055, 0.01, 0.062), Vector3(0.08, 0.01, 0.05), Vector3(0.08, 0.01, 0.0)],
	]
	for path: Array in tubes:
		part(Shapes.tube(PackedVector3Array(path), 0.0062, Blocks.material(gold), 9), Vector3.ZERO, on)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.005, 0), Vector2(0.006, 0.03), Vector2(0.012, 0.055), Vector2(0.0135, 0.06), Vector2(0.009, 0.06), Vector2(0.003, 0.045)]), Blocks.material("#c9c8c4 r0.25 m1"), 16), Vector3(-0.255, 0.045, 0.02), on).rotation.z = PI / 2.0
	for i: int in 3:
		var x := -0.035 + i * 0.026
		part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.045), Vector2(0.0105, -0.045), Vector2(0.0115, -0.04), Vector2(0.0115, 0.055), Vector2(0.0125, 0.056), Vector2(0.0125, 0.066), Vector2(0, 0.068)]), Blocks.material("#c9c8c4 r0.28 m1"), 14), Vector3(x, 0.01, 0.0), on)
		_valves.append(part(Shapes.lathe(PackedVector2Array([Vector2(0.002, 0), Vector2(0.002, 0.018), Vector2(0.0075, 0.019), Vector2(0.0075, 0.023), Vector2(0, 0.024)]), Blocks.material("#e6dabd r0.25"), 12), Vector3(x, 0.076, 0.0), on))


func _lift(up: bool) -> void:
	var held := Transform3D(Basis.from_euler(Vector3(0.12, -PI / 2.0 + 0.12, 0.0)), Vector3(0.05, 1.5, 0.87))
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_horn, ^"transform", held if up else Transform3D(Basis.IDENTITY, LYING), 0.4)
	sound("click", LYING, -14.0, 0.6)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or key.echo:
		return
	var which := key.keycode - KEY_1
	if which < 0 or which >= NOTES.size():
		return
	if key.pressed:
		blow(which)
	elif which == _down:
		_let_go()


func blow(which: int) -> void:
	if _answering > 0.0: # Two at once is allowed. It just isn't remembered.
		_phrase.clear()
	elif _phrase.is_empty():
		_started = _clock
	_finish_note()
	_down = which
	_quiet = 0.0
	if _answering <= 0.0 and _phrase.size() < MOST:
		_phrase.append([NOTES[which], _clock - _started, 0.0])
	_say(0, NOTES[which], 0.0)
	for i: int in ECHOES.size():
		create_tween().tween_callback(_say.bind(i + 1, NOTES[which], ECHOES[i].y)).set_delay(ECHOES[i].x)
	var fingers: Array = [[], [0, 1], [0], [1], [], [0], [], [1], [0]][which]
	for i: int in 3:
		create_tween().tween_property(_valves[i], ^"position:y", 0.062 if i in fingers else 0.076, 0.05)


func _say(place: int, note: int, volume: float) -> void:
	var speaker := _players[place]
	var from := clampi(roundi((note - LOWEST) / float(STEP)), 0, 6) * STEP + LOWEST
	speaker.stream = Sounds.stream("jazz_alley_cornet_%d" % from)
	speaker.pitch_scale = 2.0 ** ((note - from) / 12.0)
	speaker.volume_db = volume
	speaker.set_meta(&"note", note)
	speaker.play()


func _hush(place: int, note: int) -> void:
	var speaker := _players[place]
	if speaker.playing and int(speaker.get_meta(&"note", 0)) == note:
		create_tween().tween_property(speaker, ^"volume_db", -45.0, 0.12 + 0.1 * place)


func _finish_note() -> void:
	if _down >= 0 and not _phrase.is_empty() and is_zero_approx(_phrase[-1][2]):
		_phrase[-1][2] = _clock - _started - float(_phrase[-1][1])


func _let_go() -> void:
	if _down < 0:
		return
	_finish_note()
	var note := NOTES[_down]
	_hush(0, note)
	for i: int in ECHOES.size():
		create_tween().tween_callback(_hush.bind(i + 1, note)).set_delay(ECHOES[i].x)
	_down = -1
	for valve: MeshInstance3D in _valves:
		create_tween().tween_property(valve, ^"position:y", 0.076, 0.08)


func _process(delta: float) -> void:
	_clock += delta
	if _answering > 0.0:
		_answering -= delta
		return
	if _down >= 0 or _phrase.is_empty():
		_quiet = 0.0
		return
	_quiet += delta
	if _quiet >= REST:
		if _phrase.size() >= 2:
			_reply()
		_phrase.clear()


func _reply() -> void:
	var window := LullAlleyWindow.of(self)
	if window == null:
		return
	var pitches: Array[int] = []
	for sung: Array in _phrase:
		pitches.append(int(sung[0]))
	if pitches == _last_answer and turns > 1: # The player gave back what the window made of it.
		window.applaud()
		Captions.say(self, "(A palm on a window sill, six times.)")
		_last_answer = []
		_answering = 2.0
		return
	var said := changed(_phrase, turns)
	_last_answer.clear()
	for sung: Array in said:
		_last_answer.append(int(sung[0]))
	turns += 1
	window.answer(said)
	window.stir()
	_answering = float(said[-1][1]) + float(said[-1][2]) + 0.4
	if turns == 1:
		Captions.say(self, "(Across the way, somebody plays it back.)")
	elif turns == 2:
		Captions.say(self, "(And has a suggestion.)")
	fact("jazz_alley_duet")
	var club := Lull.of(self)
	if club != null:
		club.tell(&"alley_duet", {"turns": turns})


## What the window makes of a phrase of [note, start, seconds]. The first answer, and every
## fifth, is the phrase itself.
static func changed(phrase: Array, turn: int) -> Array:
	var said := phrase.duplicate(true)
	match turn % 5:
		1: # A new last word.
			said[-1][0] = _moved(said[-1][0], 2)
			said[-1][2] = maxf(float(said[-1][2]) * 1.6, 0.6)
		2: # Long notes get a turn in them.
			var turned: Array = []
			for sung: Array in said:
				var long := float(sung[2])
				if long < 0.34:
					turned.append(sung)
					continue
				var bit := minf(long / 4.0, 0.14)
				turned.append([sung[0], sung[1], bit])
				turned.append([_moved(sung[0], 1), float(sung[1]) + bit, bit])
				turned.append([sung[0], float(sung[1]) + bit * 2.0, long - bit * 2.0])
			said = turned
			if said.size() == phrase.size():
				said.append([_moved(said[-1][0], -1), float(said[-1][1]) + float(said[-1][2]) + 0.05, 0.7])
		3: # Backward.
			for i: int in said.size():
				said[i][0] = phrase[phrase.size() - 1 - i][0]
			if said[-1][0] != 58:
				said.append([58, float(said[-1][1]) + float(said[-1][2]) + 0.05, 0.8])
		4: # Higher, and home again.
			for i: int in said.size():
				said[i][0] = _moved(phrase[i][0], 2)
			said[-1][0] = 70
	return said


static func _moved(note: int, steps: int) -> int:
	var at := NOTES.find(note)
	return NOTES[clampi(at + steps, 0, NOTES.size() - 1)]


func capture() -> Variant:
	return turns


func restore(state: Variant) -> void:
	turns = int(state)
