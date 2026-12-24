class_name RomeTiringShelf
extends Prop
## The property man's shelves. Everything can be taken and played with. His list can be
## checked against what is there, and one thing is always one more than it should be.

const S := "rome_tiring_"
## What is kept, how many the list says, where the first one lies, and how far apart the rest are.
const KEPT: Array[Array] = [
	["dagger", 7, Vector3(-0.62, 1.262, 0.03), Vector3(0.135, 0, 0)],
	["bladder", 5, Vector3(0.62, 1.262, 0.04), Vector3(0.15, 0, 0)],
	["laurel", 3, Vector3(-0.5, 1.662, 0.02), Vector3(0.27, 0, 0)],
	["crown", 1, Vector3(0.62, 1.662, 0.04), Vector3(0.24, 0, 0)],
	["glove", 2, Vector3(-0.58, 0.862, 0.06), Vector3(0.2, 0, 0)],
	["letter", 4, Vector3(0.24, 0.862, 0.05), Vector3(0.17, 0, 0)],
	["star", 1, Vector3(1.24, 1.662, -0.02), Vector3(0.12, 0, 0.04)],
]
const NAMES: Dictionary[String, String] = {"dagger": "Daggers", "bladder": "Bladders, beet", "laurel": "Laurels", "crown": "Coronets", "glove": "Hands, burning", "letter": "Letters, forged", "star": "Comets"}
const WORDS: Array[String] = ["none", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
const CAN_BE_OVER: Array[String] = ["dagger", "bladder", "laurel", "glove", "letter"]
const HINT := "[A] [D]  Less or more      [Space]  Write it down      [W]  Back one      [Esc]  Leave"
const PAPER := Vector3(-1.22, 1.5, 0.2)

## Which good there is one too many of.
var over := "dagger"
var checked: Dictionary = {} # What was written down.
var times := 0

var _station: PropStation
var _nodes: Dictionary[String, Array] = {}
var _rows: Dictionary[String, Label3D] = {}
var _at := 0
var _count := 0
var _looking := Vector3.ZERO


func _ready() -> void:
	for good: Array in KEPT:
		var what := String(good[0])
		var mesh := RomeTiringGoods.item(what)
		var made: Array = []
		for i: int in int(good[1]) + 1:
			var one := part(mesh, (good[2] as Vector3) + (good[3] as Vector3) * i)
			one.rotation.y = 0.12 * sin(i * 3.7 + what.length())
			if what == "glove":
				one.rotation.y += 0.2
			made.append(one)
		_nodes[what] = made
		var last := (good[2] as Vector3) + (good[3] as Vector3) * (int(good[1]) - 0.5)
		var from := (good[2] as Vector3)
		var tall := 0.68 if what == "star" else 0.24
		handle("Take a " + String(RomeTiringGoods.TITLES[what]).to_lower(), Vector3(absf(last.x - from.x) + 0.2, tall, 0.34), Vector3((from.x + last.x) / 2.0, from.y + tall / 2.0, 0.06), func(player: Player) -> void:
			sound(S + "tick", from, -8.0, 0.7)
			Hands.of(player).take(RomeTiringGoods.held(what)))
		var tag := words("%s, %s" % [NAMES[what], WORDS[int(good[1])]], 0.034, Vector3((from.x + last.x) / 2.0, from.y - 0.033, 0.1985), Color("2a201a"), "hand")
		tag.visibility_range_end = 6.0
	_make_list()
	_station = station("Check the property list", HINT, Vector3(0.42, 0.62, 0.05), PAPER + Vector3(0, -0.02, 0), Vector3(-0.4, 1.5, 1.4), Vector3(0, 1.3, 0))
	_station.field_of_view = 50.0
	_station.began.connect(func() -> void:
		if checked.size() >= KEPT.size():
			checked.clear()
		_at = 0
		while checked.has(String(KEPT[_at][0])):
			_at += 1
		_looking = _place()
		_ask()
		set_process(true))
	_station.finished.connect(func() -> void:
		set_process(false)
		Captions.hush(self))
	_station.pressed.connect(_press)
	remember()
	_show()
	set_process(false)


func capture() -> Dictionary:
	return {"over": over, "checked": checked, "times": times}


func restore(state: Dictionary) -> void:
	over = String(state.get("over", over))
	times = int(state.get("times", 0))
	checked = {}
	for what: String in (state.get("checked", {}) as Dictionary):
		checked[what] = int(state.checked[what])
	_show()


func count_of(what: String) -> int:
	for good: Array in KEPT:
		if good[0] == what:
			return int(good[1]) + int(over == what)
	return 0


func _make_list() -> void:
	part(RomeTiringShapes.joined([[RomeTiringShapes.block(0.4, 0.58, 0.008), Vector3.ZERO, "#e9dcba"], [RomeTiringShapes.block(0.43, 0.03, 0.02), Vector3(0, 0.29, 0), "#5a3418"], [RomeTiringShapes.rod(0.008, 0.03), RomeTiringShapes.at(0, 0.29, 0.014, Vector3(90, 0, 0)), "#34322f"]]), PAPER)
	words("PROPERTIES", 0.045, PAPER + Vector3(0, 0.215, 0.006), Color("7a2a22"), "serif_bold")
	for i: int in KEPT.size():
		var row := words("", 0.04, PAPER + Vector3(-0.18, 0.145 - i * 0.052, 0.006), Color("2a201a"), "hand")
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_rows[String(KEPT[i][0])] = row
	words("Bier, one. Wants a leg.", 0.034, PAPER + Vector3(0, -0.238, 0.006), Color("7a2a22"), "hand")


func _show() -> void:
	for good: Array in KEPT:
		var what := String(good[0])
		(_nodes[what][int(good[1])] as Node3D).visible = over == what
		var mark := ""
		if checked.has(what):
			mark = "   ok" if checked[what] == int(good[1]) else "   " + str(checked[what]) + " !"
		_rows[what].text = "%d  %s%s" % [int(good[1]), NAMES[what], mark]
		_rows[what].modulate = Color("27406e") if checked.has(what) else Color("2a201a")


## Where the good being counted lies.
func _place() -> Vector3:
	var good := KEPT[_at]
	return (good[2] as Vector3) + (good[3] as Vector3) * (int(good[1]) / 2.0) + Vector3(0, 0.06, 0)


func _ask() -> void:
	_count = int(KEPT[_at][1])
	_tell()


func _tell() -> void:
	Captions.say(self, "%s. The list says %s.\nYou count:   <  %s  >" % [NAMES[String(KEPT[_at][0])], WORDS[int(KEPT[_at][1])], WORDS[_count]], 600.0)


func _press(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		_count = clampi(_count + (1 if event.is_action_pressed(&"right") else -1), 0, 9)
		sound(S + "tick", _place(), -14.0, 0.9 + _count * 0.04)
		_tell()
	elif event.is_action_pressed(&"forward") and _at > 0:
		_at -= 1
		_ask()
	elif event.is_action_pressed(&"fire"):
		_write()


func _write() -> void:
	var what := String(KEPT[_at][0])
	var real := count_of(what)
	if _count != real:
		sound(S + "tick", PAPER, -10.0, 0.5)
		Captions.say(self, "The shelf says otherwise. Count them again.\nYou count:   <  %s  >" % WORDS[_count], 600.0)
		return
	checked[what] = real
	sound(S + "quill", PAPER, -8.0)
	_show()
	if _at + 1 < KEPT.size():
		_at += 1
		_ask()
		return
	times += 1
	fact("property_list")
	_station.leave()
	Captions.say(self, "Everything is here, and one %s more. There is always one more. It is never the same thing." % String(RomeTiringGoods.TITLES[over]).to_lower(), 6.0)
	var rome := Rome.of(self)
	var next := CAN_BE_OVER[(CAN_BE_OVER.find(over) + 2) % CAN_BE_OVER.size()]
	if rome != null:
		rome.when_unseen(self, Vector3(0, 1.3, 0.1), func() -> void:
			over = next
			checked.clear()
			_show())
	else:
		over = next


func _process(delta: float) -> void:
	_looking = _looking.lerp(_place(), 1.0 - exp(-5.0 * delta))
	var at := to_global(Vector3(_looking.x * 0.86, _looking.y + 0.22, 1.02))
	_station.aim(Transform3D(Basis.looking_at(to_global(_looking) - at), at))
