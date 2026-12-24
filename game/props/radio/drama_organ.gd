extends Prop
## A theater organ for the moments between words. Each stop is a whole mood.

const MOODS: Array[Array] = [
	["Shock", "radio_sting_shock", "It was you all along."],
	["Suspense", "radio_sting_suspense", "Something is on the stairs."],
	["Tender", "radio_sting_tender", "He came home. He brought the dog."],
	["Comic", "radio_sting_comic", "The duchess sits on the pie."],
	["Night Elevator", "radio_organ_elevator", ""],
	["Inspector Halloway", "radio_organ_halloway", ""],
	["Sallow Point", "radio_organ_sea", ""],
	["Good night", "radio_organ_end", "And that is where we leave them."],
]
const WHITE_KEYS := 28

var _stops: Array[Node3D] = []
var _keys: Array[Node3D] = []
var _station: PropStation
var _pipe: AudioStreamPlayer3D
var _press: Tween


func _enter_tree() -> void:
	add_to_group(&"radio_drama_organ")


func _ready() -> void:
	for manual: int in 2:
		for i: int in WHITE_KEYS:
			var key := pivot(Vector3((i - (WHITE_KEYS - 1) / 2.0) * 0.0335, 0.78 + manual * 0.085, 0.21 - manual * 0.13))
			box(Vector3(0.0315, 0.018, 0.12), Vector3(0, 0, 0), "#efe6cf r0.25", key)
			if i % 7 not in [2, 6]:
				rounded(Vector3(0.017, 0.016, 0.075), 0.004, Vector3(0.0167, 0.015, -0.02), "#17120f r0.25", key)
			RadioParts.fuse(key)
			_keys.append(key)
	for i: int in MOODS.size():
		var stop := pivot(Vector3((i - 3.5) * 0.115, 1.075, 0.055))
		rounded(Vector3(0.1, 0.062, 0.022), 0.009, Vector3.ZERO, ["#e8dcc0 r0.4", "#c86a34 r0.4", "#2d6a6c r0.4"][0 if i < 4 else (1 if i < 7 else 2)], stop)
		words(str(i + 1), 0.024, Vector3(0, 0.014, 0.012), Color("2a241d") if i < 4 else Color("f4ead2"), "bold", stop)
		words(String(MOODS[i][0]).to_upper(), 0.0095, Vector3(0, -0.014, 0.012), Color("2a241d") if i < 4 else Color("f4ead2"), "sign", stop)
		stop.rotation.x = -0.35
		_stops.append(stop)
	_pipe = loop("radio_sting_shock", Vector3(0, 1.2, 0), 0.0, 26.0)
	_station = station("Play the organ", "[1]-[8]  Play a mood", Vector3(1.1, 0.5, 0.5), Vector3(0, 0.98, 0.12), Vector3(0, 1.36, 0.72), Vector3(0, 0.96, 0.08))
	_station.pressed.connect(func(event: InputEvent) -> void: play(Captions.picked(event)))


func play(which: int) -> void:
	if which < 0 or which >= MOODS.size():
		return
	_pipe.stream = Sounds.stream(MOODS[which][1])
	_pipe.play()
	Facts.announce(&"device_used", "radio_drama_organ")
	if not String(MOODS[which][2]).is_empty():
		Captions.say(self, MOODS[which][2])
	if _press != null:
		_press.kill()
	for i: int in _stops.size():
		_stops[i].rotation.x = -0.35 if i != which else -0.05
	for key: Node3D in _keys:
		key.rotation.x = 0.0
	# A chord under both hands, moving with the music.
	_press = create_tween()
	var changes := maxi(roundi((_pipe.stream.get_length() - 1.4) / 0.42), 2)
	for change: int in changes:
		_press.tween_callback(_chord.bind(which * 3 + change * 2))
		_press.tween_interval(0.42)
	_press.tween_callback(_chord.bind(-1))


func _chord(root: int) -> void:
	for i: int in _keys.size():
		var step := posmod(i - root, 11)
		var down := root >= 0 and step in [0, 2, 4] and (i % WHITE_KEYS) > 3
		_keys[i].rotation.x = 0.055 if down else 0.0
