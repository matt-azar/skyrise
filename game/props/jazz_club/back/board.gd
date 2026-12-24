class_name LullBackBoard
extends LullBackProp
## The blackboard headed TONIGHT. Whatever the player has done in the club gets chalked up,
## by whoever saw it, and only when nobody is looking. The rest are ghosts of old chalk.
## When the list is full, somebody adds a line.

const SLATE := preload("res://art/materials/jazz_back_slate.tres")
const WIDE := 2.9
const HIGH := 1.62
const LOW := 0.98 # The bottom of the slate.
const ROWS := 9
## Who chalks each line: font, height, color, tilt in degrees.
const HANDS: Dictionary[String, Array] = {
	"dolly": ["hand", 0.128, "f0c9c0", 1.6],
	"gus": ["typed", 0.066, "dfe6dc", 0.0],
	"vane": ["script", 0.108, "f4f0e2", -0.8],
	"hatch": ["hand", 0.14, "f2dc90", -2.6],
	"tibbs": ["serif_italic", 0.082, "f0eee6", 0.5],
	"sal": ["round", 0.078, "bcd3e8", 0.9],
}
const BY: Dictionary[String, String] = {"password": "sal", "hat": "dolly", "drink": "sal", "tables": "tibbs", "raid": "gus", "gin": "hatch", "sat_in": "vane", "solo": "vane", "every_chair": "hatch",
	"song": "dolly", "tap": "hatch", "spot": "gus", "riff": "vane", "record": "dolly", "picture": "dolly", "breakfast": "tibbs", "cat": "tibbs", "ledger": "gus"}

var written: Array[String] = []
var thanked := false

var _lines: Dictionary[String, Label3D] = {}
var _waiting := false
var _thanks: Label3D


func _ready() -> void:
	remember()
	var slate := MeshInstance3D.new()
	var face := QuadMesh.new()
	face.size = Vector2(WIDE, HIGH)
	face.material = SLATE
	slate.mesh = face
	slate.position = Vector3(0, LOW + HIGH / 2.0, 0.028)
	add_child(slate)
	var ids := Lull.NIGHT.keys()
	for i: int in ids.size():
		_lines[ids[i]] = _line(Lull.NIGHT[ids[i]], _spot(i), BY.get(ids[i], "dolly"), i)
	_thanks = _line("That’s everybody. Same time tomorrow?", Vector3(-0.72, LOW + 0.05, 0.034), "dolly", 3)
	_thanks.hide()
	handle("Look at the board", Vector3(WIDE, HIGH, 0.05), Vector3(0, LOW + HIGH / 2.0, 0.02), func(_player: Player) -> void: _read())
	for one: String in _lines:
		_show(one)
	var home := club()
	if home == null:
		return
	home.marked.connect(func(_id: String) -> void: _catch_up())
	home.restored.connect(_catch_up)
	if home.is_restored:
		_catch_up()


func _spot(i: int) -> Vector3:
	@warning_ignore("integer_division")
	return Vector3(-1.34 + 1.42 * (i / ROWS), LOW + HIGH - 0.4 - (i % ROWS) * 0.128, 0.034)


func _line(text: String, at: Vector3, who: String, i: int) -> Label3D:
	var hand: Array = HANDS[who]
	var label := words(text, float(hand[1]), at, Color(String(hand[2])), String(hand[0]))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.rotation.z = deg_to_rad(float(hand[3]) + sin(i * 2.7) * 0.5)
	return label


func _show(id: String) -> void:
	var done := id in written
	var color := Color(String(HANDS[BY.get(id, "dolly")][2]))
	color.a = 0.92 if done else 0.075
	_lines[id].modulate = color


## Chalks up what is owed, a line at a time, each once nobody is watching.
func _catch_up() -> void:
	if _waiting or club() == null:
		return
	_waiting = true
	var home := club()
	while is_inside_tree():
		var next := ""
		for id: String in _lines:
			if home.has_marked(id) and id not in written:
				next = id
				break
		if next.is_empty():
			break
		var spot := _lines[next].position
		await home.when_unseen(self, spot + Vector3(0.4, 0, 0), func() -> void:
			written.append(next)
			_show(next)
			sound("penthouse_chalk", spot, -8.0, randf_range(0.95, 1.1)))
		if not is_inside_tree():
			return
		await after(0.6)
	_waiting = false
	if written.size() >= _lines.size() and not thanked and is_inside_tree():
		await after(4.0)
		await home.when_unseen(self, _thanks.position, func() -> void:
			thanked = true
			_thank())


## The list is full: a line from everybody, and a locker with a name on it.
func _thank() -> void:
	_thanks.visible = thanked
	var home := club()
	if home != null and thanked:
		home.memory["back_full"] = true
		home.tell(&"back_full")


func _read() -> void:
	if thanked:
		say("“That’s everybody. Same time tomorrow?” Under it, in six kinds of chalk, six initials.")
	elif written.is_empty():
		say("TONIGHT. Whatever was on it has been wiped, but not well.")
	else:
		say("%d things tonight, in %s." % [written.size(), "one hand" if written.size() == 1 else "different hands"] if written.size() > 1 else "“%s.” The chalk is still soft." % Lull.NIGHT[written[0]])


func capture() -> Dictionary:
	return {"written": written, "thanked": thanked}


func restore(state: Dictionary) -> void:
	written.assign((state.get("written", []) as Array).filter(func(id: Variant) -> bool: return _lines.has(String(id))))
	thanked = bool(state.get("thanked", false))
	for one: String in _lines:
		_show(one)
	_thank()
	_catch_up()
