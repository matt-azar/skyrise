class_name LullOfficeIntercom
extends Prop
## Hears into six rooms of the club.

const ROOMS: Array[Array] = [
	["BAR", "bar", "(Ice in a glass.)"], ["STAGE", "stage", "(A bass is being tuned.)"],
	["KITCHEN", "kitchen", "(Something is frying.)"], ["CELLAR", "cellar", "(Water is dripping.)"],
	["SHOP", "shop", "(A record has run out.)"], ["ALLEY", "alley", "(It is raining.)"],
]

var _on := -1
var _keys: Array[Node3D] = []
var _uses: Array[Interactable] = []
var _heard: AudioStreamPlayer3D
var _lamp: MeshInstance3D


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


## Opens a room, or shuts it if it was open.
func listen(which: int) -> void:
	var was := _on
	_heard.stop()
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
