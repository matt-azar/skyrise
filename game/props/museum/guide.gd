class_name MuseumGuide
extends Prop
## The rack of audio guides at the museum's front desk. While the player wears
## one, typing two digits plays that stop anywhere in the museum, and plaques
## can play their own.
##
## A stop is a line in data/voices/museum_*.json with a "stop" number.

const FILES := "res://data/voices/"
const PATIENCE := 3.0 # Seconds to type the second digit.
const WHERE := &"museum_guide"

var worn := false

var _stops: Dictionary[int, String] = {}
var _voice: Voice
var _typed := ""
var _waited := 0.0
var _handle: Interactable
var _spare: Node3D


## The museum's guide, or null on other floors.
static func find(from: Node) -> MuseumGuide:
	return from.get_tree().get_first_node_in_group(WHERE) as MuseumGuide


func _ready() -> void:
	remember()
	add_to_group(WHERE)
	for file: String in DirAccess.get_files_at(FILES):
		if not file.begins_with("museum_") or file.get_extension() != "json":
			continue
		var lines: Dictionary = Building.read_json(FILES + file).get("lines", {})
		for id: String in lines:
			if (lines[id] as Dictionary).has("stop"):
				_stops[int(lines[id].stop)] = file.get_basename() + "/" + id
	_voice = Voice.add_to(self)
	_voice.top_level = true
	_spare = pivot(Vector3(-0.21, 0.1, 0.03))
	_make_receiver(_spare)
	_handle = handle("", Vector3(0.62, 0.36, 0.2), Vector3(0, 0.2, 0.02), _swap)
	_show()


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		_voice.global_position = camera.global_position + camera.global_basis * Vector3(-0.2, -0.05, -0.1)
	if not _typed.is_empty():
		_waited += delta
		if _waited > PATIENCE:
			_typed = ""


func _unhandled_input(event: InputEvent) -> void:
	if not worn or not event is InputEventKey or not event.is_pressed() or event.is_echo():
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.station != null:
		return
	var code := (event as InputEventKey).physical_keycode
	var digit := -1
	if code >= KEY_0 and code <= KEY_9:
		digit = code - KEY_0
	elif code >= KEY_KP_0 and code <= KEY_KP_9:
		digit = code - KEY_KP_0
	if digit < 0:
		return
	get_viewport().set_input_as_handled()
	_typed += str(digit)
	_waited = 0.0
	Sounds.play(_voice, "button", Vector3.ZERO, -16.0, 1.5 + digit * 0.06)
	if _typed.length() < 2:
		Captions.say(self, "Audio guide: %s_" % _typed, PATIENCE)
		return
	var stop := _typed.to_int()
	_typed = ""
	if not play_stop(stop):
		Captions.say(self, "Audio guide: there is no stop %d." % stop)


## Plays a numbered stop in the player's ear. Returns false if there is none.
func play_stop(stop: int) -> bool:
	if not _stops.has(stop):
		return false
	_voice.speak(_stops[stop])
	Facts.announce(&"device_used", "museum/stop_%d" % stop)
	return true


func has_stop(stop: int) -> bool:
	return _stops.has(stop)


func is_playing() -> bool:
	return _voice.is_speaking()


func capture() -> Dictionary:
	return {"worn": worn}


func restore(state: Dictionary) -> void:
	worn = state.get("worn", false)
	_show()


func _swap(_player: Player) -> void:
	worn = not worn
	sound("click", Vector3(0, 0.2, 0))
	_show()
	if worn:
		Captions.say(self, "Audio guide. Type a two-digit stop number at any time.", 5.0)
	else:
		_voice.quiet()


func _show() -> void:
	_spare.visible = not worn
	_handle.prompt = "Return audio guide" if worn else "Take an audio guide"


func _make_receiver(parent: Node3D) -> void:
	rounded(Vector3(0.055, 0.24, 0.035), 0.012, Vector3(0, 0.12, 0), "#23201d r0.35", parent)
	cylinder(0.03, 0.02, Vector3(0, 0.2, 0.02), "#15130f r0.5", parent).rotation.x = PI / 2.0
	box(Vector3(0.04, 0.028, 0.004), Vector3(0, 0.152, 0.018), "#5f7a5a r0.15", parent)
	for i: int in 12:
		box(Vector3(0.009, 0.009, 0.006), Vector3((i % 3 - 1) * 0.014, 0.12 - floorf(i / 3.0) * 0.016, 0.019), "#d8c9a0", parent)
