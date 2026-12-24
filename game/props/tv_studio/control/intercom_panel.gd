extends TvDeskPanel
## The intercom. Pick a room and listen. Most of them answer somehow. TALK opens
## the microphone to the studio floor. The origin is on the desk top.

## Name on the key, then what each call gets: a voice line, or words in
## parentheses for what is only heard.
const ROOMS: Array[Array] = [
	["STUDIO A", ["ic_studio_a", "(A chair creaks. Nobody sits in it.)"]],
	["STUDIO B", ["ic_studio_b", "(A wheel, ticking to a stop.)"]],
	["STUDIO C", ["(A kettle. Then no kettle.)", "ic_studio_c"]],
	["MASTER", ["ic_master", "ic_master_2"]],
	["TAPES", ["ic_tapes", "(Reels turning.)"]],
	["MAKEUP", ["ic_makeup", "(A powder brush, tapped twice.)"]],
	["NEWSROOM", ["ic_newsroom", "(Typing. It stops when you listen.)"]],
	["PRODUCER", ["ic_producer", "(It rings and rings.)"]],
	["RECEPTION", ["ic_reception", "ic_reception_2"]],
	["", ["(Room tone. It is this room.)", "(Somebody is humming the news theme.)", "ic_blank"]],
]
const TALKS: Array[String] = ["talk_quiet", "talk_places", "talk_thanks"]

var picked := -1

var _calls: Array[int] = []
var _voice: Voice
var _floor_voice: Voice
var _wait := -1.0
var _off := 0.0
var _said := 0


func _ready() -> void:
	_calls.resize(ROOMS.size())
	_calls.fill(0)
	lay_face(Vector3(0, 0.1, 0), 22.0)
	open_desk("Use the intercom", "[1]-[0]  Call a room     [Space]  Talk to the studio     [Esc]  Step back", Vector3(0.36, 0.26, 0.4), Vector3(0, 0.12, 0),
			Vector3(0, 0.62, 0.46), Vector3(0, 0.1, -0.03))
	desk.name = "Intercom"
	desk.field_of_view = 52.0
	engrave("INTERCOM", Vector2(-0.075, 0.143), 0.016)
	for i: int in ROOMS.size():
		add_key(StringName("room_%d" % i), Vector2(-0.075 + (i % 2) * 0.1, 0.108 - (i / 2) * 0.044), Vector2(0.092, 0.036), ROOMS[i][0],
				String(ROOMS[i][0]).capitalize() if i < 9 else "The label has come off", 0.0135)
	add_key(&"talk", Vector2(-0.025, -0.122), Vector2(0.192, 0.042), "TALK TO STUDIO", "Talk to the studio floor", 0.0155)
	light(&"talk", &"orange")
	_voice = Voice.add_to(self, Vector3(0, 0.15, 0), -4.0)
	_floor_voice = Voice.add_to(self, Vector3(3.0, 2.2, 3.0), 4.0)
	_floor_voice.earshot = 40.0


func call_room(which: int) -> void:
	picked = which
	_wait = 1.3
	_off = 0.0
	_voice.quiet()
	sound("tv_buzz", Vector3(0, 0.1, 0), -14.0)
	_show()


func _key_pressed(id: StringName) -> void:
	if id == &"talk":
		picked = -1
		_wait = -1.0
		_voice.quiet()
		_floor_voice.speak("tv_control/" + TALKS[_said % TALKS.size()])
		_said += 1
		_off = 3.0
		_show()
		if _said == 3: # Somebody was listening after all.
			await get_tree().create_timer(6.0, false).timeout
			_voice.speak("tv_control/ic_floor")
	else:
		call_room(int(String(id).get_slice("_", 1)))


func _shortcut(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	if key.physical_keycode == KEY_SPACE:
		press(&"talk")
		return true
	if key.physical_keycode >= KEY_0 and key.physical_keycode <= KEY_9:
		press(StringName("room_%d" % (9 if key.physical_keycode == KEY_0 else key.physical_keycode - KEY_1)))
		return true
	return false


func _show() -> void:
	for i: int in ROOMS.size():
		light(StringName("room_%d" % i), &"green" if i == picked else &"off")
	light(&"talk", &"red" if picked < 0 and _off > 0.0 else &"orange")


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			var answers: Array = ROOMS[picked][1]
			var answer: String = answers[_calls[picked] % answers.size()]
			_calls[picked] += 1
			if answer.begins_with("("):
				Captions.say(self, answer)
			else:
				_voice.speak("tv_control/" + answer)
			_off = 5.0
	elif _off > 0.0 and not _voice.is_speaking():
		_off -= delta
		if _off <= 0.0:
			picked = -1
			_show()
