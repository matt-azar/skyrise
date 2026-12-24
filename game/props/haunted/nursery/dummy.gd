class_name HauntedDummy
extends HauntedNursery
## Mr. Pocket, a ventriloquist's dummy, on his trunk. He answers questions. The
## man who used to work him is not in the room.

const ASKS: Array[Array] = [["Who are you?", "dummy_who"], ["Where is your ventriloquist?", "dummy_where"], ["What do the dolls want?", "dummy_dolls"], ["Where does Pip hide?", "dummy_pip"], ["Who has my chair?", "dummy_chair"], ["Who is talking?", "dummy_talking"]]

var asked: Array = []

var _doll: HauntedDoll
var _voice: Voice
var _station: PropStation
var _bye := 0


func _ready() -> void:
	remember()
	_doll = HauntedDoll.make(self, Vector3(0, 0.44, 0.02), {"face": "dummy", "boy": true, "hair": "short", "hair_color": "16110e", "dress": "26262e", "sash": "3a3a44", "sits": true, "cap": "1c1a1c", "eyes": "brown", "size": 1.75, "arms": "lap"})
	_voice = Voice.add_to(self, Vector3(0, 0.8, 0.1))
	_station = station("Talk to Mr. Pocket", "1 to 6: ask him", Vector3(0.44, 0.75, 0.4), Vector3(0, 0.8, 0.05), Vector3(0.05, 0.98, 0.86), Vector3(0, 0.82, 0))
	_station.field_of_view = 48.0
	_station.began.connect(func() -> void:
		_voice.speak("haunted_nursery/dummy_hello" if asked.is_empty() else "haunted_nursery/dummy_again")
		_offer())
	_station.finished.connect(func() -> void:
		if not is_inside_tree():
			return
		Captions.offer(self, [])
		_part_well())
	_station.pressed.connect(func(event: InputEvent) -> void:
		var choice := Captions.picked(event)
		if choice >= 0 and choice < ASKS.size():
			ask(choice))


func more() -> Variant:
	return asked


func restore_more(saved: Variant) -> void:
	asked = (saved as Array).duplicate()


func ask(choice: int) -> void:
	var id: String = ASKS[choice][1]
	var there := house()
	if id == "dummy_pip" and there != null and there.is_rested("pip"):
		id = "dummy_pip_after"
	if not asked.has(choice):
		asked.append(choice)
	_voice.speak("haunted_nursery/" + id)
	_doll.head.rotation.z = randf_range(-0.12, 0.12)


func _offer() -> void:
	Captions.offer(self, ASKS.map(func(one: Array) -> String: return one[0]))


## He gets the last word, once you have turned round.
func _part_well() -> void:
	if not await pause(2.5):
		return
	var there := house()
	if there == null or _voice.is_speaking() or away() > 8.0 or is_watched(Vector3(0, 0.9, 0)):
		return
	_bye += 1
	_voice.speak("haunted_nursery/dummy_bye_%d" % (1 + _bye % 2))


func _process(_delta: float) -> void:
	if away() > 9.0:
		return
	if _voice.is_speaking():
		var t := Time.get_ticks_msec() / 1000.0
		_doll.open_mouth(clampf(0.5 + 0.6 * sin(t * 17.0) + 0.3 * sin(t * 29.0), 0.0, 1.0))
	else:
		_doll.open_mouth(0.0)
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	if _station.in_use():
		_doll.look_toward(camera.global_position, 0.06)
	elif not is_watched(Vector3(0, 0.9, 0)):
		_doll.look_toward(camera.global_position)
