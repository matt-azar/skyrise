extends Prop
## The time clock. It prints a card, and it keeps its own idea of the hours.

const KEPT := 7

## Each is [in or out, hour, minute].
var punches: Array = []

var _art: BackRoomArt
var _hands: Array[Node3D] = []
var _slot: Node3D
var _lever: Interactable
var _minute := -1


func _ready() -> void:
	remember()
	for i: int in 2:
		var hand := pivot(Vector3(0, 0.29, 0.137 + i * 0.003))
		box(Vector3(0.008 - i * 0.003, 0.055 + i * 0.025, 0.002), Vector3(0, 0.024 + i * 0.012, 0), "#15120f r0.3", hand)
		_hands.append(hand)
	_slot = pivot(Vector3(0.42, 0.13, 0.03))
	_art = BackRoomArt.add(_slot, Vector2i(300, 640), Vector2(0.13, 0.277), Vector3.ZERO, _paint, 0.12)
	_lever = handle("", Vector3(0.36, 0.44, 0.1), Vector3(0, 0.2, 0.12), func(_player: Player) -> void: punch())
	_lever.name = "Lever"
	handle("Read your card", Vector3(0.15, 0.3, 0.05), Vector3(0.42, 0.13, 0.04), func(_player: Player) -> void:
		Captions.say(self, "Your card. There are hours on it from before you came." if punches.size() < 4 else "Your card. It adds up to more than a day.")).name = "Card"
	_show()


func capture() -> Variant:
	return punches


func restore(state: Variant) -> void:
	punches = (state as Array).duplicate(true)
	_show()


func is_in() -> bool:
	return punches.size() % 2 == 1


func punch() -> void:
	var now := Time.get_time_dict_from_system()
	punches.append(["IN" if punches.size() % 2 == 0 else "OUT", now.hour, now.minute])
	sound("security_lockers_punch", Vector3(0, 0.15, 0.1), -2.0)
	Captions.say(self, "You are on duty. You may have been already." if is_in() else "You are off duty. The cameras aren't.")
	_show()


func _process(_delta: float) -> void:
	var now := Time.get_time_dict_from_system()
	if now.minute == _minute:
		return
	_minute = now.minute
	_hands[0].rotation.z = -TAU * (now.hour % 12 + now.minute / 60.0) / 12.0
	_hands[1].rotation.z = -TAU * now.minute / 60.0


func _show() -> void:
	_lever.prompt = "Punch out" if is_in() else "Punch in"
	_art.repaint()


func _paint(canvas: Control) -> void:
	var ink := Color("22302c")
	canvas.draw_rect(Rect2(0, 0, 300, 640), Color("e8d8a8"))
	canvas.draw_rect(Rect2(0, 0, 300, 90), Color("a8482a"))
	BackRoomArt.write(canvas, "GUARD", Vector2(150, 32), 44, Color("e8dcc0"), "sign")
	BackRoomArt.write(canvas, "no. 0", Vector2(150, 70), 24, Color("e8dcc0"), "typed")
	var rows: Array = [["IN", 22, 0], ["OUT", 3, 52]]
	rows.append_array(punches.slice(-KEPT))
	for i: int in 9:
		var y := 122.0 + i * 56.0
		canvas.draw_line(Vector2(16, y + 26), Vector2(284, y + 26), ink.lerp(Color("e8d8a8"), 0.6), 2.0)
		if i < rows.size():
			BackRoomArt.write(canvas, rows[i][0], Vector2(28, y), 30, ink, "typed", false)
			BackRoomArt.write(canvas, "%d:%02d" % [posmod(int(rows[i][1]) - 1, 12) + 1, int(rows[i][2])], Vector2(150, y), 34, Color("3a2a70"), "typed", false)
