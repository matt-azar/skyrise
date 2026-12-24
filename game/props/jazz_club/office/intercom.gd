class_name LullOfficeIntercom
extends Prop
## Hears into every room of the club. Nobody is in them, and they aren't silent.

const ROOMS: Array[Array] = [
	["BAR", "bar", "(Ice settles in a glass. The glass is put down.)", "room_bar"], ["STAGE", "stage", "(The bass is being tuned, very quietly.)", ""],
	["KITCHEN", "kitchen", "(Something is frying, and being turned over.)", "room_kitchen"], ["CELLAR", "cellar", "(Drip. Drip. A pause, to see if anyone is counting.)", ""],
	["SHOP", "shop", "(A record has run out, and goes round.)", "room_shop"], ["ALLEY", "alley", "(Rain, indoors. A cat, considering.)", ""],
]

var _on := -1
var _keys: Array[Node3D] = []
var _uses: Array[Interactable] = []
var _heard: AudioStreamPlayer3D
var _voice: Voice
var _lamp: MeshInstance3D
var _talks: Dictionary[int, int] = {}
var _call := 0


func _ready() -> void:
	for i: int in ROOMS.size():
		var at := Vector3(0.075 + (i % 2) * 0.044 - 0.018, 0.128 - (i / 2) * 0.036, 0.078)
		var key := pivot(at)
		rounded(Vector3(0.012, 0.022, 0.014), 0.003, Vector3(0, 0.0, 0.005), "#ece2c6 r0.3", key)
		_keys.append(key)
		words(ROOMS[i][0], 0.0066, at + Vector3(0, -0.0165, 0.0005), Color("ece2c6"), "sign").visibility_range_end = 2.5
		_uses.append(handle("Listen to the %s" % String(ROOMS[i][0]).to_lower(), Vector3(0.042, 0.035, 0.04), at + Vector3(0, 0, 0.012), func(_by: Player) -> void: listen(i)))
	_lamp = ball(0.005, Vector3(0.076, 0.026, 0.077), "#5a1a14 r0.2")
	_heard = AudioStreamPlayer3D.new()
	_heard.position = Vector3(-0.05, 0.09, 0.1)
	_heard.unit_size = 2.0
	_heard.max_distance = 9.0
	_heard.bus = Sounds.ROOM_BUS
	add_child(_heard)
	_heard.finished.connect(func() -> void:
		if _on >= 0:
			listen(_on))
	_voice = Voice.add_to(self, Vector3(-0.05, 0.09, 0.1), -4.0)


## Opens a room, or shuts it if it was open.
func listen(which: int) -> void:
	_call += 1
	var was := _on
	_heard.stop()
	_voice.quiet()
	sound("jazz_office_buzz", _keys[which].position, -14.0)
	for i: int in _keys.size():
		_keys[i].rotation.x = 0.45 if i == which and which != was else 0.0
	if which == was:
		_on = -1
		_lamp.material_override = null
		return
	_on = which
	_lamp.material_override = Blocks.material("#ff5a3a g3")
	_heard.stream = Sounds.stream("jazz_office_hear_" + String(ROOMS[which][1]))
	_heard.play()
	Captions.say(self, ROOMS[which][2], 4.0)
	_talks[which] = _talks.get(which, 0) + 1
	if String(ROOMS[which][3]).is_empty() or _talks[which] % 3 != 2: # Now and then, somebody answers.
		return
	var mine := _call
	await get_tree().create_timer(4.2, false).timeout
	if mine == _call and is_inside_tree():
		_voice.speak("jazz_office/" + String(ROOMS[which][3]))
