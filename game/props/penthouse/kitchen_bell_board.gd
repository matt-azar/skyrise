extends PenthouseKitchenProp
## The servants' bell board. A flag drops for a room when somebody there rings.
##
## Any bell in the penthouse can drop a flag:
##   get_tree().call_group(&"penthouse_bell_board", &"ring", "dining")

const GROUP := &"penthouse_bell_board"
const ROOMS: Array[String] = ["salon", "dining", "library", "study", "games", "music", "bedroom", "guest", "bath", "terrace", "door", "80 b"]
const STEP := Vector2(0.16, 0.17)

var dropped: Array[bool] = []

var _flags: Array[Node3D] = []
var _buzzing := false


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	for i: int in ROOMS.size():
		dropped.append(false)
		var at := _place_of(i)
		words(ROOMS[i].to_upper(), 0.02, at + Vector3(0, -0.055, 0.012), Color("e9d9a8"), "deco").pixel_size = 0.00036
		var flag := pivot(at + Vector3(0, 0.05, 0.008))
		show_mesh(PenthouseLarder.cached("flag", func() -> Mesh: return PenthouseLarder.gather([
			[PenthouseLarder.disc(0.03, 0.003, "#b04a2a r0.5"), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, -0.03, 0))],
			[Blocks.box_mesh(Vector3(0.05, 0.007, 0.0035), "#f0e6c8 r0.5"), Vector3(0, -0.03, 0.0005)]])), Vector3.ZERO, flag)
		_flags.append(flag)
	handle("Reset the flags", Vector3(0.12, 0.16, 0.1), Vector3(0.4, -0.02, 0.07), func(_player: Player) -> void:
		sound("breaker", Vector3(0.4, 0, 0.05), -12.0, 1.4)
		if not dropped.has(true):
			Captions.say(self, "No flags are down.")
		for i: int in dropped.size():
			dropped[i] = false
		_show())
	_show(true)


func capture() -> Variant:
	return dropped.duplicate()


func restore(state: Variant) -> void:
	for i: int in mini(dropped.size(), (state as Array).size()):
		dropped[i] = bool(state[i])
	_show(true)


func _place_of(index: int) -> Vector3:
	return Vector3((index % 4 - 1.5) * STEP.x - 0.07, (1 - index / 4) * STEP.y, 0.03)


## Drops a room's flag and buzzes. Rooms are named as in ROOMS.
func ring(room: String) -> void:
	var which := ROOMS.find(room)
	if which < 0 or _buzzing:
		return
	dropped[which] = true
	_buzzing = true
	sound("penthouse_kitchen_buzzer", Vector3.ZERO, -4.0)
	_show()
	if away() < CLOSE + 2.0:
		Captions.say(self, _words_for(room))
	await pause(1.2)
	_buzzing = false


func _words_for(room: String) -> String:
	match room:
		"80 b":
			return "A bell is ringing for 80 B."
		"door":
			return "Someone rang at the front door."
		"guest":
			return "Someone rang from the guest room."
	return "Someone rang from the %s." % {"games": "game room", "music": "listening room", "bath": "bathroom", "dining": "dining room"}.get(room, room)


func _show(instant := false) -> void:
	for i: int in _flags.size():
		var to := 0.0 if dropped[i] else 1.75
		if instant:
			_flags[i].rotation.x = to
		else:
			create_tween().tween_property(_flags[i], "rotation:x", to, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
