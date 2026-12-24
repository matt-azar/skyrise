extends Prop
## Six staff lockers. Five open. Number four is locked, and not from out here.

const WIDE := 0.34
const TALL := 1.66
const FRONT := 0.225
const LOCKED := 3
const KNOCKS := 3

const NAMES: Array[String] = ["MARROW", "FENN", "OSTRANDER", "", "TILLEY", "IVY"]
const SEEN: Array[String] = [
	"Del's coat. A tram ticket in the pocket, one way.",
	"An umbrella, dry. A hard hat, scuffed on the inside.",
	"Four identical brown ties. The fifth hook is bare.",
	"",
	"Empty, except for a smell of oranges.",
	"Very clean. A name tag with your handwriting on it.",
]

var open_ones: Array = []

var _hinges: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _looks: Array[Interactable] = []
var _tries := 0
var _busy := false


func _ready() -> void:
	remember()
	for i: int in NAMES.size():
		open_ones.append(false)
		var x := (i - 2.5) * WIDE
		var hinge := pivot(Vector3(x - WIDE / 2.0 + 0.008, 0.98, FRONT))
		_hinges.append(hinge)
		var middle := Vector3(WIDE / 2.0 - 0.008, 0, 0)
		rounded(Vector3(WIDE - 0.014, TALL, 0.02), 0.005, middle, "#c8743c r0.45 m0.2" if i % 2 == 0 else "#d9c9a0 r0.45 m0.2", hinge)
		for vent: int in 4:
			box(Vector3(WIDE * 0.5, 0.008, 0.002), middle + Vector3(0, 0.6 + vent * 0.028, 0.0105), "#2a1c14 r0.9", hinge)
		rounded(Vector3(0.022, 0.09, 0.024), 0.006, middle + Vector3(WIDE / 2.0 - 0.05, 0, 0.018), "chrome", hinge)
		box(Vector3(0.16, 0.045, 0.002), middle + Vector3(0, 0.49, 0.0105), "#efe6d2 r0.6", hinge)
		words(NAMES[i] if i != LOCKED else "4", 0.026, middle + Vector3(0, 0.49, 0.013), Color("3a2a20"), "typed", hinge)
		_handles.append(handle("", Vector3(WIDE - 0.02, TALL, 0.06), middle, _on_door.bind(i), hinge))
		if i != LOCKED:
			var look := handle("Look inside", Vector3(WIDE - 0.05, 1.3, 0.1), Vector3(x, 1.0, 0.06), func(_player: Player) -> void: Captions.say(self, SEEN[i]))
			_looks.append(look)
		else:
			_looks.append(null)
	_make_photo()
	loop("loop_radio_locker", Vector3((LOCKED - 2.5) * WIDE, 1.1, 0), -21.0, 3.2).play()
	_show(true)


func capture() -> Variant:
	return open_ones


func restore(state: Variant) -> void:
	open_ones = (state as Array).duplicate()
	_show(true)


func _on_door(_player: Player, which: int) -> void:
	if which == LOCKED:
		_try_lock()
		return
	open_ones[which] = not open_ones[which]
	sound("door_open" if open_ones[which] else "door_close", _hinges[which].position, -14.0, 1.6)
	_show()


func _try_lock() -> void:
	if _busy:
		return
	_tries += 1
	var hinge := _hinges[LOCKED]
	sound("radio_big_switch", hinge.position, -16.0, 1.9)
	var shake := create_tween()
	for way: float in [0.012, -0.006, 0.008, 0.0]:
		shake.tween_property(hinge, "rotation:y", -way, 0.05)
	if _tries == 1:
		Captions.say(self, "Locked. The latch is on the inside.")
	elif _tries == KNOCKS:
		_busy = true
		await get_tree().create_timer(2.2, false).timeout
		sound("radio_locker_knock", hinge.position + Vector3(0.17, 0.1, -0.1), 0.0)
		Captions.say(self, "Three knocks, from inside.")
		_tries = 1
		_busy = false


func _show(instant := false) -> void:
	for i: int in _hinges.size():
		var turn := -deg_to_rad(112.0) if open_ones[i] else 0.0
		if instant:
			_hinges[i].rotation.y = turn
		else:
			create_tween().tween_property(_hinges[i], "rotation:y", turn, 0.4).set_trans(Tween.TRANS_SINE)
		_handles[i].prompt = "Try locker 4" if i == LOCKED else ("Close the locker" if open_ones[i] else "Open the locker")
		if _looks[i] != null:
			_looks[i].enabled = open_ones[i]


## Taped inside Del's door: the whole staff, out of doors, in 1974.
func _make_photo() -> void:
	var holder := pivot(Vector3(WIDE / 2.0 - 0.01, 0.22, -0.013), _hinges[0])
	holder.rotation.y = PI
	BackRoomArt.add(holder, Vector2i(480, 380), Vector2(0.16, 0.127), Vector3.ZERO, func(canvas: Control) -> void:
		canvas.draw_rect(Rect2(0, 0, 480, 380), Color("ece4d0"))
		canvas.draw_rect(Rect2(20, 20, 440, 300), Color("c08a58"))
		canvas.draw_rect(Rect2(20, 190, 440, 130), Color("8a5a34"))
		canvas.draw_circle(Vector2(390, 80), 34, Color("f0d090"))
		canvas.draw_rect(Rect2(70, 60, 8, 180), Color("5a3a26")) # The mast.
		for i: int in 6: # Five people. Six shadows.
			var x := 130.0 + i * 52.0
			canvas.draw_line(Vector2(x, 262), Vector2(x - 46, 306), Color("4a2e1c"), 13)
			if i == 4:
				continue
			var tall: float = 74.0 + [0, 14, 6, 18, 0, 9][i]
			canvas.draw_rect(Rect2(x - 13, 262 - tall, 26, tall), Color(["3a4a4c", "a04a28", "5a4030", "d8c090", "", "35302c"][i]))
			canvas.draw_circle(Vector2(x, 262 - tall - 14), 13, Color("d8a878"))
		BackRoomArt.write(canvas, "All six of us!  June 74", Vector2(240, 348), 34, Color("25356b"), "hand"), 0.12)
	var look := handle("Look at the photo", Vector3(0.18, 0.15, 0.03), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		Captions.say(self, "Five people under a radio mast. On the back: all six of us."), holder)
	look.name = "Photo"
