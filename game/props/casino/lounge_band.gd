class_name CasinoLoungeBand
extends Prop
## The Tail Light Trio: a reel of tape in a walnut box, wired to the instruments on the stage.
## They play themselves in time with it. When the player takes one over, the tape leaves that
## part out, and the rest of the trio plays on.

const PATH := "res://data/casino/lounge_set.json"
const ORDER: Array[String] = ["tail_light", "slow_fuse", "two_miles"]
const STEMS: Array[String] = ["vibes", "bass", "drums", "lead"]
const LOUD: Array[float] = [-2.0, -7.0, -6.0, 0.0]
const SILENT := -80.0
## The props on the stage that move for each part.
const PLAYERS: Dictionary[String, String] = {"vibes": "LoungeVibes", "bass": "LoungeBass", "drums": "LoungeDrums"}
const SOFT := 0.002 # Struck this lightly, an instrument moves but can't be heard.

var tune := -1 ## Which one is on, or -1.
var at := 0 ## The tune to play next.

var _speaker: AudioStreamPlayer3D
var _mix: AudioStreamSynchronized
var _voice: Voice
var _notes: Dictionary = {}
var _next: Dictionary[String, int] = {}
var _band: Dictionary[String, LiveInstrument] = {}
var _reels: Array[Node3D] = []
var _button: Interactable
var _title: Label3D
var _calm := 0.0


func _ready() -> void:
	remember()
	for side: int in 2:
		var reel := pivot(Vector3(-0.075 + side * 0.15, 0.62, 0.104))
		reel.rotation.x = PI / 2.0
		cylinder(0.058, 0.006, Vector3.ZERO, "#c9ccd0 r0.35 m0.7", reel)
		cylinder(0.044 - side * 0.012, 0.012, Vector3.ZERO, "#4a2a1c r0.5", reel)
		for i: int in 3:
			box(Vector3(0.012, 0.008, 0.05), Vector3(cos(i * TAU / 3.0), 0.003, sin(i * TAU / 3.0)) * 0.03, "#8d9094 r0.4 m0.6", reel).rotation.y = -i * TAU / 3.0 + PI / 2.0
		_reels.append(reel)
	_title = words("", 0.026, Vector3(0, 0.51, 0.101), Color("ffd9a0"), "sign_light")
	_button = handle("Start the trio", Vector3(0.4, 0.4, 0.26), Vector3(0, 0.58, 0), func(_player: Player) -> void: next())
	_speaker = loop("casino_lounge_tail_light_lead", Vector3(-1.2, 1.2, -1.0), 2.0, 26.0)
	_speaker.unit_size = 6.0
	_speaker.finished.connect(_ended)
	_voice = Voice.add_to(self, Vector3(0, 0.7, 0.1), 0.0)
	set_process(false)
	_show()
	FloorManager.when_complete(_listen)


func _listen() -> void:
	for id: String in PLAYERS:
		var one := get_parent().get_node_or_null(PLAYERS[id]) as LiveInstrument
		if one != null:
			_band[id] = one
			one.played.began.connect(balance)
			one.played.finished.connect(balance)
	var casino := Casino.of(self)
	if casino != null:
		casino.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"comet": # Everybody's night.
				play_tune(0))


func capture() -> Variant:
	return {"at": at}


func restore(state: Variant) -> void:
	at = int(state.get("at", 0)) % ORDER.size()
	_show()


## The next tune, or silence after one.
func next() -> void:
	sound("click", Vector3(0, 0.6, 0.1), -6.0)
	if tune >= 0:
		stop()
	else:
		play_tune(at)


func play_tune(which: int) -> void:
	stop()
	tune = which
	at = (which + 1) % ORDER.size()
	var id := ORDER[which]
	if _notes.is_empty():
		_notes = Building.read_json(PATH).tunes
	_mix = AudioStreamSynchronized.new()
	_mix.stream_count = STEMS.size()
	for i: int in STEMS.size():
		_mix.set_sync_stream(i, load("res://art/sounds/casino_lounge_%s_%s.ogg" % [id, STEMS[i]]) as AudioStream)
		_next[STEMS[i]] = 0
	_speaker.stream = _mix
	balance()
	_speaker.play()
	_calm = 0.0
	set_process(true)
	Captions.say(self, "The trio plays \"%s\". You can sit down at an instrument and play along." % _notes[id].title, 4.0)
	_show()


func stop() -> void:
	tune = -1
	_speaker.stop()
	set_process(false)
	_show()


func is_playing() -> bool:
	return tune >= 0


## Leaves out the part the player is playing.
func balance() -> void:
	if _mix == null:
		return
	for i: int in STEMS.size():
		_mix.set_sync_stream_volume(i, SILENT if is_taken(STEMS[i]) else LOUD[i])


func is_taken(part_name: String) -> bool:
	return _band.has(part_name) and _band[part_name].played.in_use()


func _ended() -> void:
	if tune < 0:
		return
	stop()
	_voice.speak("casino_lounge/trio_%d" % randi_range(1, 3))


func _show() -> void:
	var titles: Array[String] = ["TAIL LIGHT", "SLOW FUSE", "TWO MILES OF NEON"]
	_title.text = titles[tune if tune >= 0 else at]
	_title.modulate = Color("ffd9a0") if tune >= 0 else Color("a08a68")
	_button.prompt = "Stop the trio" if tune >= 0 else "Start the trio: " + titles[at].capitalize()


func _process(delta: float) -> void:
	for reel: Node3D in _reels:
		reel.rotate_object_local(Vector3.UP, -delta * 3.0)
	if not HotelFood.is_near(self, 13.0): # Heard from elsewhere, but nobody sees them move.
		return
	var now := _speaker.get_playback_position() + AudioServer.get_time_since_last_mix() + 0.03
	var facts: Dictionary = _notes[ORDER[tune]]
	for id: String in PLAYERS:
		if not _band.has(id):
			continue
		var list: Array = facts[id]
		var i := _next[id]
		while i < list.size() and float(list[i][0]) <= now:
			if float(list[i][0]) > now - 0.2 and not is_taken(id):
				_move(id, list[i])
			i += 1
		_next[id] = i


func _move(id: String, note: Array) -> void:
	match id:
		"vibes":
			_band[id].play([int(note[1]), SOFT], -1)
		"bass":
			_band[id].play([int(note[1]), int(note[2]), SOFT], 0)
			_band[id].set(&"_shake", _shaken(_band[id].get(&"_shake"), int(note[1])))
		"drums":
			_band[id].play([String(note[1]), SOFT], -1)


static func _shaken(all: PackedFloat32Array, string: int) -> PackedFloat32Array:
	all[string] = 1.0
	return all
