class_name HauntedOrgan
extends HauntedProp
## The chapel's reed organ. It needs wind: pump the pedals, or run out and see who
## does it for you. The last stop, Vox Nemo, plays the hymn by itself.

## Words on the knob, then the rank: recording, semitones away and loudness.
const STOPS: Array[Array] = [["Diapason\n8 ft", "reed", 0, -9.0], ["Bourdon\n16 ft", "flute", -12, -7.0], ["Melodia\n8 ft", "flute", 0, -8.0], ["Celeste\n4 ft", "reed", 12, -17.0], ["Tremulant", "", 0, 0.0], ["Vox Nemo", "", 0, 0.0]]
const TREMULANT := 4
const NEMO := 5
const KEY_TOP := 0.735
const FRONT := 0.28
const LEAK := 0.07 # Wind lost each second while playing.
const HELP_AFTER := 2.5
const NOTES_WANTED := 8

var keys: HauntedOrganKeys
var voice: HauntedOrganVoice
var seat: HauntedOrganStation
var is_playing := false

var _drawn: Array[bool] = [true, true, false, false, false, false]
var _knobs: Array[Node3D] = []
var _pulls: Array[Interactable] = []
var _treadles: Array[Node3D] = []
var _side := 0
var _helper := false
var _breathless := 0.0
var _played := 0
var _next := 0
var _left := 0.0
var _held: Array = []


func _ready() -> void:
	remember()
	voice = HauntedOrganVoice.new()
	voice.position = Vector3(0, 1.2, 0)
	add_child(voice)
	keys = HauntedOrganKeys.new()
	keys.position = Vector3(-PianoKeys.PITCH, KEY_TOP + 0.012, FRONT - 0.005)
	add_child(keys)
	keys.struck.connect(_on_struck)
	keys.released.connect(voice.let_go)
	seat = HauntedOrganStation.new()
	seat.name = "Station"
	seat.organ = self
	seat.keys = keys
	seat.voice = voice
	seat.position = Vector3(0, KEY_TOP + 0.03, FRONT - 0.08)
	add_child(seat)
	Blocks.add_shape(seat, "Shape", Vector3(1.1, 0.2, 0.3), Vector3.ZERO)
	seat.view = Marker3D.new()
	seat.add_child(seat.view)
	var eye := Vector3(0, 1.36, 0.8) - seat.position
	seat.view.transform = Transform3D(Basis.looking_at(Vector3(0, 0.9, -0.02) - seat.position - eye), eye)
	seat.finished.connect(func() -> void: _helper = is_playing)
	for i: int in STOPS.size():
		_make_stop(i)
	for way: float in [-1.0, 1.0]:
		var treadle := pivot(Vector3(way * 0.2, 0.06, 0.02))
		rounded(Vector3(0.26, 0.02, 0.3), 0.006, Vector3(0, 0.0, 0.16), "haunted_wood", treadle)
		box(Vector3(0.2, 0.006, 0.22), Vector3(0, 0.012, 0.16), "#4a1f2c r0.95", treadle)
		treadle.rotation.x = -0.28
		_treadles.append(treadle)
	words("HARROW & SIGH   REED ORGANS   BRATTLEFORD, VT", 0.014, Vector3(0, 0.875, 0.066), Color("c9a45c"), "serif")
	_lay_out_music()
	_tune_stops()
	set_process(false)


func _lay_out_music() -> void:
	var book := pivot(Vector3(0, 1.29, -0.1))
	book.rotation.x = deg_to_rad(-16.0)
	for way: float in [-1.0, 1.0]:
		box(Vector3(0.2, 0.26, 0.004), Vector3(way * 0.104, 0, 0.012), "#e0d6ba r0.85", book)
		for stave: int in 4:
			var y := 0.07 - stave * 0.055
			for line: int in 5:
				box(Vector3(0.17, 0.0008, 0.0006), Vector3(way * 0.104, y - line * 0.006, 0.0145), "#2a2024 r0.9", book)
			for note: int in 9:
				var at := Vector3(way * 0.104 - 0.07 + note * 0.0175, y - 0.003 * ((note * 5 + stave * 3) % 8), 0.0147)
				box(Vector3(0.0065, 0.005, 0.0006), at, "#2a2024 r0.9", book)
				box(Vector3(0.001, 0.017, 0.0006), at + Vector3(0.0028, 0.008, 0), "#2a2024 r0.9", book)
	words("171.  The Door Is on the Latch", 0.012, Vector3(-0.104, 0.108, 0.0148), Color("2a1c20"), "serif_bold", book)
	HauntedJoin.merge(book, 12.0)


func _make_stop(i: int) -> void:
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-14.0))
	var holder := pivot(Vector3(-0.5 + i * 0.2, 1.0, -0.028))
	holder.basis = tilt
	var knob := pivot(Vector3.ZERO, holder)
	var shaft := cylinder(0.008, 0.06, Vector3(0, 0, 0.0), "#15110f r0.4", knob)
	shaft.rotation.x = PI / 2.0
	var head := lathe([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.04, 0.012), Vector2(0.043, 0.02), Vector2(0.041, 0.026), Vector2(0, 0.026)], Vector3(0, 0, 0.026), "#15110f r0.25", knob)
	head.rotation.x = PI / 2.0
	var face := cylinder(0.038, 0.002, Vector3(0, 0, 0.053), "#e8dfc8 r0.35", knob)
	face.rotation.x = PI / 2.0
	words(STOPS[i][0], 0.0145, Vector3(0, 0, 0.0545), Color("2a1c20") if i != NEMO else Color("7a1f2a"), "serif_bold", knob)
	_knobs.append(knob)
	_pulls.append(handle("", Vector3(0.09, 0.09, 0.1), holder.position + Vector3(0, 0, 0.04), func(_by: Player) -> void: pull_stop(i)))
	_pose_stop(i)


func _pose_stop(i: int) -> void:
	_pulls[i].prompt = ("Push in %s" if _drawn[i] else "Draw %s") % String(STOPS[i][0]).replace("\n", " ")
	_knobs[i].position.z = 0.03 if _drawn[i] else 0.0


## Pulls the stop nearest to a line of sight. False if there is none.
func pull_stop_along(from: Vector3, way: Vector3) -> bool:
	for i: int in _knobs.size():
		var at := _knobs[i].to_global(Vector3(0, 0, 0.05))
		if at.distance_to(from + way * way.dot(at - from)) < 0.05:
			pull_stop(i)
			return true
	return false


func pull_stop(i: int) -> void:
	_drawn[i] = not _drawn[i]
	sound("haunted_trade_slot", _knobs[i].global_position - global_position, -12.0, 0.8)
	_pose_stop(i)
	_tune_stops()
	if i == NEMO:
		if _drawn[NEMO]:
			_start_tune()
		else:
			_stop_tune()


func _tune_stops() -> void:
	voice.drawn.clear()
	for i: int in TREMULANT:
		if _drawn[i]:
			voice.drawn.append([STOPS[i][1], STOPS[i][2], STOPS[i][3]])
	voice.tremulant = _drawn[TREMULANT]


func _on_struck(note: int, force: float) -> void:
	if voice.drawn.is_empty():
		Captions.say(self, "No stops are drawn.")
		return
	voice.strike(note, force)
	set_process(true)
	_played += 1
	if _played == NOTES_WANTED:
		HauntedService.finish(self, "organ")


## One push of a foot.
func pump() -> void:
	_side = 1 - _side
	voice.wind = minf(voice.wind + 0.3, 1.0)
	sound("haunted_trade_treadle", Vector3(0, 0.1, 0.2), -16.0, randf_range(0.9, 1.1))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_treadles[_side], ^"rotation:x", 0.02, 0.28)
	tween.tween_property(_treadles[_side], ^"rotation:x", -0.28, 0.45)


func _process(delta: float) -> void:
	if voice.sounding() > 0:
		voice.wind = maxf(voice.wind - LEAK * delta, 0.0)
	if voice.wind <= 0.02 and not _helper:
		if _breathless == 0.0:
			sound("haunted_trade_wind_out", Vector3(0, 1.0, 0), -10.0)
		_breathless += delta
		if _breathless > HELP_AFTER:
			_helper = true
			Captions.say(self, "Somebody has started to work the pedals.")
	else:
		_breathless = 0.0
	if _helper and voice.wind < 0.75:
		pump()
	if is_playing:
		_left -= delta
		if _left <= 0.0:
			_play_next()
	elif seat.player == null and voice.sounding() == 0:
		set_process(false)


# --- The hymn


func _start_tune() -> void:
	is_playing = true
	_helper = true
	_next = 0
	_left = 0.8
	if voice.drawn.is_empty():
		pull_stop(0)
	set_process(true)


func _stop_tune() -> void:
	is_playing = false
	_helper = false
	_let_go()
	if _drawn[NEMO]:
		_drawn[NEMO] = false
		_pose_stop(NEMO)


func _let_go() -> void:
	for note: int in _held:
		keys.release(note)
	_held.clear()


func _play_next() -> void:
	var tune: Dictionary = HauntedService.data().tune
	_let_go()
	if _next >= (tune.notes as Array).size():
		_stop_tune()
		return
	var chord: Array = tune.notes[_next]
	_next += 1
	_left = float(chord[0]) * float(tune.beat)
	for note: float in chord[1]:
		keys.press(int(note))
		_held.append(int(note))


func capture() -> Variant:
	return _drawn.slice(0, NEMO)


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), NEMO):
		_drawn[i] = bool(state[i])
		_pose_stop(i)
	_tune_stops()
