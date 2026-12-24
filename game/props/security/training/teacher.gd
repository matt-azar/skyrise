class_name SecurityTeacherDesk
extends Prop
## The teacher's desk: the attendance register to sign, a bell and a drawer.

const BOOK := Vector3(-0.42, 0.79, 0.06)
const PIXELS := Vector2i(1000, 700)
const NAMES: Array[String] = ["Ashdown, T.", "Fenn, M.", "Ivy", "Pruitt, E.", "Reeves, O."]
const DAYS: Array[String] = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

## How many times the player has signed.
var signed := 0
var is_open := false

var _page: BackRoomArt
var _station: PropStation
var _drawer: Node3D
var _drawer_handle: Interactable
var _inside: Interactable
var _bell: Node3D


func _ready() -> void:
	remember()
	_page = BackRoomArt.add(self, PIXELS, Vector2(0.44, 0.308), BOOK + Vector3(0, 0.0165, 0), _paint, 0.2)
	_page.picture().rotation.x = -PI / 2.0
	_station = station("Read the register", "[Space]  Sign in", Vector3(0.48, 0.08, 0.34), BOOK + Vector3(0, 0.03, 0), BOOK + Vector3(0, 0.46, 0.13), BOOK)
	_station.field_of_view = 44.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			sign_in())
	_bell = pivot(Vector3(0.44, 0.82, 0.18))
	lathe([Vector2(0.05, 0), Vector2(0.048, 0.014), Vector2(0.03, 0.034), Vector2(0.006, 0.042), Vector2(0.006, 0.052), Vector2(0, 0.053)], Vector3.ZERO, "brass", _bell)
	handle("Ring the bell", Vector3(0.14, 0.12, 0.14), Vector3(0.44, 0.84, 0.18), func(_player: Player) -> void:
		sound("security_training_bell", _bell.position, -4.0)
		var nod := create_tween()
		nod.tween_property(_bell, "scale:y", 0.88, 0.04)
		nod.tween_property(_bell, "scale:y", 1.0, 0.1)
		Captions.say(self, ["Nobody comes in. They are very punctual about it.", "Class is over.", "Somewhere below, a chair scrapes."].pick_random()))
	_drawer = pivot(Vector3(0.48, 0.64, 0.29))
	rounded(Vector3(0.4, 0.13, 0.02), 0.005, Vector3.ZERO, "#7a4e2e r0.45", _drawer)
	box(Vector3(0.37, 0.006, 0.4), Vector3(0, -0.05, -0.2), "#a07a50 r0.7", _drawer)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.008, 0.08, 0.4), Vector3(side * 0.182, -0.015, -0.2), "#a07a50 r0.7", _drawer)
		ball(0.012, Vector3(side * 0.09, 0, 0.018), "brass", _drawer)
	for i: int in 5: # Chalk, a red pencil and a confiscated pair of glasses.
		cylinder(0.006, 0.07, Vector3(-0.12 + i * 0.018, -0.04, -0.1), ["#e9ebe2 r1", "#f0c860 r1", "#ea9a86 r1", "#e9ebe2 r1", "#a03a2a r0.4"][i], _drawer).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		var hoop: Array[Vector3] = []
		for i: int in 17:
			hoop.append(Vector3(0.07 + side * 0.028 + cos(TAU * i / 16.0) * 0.022, -0.043, -0.12 + sin(TAU * i / 16.0) * 0.022))
		tube(hoop, 0.0025, "#1a1c1b r0.3", _drawer)
	_drawer_handle = handle("", Vector3(0.4, 0.13, 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		is_open = not is_open
		sound("security_workshop_drawer", _drawer.position, -8.0, 0.85)
		_show(0.35), _drawer)
	_inside = handle("Look inside", Vector3(0.34, 0.08, 0.2), Vector3(0, -0.01, -0.12), func(_player: Player) -> void:
		Captions.say(self, "Chalk, a red pencil, and one pair of glasses. A tag says: SHE SAW TOO WELL WITH THEM."), _drawer)
	_show()


func sign_in() -> void:
	signed += 1
	sound("security_training_pen", BOOK, -6.0, randf_range(0.95, 1.05))
	_page.repaint()
	Captions.say(self, ["Present.", "Present again. The register prefers it that way.", "It believes you."][mini(signed - 1, 2)], 2.5)


func _show(seconds := 0.0) -> void:
	_drawer_handle.prompt = "Shut the drawer" if is_open else "Open the drawer"
	_inside.enabled = is_open
	var out := 0.29 + (0.26 if is_open else 0.0)
	if seconds > 0.0:
		create_tween().tween_property(_drawer, "position:z", out, seconds).set_trans(Tween.TRANS_SINE)
	else:
		_drawer.position.z = out


func _paint(on: Control) -> void:
	var ink := Color("2a2f48")
	on.draw_rect(Rect2(Vector2.ZERO, PIXELS), Color("e8e0c6"))
	on.draw_rect(Rect2(496, 0, 8, 700), Color(0, 0, 0, 0.12))
	BackRoomArt.write(on, "ATTENDANCE", Vector2(40, 52), 44, Color("8c3526"), "serif_bold", false)
	for i: int in DAYS.size():
		BackRoomArt.write(on, DAYS[i], Vector2(330 + i * 92, 104), 28, Color("4a4a42"), "typed")
	for row: int in 8:
		on.draw_line(Vector2(30, 128 + row * 52), Vector2(970, 128 + row * 52), Color(0.35, 0.5, 0.5, 0.45), 2.0)
	for column: int in 8:
		on.draw_line(Vector2(284 + column * 92, 84), Vector2(284 + column * 92, 492), Color(0.6, 0.3, 0.25, 0.35), 2.0)
	var marks: Array[String] = ["xx-xx  ", "x--xx  ", "xxxxxxx", "xxxxx  ", "xxxx-  "]
	var today := posmod(int(Time.get_date_dict_from_system().weekday) - 1, 7)
	for row: int in NAMES.size():
		var y := 154.0 + row * 52
		BackRoomArt.write(on, NAMES[row], Vector2(40, y), 42, ink, "hand", false)
		for day: int in 7: # Only one of them has signed for the days still to come.
			var mark := marks[row][day]
			if (day <= today or row == 2) and mark != " ":
				BackRoomArt.write(on, "/" if mark == "x" else "o", Vector2(330 + day * 92, y), 40, ink if mark == "x" else Color("a03a2a"), "hand")
	if signed > 0:
		BackRoomArt.write(on, "You", Vector2(40, 414), 42, Color("1f5a4a"), "hand", false)
		BackRoomArt.write(on, "/", Vector2(330 + today * 92, 414), 44, Color("1f5a4a"), "hand")
	BackRoomArt.write(on, "Present today:  %d" % (5 + signed), Vector2(40, 548), 42, ink, "hand", false)
	BackRoomArt.write(on, "Seats taken:  %d" % (6 + signed), Vector2(40, 604), 42, ink, "hand", false)
	BackRoomArt.write(on, "Count again.  E.P.", Vector2(560, 604), 46, Color("a03a2a"), "hand", false)


func capture() -> Dictionary:
	return {"signed": signed, "open": is_open}


func restore(state: Dictionary) -> void:
	signed = int(state.get("signed", 0))
	is_open = bool(state.get("open", false))
	_page.repaint()
	_show()
