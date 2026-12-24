extends Prop
## A wall intercom. Press a room to hear what is going on in it.

const ROOMS: Array[Dictionary] = [
	{"id": "reception", "name": "Reception", "hear": "(A telephone rings. Somebody answers it, and unwraps a butterscotch.)", "long": 8.0},
	{"id": "brandt", "name": "Mr. Brandt", "hear": "(A golf ball rolls for a long time, and drops.)", "long": 8.0},
	{"id": "typing", "name": "Typing pool", "hear": "(Typewriters. They stop, one after another.)", "long": 9.5},
	{"id": "computer", "name": "Computer room", "hear": "(Machines, working.)", "long": 9.0},
	{"id": "archive", "name": "Archive", "hear": "(A drawer. Then steps, coming this way.)", "long": 9.0},
	{"id": "here", "name": "", "hear": "(A buzzer. A step. Somebody is standing at an intercom.)", "long": 7.0},
]

## The room it hangs in, by the ids above, such as "typing". Asking for that
## room, or the one with no name, gives this one.
@export var here := ""

var listening := -1

var _cue: Office80Cue
var _speaker: AudioStreamPlayer3D
var _lamps: Array[MeshInstance3D] = []
var _keys: Array[MeshInstance3D] = []


func _ready() -> void:
	var print_out: Array = []
	for i: int in ROOMS.size():
		var y := _height(i)
		_keys.append(rounded(Vector3(0.026, 0.0145, 0.012), 0.002, Vector3(0.058, y, 0.05), "#ece6d4 r0.5"))
		_lamps.append(box(Vector3(0.006, 0.006, 0.003), Vector3(-0.081, y, 0.0455), "#ffb000 g2"))
		_lamps[i].visible = false
		print_out.append([String(ROOMS[i].name).to_upper(), 0.0098, -0.071, y - 0.0005, "left"])
		var use := handle("Intercom: " + (ROOMS[i].name if i < 5 else "label worn off"), Vector3(0.19, 0.019, 0.05), Vector3(0, y, 0.045), func(_player: Player) -> void: press(i))
		use.name = "Room%d" % i
	Office80Print.add(self, Vector3(0, 0, 0.0454), print_out, "#ece6d4 r0.8", "bold", 5.0)
	Office80Print.add(self, Vector3(0, 0, 0.0448), [["VESPER INTER-OFFICE", 0.0078, 0, 0.1575]], "#3a2c22 r0.8", "bold", 5.0)
	_cue = Office80Cue.add_to(self, Voice.add_to(self, Vector3(0, 0.21, 0.05), -2.0))
	_cue.voice.earshot = 4.5
	_speaker = AudioStreamPlayer3D.new()
	_speaker.position = Vector3(0, 0.21, 0.05)
	_speaker.bus = Sounds.ROOM_BUS
	_speaker.unit_size = 3.0
	_speaker.max_distance = 14.0
	add_child(_speaker)


func _height(i: int) -> float:
	return 0.137 - i * 0.0205


func press(i: int) -> void:
	sound("office80_line_key", Vector3(0.058, _height(i), 0.05), -6.0)
	_keys[i].position.z = 0.046
	create_tween().tween_property(_keys[i], "position:z", 0.05, 0.12).set_delay(0.15)
	var before := listening
	_hang_up()
	if before == i:
		return
	listening = i
	_lamps[i].visible = true
	var room: Dictionary = ROOMS[i] if ROOMS[i].id != here else ROOMS[5]
	fact("office80_intercom:" + String(room.id))
	var count := int(Facts.value("office80.intercom." + String(room.id), 0))
	Facts.put("office80.intercom." + String(room.id), count + 1, ["office80"])
	Sounds.set_up()
	var steps: Array = [0.15, _play.bind("office80_buzzer"), 1.1, _play.bind("office80_room_" + String(room.id)),
			Captions.say.bind(self, room.hear, 4.5), room.long]
	if count % 2 == 0: # Every other time, somebody notices.
		steps += ["room_" + String(room.id), 0.6]
	_cue.add(steps + [_play.bind("office80_connect"), 0.3, _hang_up])


func _play(id: String) -> void:
	_speaker.stream = Sounds.stream(id)
	_speaker.volume_db = -8.0 if id == "office80_buzzer" else 0.0
	_speaker.play()


func _hang_up() -> void:
	_cue.stop()
	_speaker.stop()
	if listening >= 0:
		_lamps[listening].visible = false
	listening = -1
