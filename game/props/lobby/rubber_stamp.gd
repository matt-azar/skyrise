extends Prop
## A mail room stamp, its ink pad and a sheet to stamp. It marks a parcel or
## postcard the player carries, or else the sheet. The dial changes the words.

const KEPT := 14
const SHEET := Vector2(0.21, 0.28)
const REST := Vector3(-0.2, 0.0, -0.06)
const PAD := Vector3(-0.2, 0.022, 0.07)
const INKS: Array[String] = ["9c2a22", "24407e", "1d5a40", "3a3a3a"]

var word := 0
## Marks on the sheet: [x, z, turn, word, date].
var marks: Array = []

var _stamp: Node3D
var _page: Node3D
var _busy := false


func _ready() -> void:
	remember()
	rounded(Vector3(0.5, 0.006, 0.36), 0.002, Vector3(0.04, 0.003, 0), Lobby.COGNAC)
	box(Vector3(0.44, 0.001, 0.32), Vector3(0.04, 0.0065, 0), Lobby.GREEN_FELT)
	box(Vector3(SHEET.x, 0.002, SHEET.y), Vector3(0.1, 0.008, 0), Lobby.PAPER)
	rounded(Vector3(0.13, 0.018, 0.09), 0.004, Vector3(PAD.x, 0.012, PAD.z), Lobby.BLACK)
	box(Vector3(0.11, 0.002, 0.07), Vector3(PAD.x, 0.0215, PAD.z), "#3a1216 r1")
	Lobby.merge(self)
	_page = pivot(Vector3(0.1, 0.0095, 0))
	words("OUTGOING, LEVEL 1", 0.0095, Vector3(0, 0, -0.127), Color("3a3630"), "typed", _page).rotation.x = -PI / 2.0
	_stamp = pivot(REST + Vector3(0, 0.007, 0))
	rounded(Vector3(0.075, 0.02, 0.042), 0.003, Vector3(0, 0.012, 0), Lobby.WALNUT, _stamp)
	box(Vector3(0.07, 0.003, 0.037), Vector3(0, 0.0015, 0), "#701c1c r0.9", _stamp)
	lathe([Vector2(0.009, 0), Vector2(0.007, 0.015), Vector2(0.008, 0.03), Vector2(0.016, 0.045), Vector2(0.018, 0.058), Vector2(0.012, 0.07), Vector2(0, 0.074)], Vector3(0, 0.022, 0), Lobby.WALNUT, _stamp)
	lathe([Vector2(0.0095, 0), Vector2(0.0105, 0.002), Vector2(0.0105, 0.005), Vector2(0.0095, 0.007)], Vector3(0, 0.022, 0), Lobby.BRASS, _stamp)
	Lobby.merge(_stamp)
	handle("Stamp", Vector3(SHEET.x + 0.02, 0.05, SHEET.y), Vector3(0.1, 0.025, 0), _press)
	handle("Change the stamp", Vector3(0.12, 0.12, 0.1), REST + Vector3(0, 0.06, 0), func(_player: Player) -> void:
		word = (word + 1) % _words().size()
		sound("stamp_dial", REST, -8.0)
		create_tween().tween_property(_stamp, "rotation:y", _stamp.rotation.y + PI / 2.0, 0.2)
		Captions.say(self, _words()[word]))


func capture() -> Variant:
	return {"word": word, "marks": marks}


func restore(state: Variant) -> void:
	word = int((state as Dictionary).get("word", 0)) % _words().size()
	marks = (state as Dictionary).get("marks", [])
	for mark: Array in marks:
		_show_mark(mark)


func _words() -> Array:
	return Lobby.data().stamps


func _press(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var held := Hands.of(player).item
	if held != null and not held.data.get("stampable", false):
		held = null
	var reach := SHEET / 2.0 - Vector2(0.05, 0.045)
	var mark := [snappedf(randf_range(-reach.x, reach.x), 0.001), snappedf(randf_range(-reach.y + 0.02, reach.y), 0.001),
			snappedf(randf_range(-0.35, 0.35), 0.01), word, Lobby.today()]
	var goal := Vector3(0.1 + float(mark[0]), 0.01, float(mark[1]))
	if held != null: # Held over the sheet to be stamped.
		goal = to_local(held.global_position + held.global_basis.y * held.size.y)
	var home := REST + Vector3(0, 0.007, 0)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_stamp, "position", PAD + Vector3(0, 0.05, 0), 0.12)
	move.tween_property(_stamp, "position", PAD, 0.06)
	move.tween_callback(sound.bind("rubber_stamp", PAD, -16.0, 1.3))
	move.tween_property(_stamp, "position", goal + Vector3(0, 0.06, 0), 0.16)
	move.tween_property(_stamp, "position", goal, 0.05).set_ease(Tween.EASE_IN)
	move.tween_callback(func() -> void:
		sound("rubber_stamp", goal, -3.0, randf_range(0.95, 1.05))
		if held != null and is_instance_valid(held):
			_mark_item(held, mark)
		else:
			marks.append(mark)
			_show_mark(mark)
			if marks.size() > KEPT: # Someone changes the sheet.
				marks.clear()
				for old: Node in _page.get_children().slice(1):
					old.queue_free()
				sound("page", goal, -8.0))
	move.tween_interval(0.07)
	move.tween_property(_stamp, "position", goal + Vector3(0, 0.07, 0), 0.08)
	move.tween_property(_stamp, "position", home, 0.2)
	move.tween_callback(func() -> void: _busy = false)


func _show_mark(mark: Array) -> void:
	var label := _mark(mark, 0.0105, _page)
	label.position = Vector3(mark[0], 0.0004 + 0.0002 * (_page.get_child_count() % 12), mark[1])
	label.basis = Basis(Vector3.UP, float(mark[2])) * Basis(Vector3.RIGHT, -PI / 2.0)


func _mark_item(held: Held, mark: Array) -> void:
	held.data["stamped"] = _words()[int(mark[3])]
	var room := maxf(held.size.x, 0.05)
	var label := _mark(mark, minf(0.0105, room * 0.085), held)
	label.position = Vector3(float(mark[0]) * 0.3, held.size.y + 0.005, -held.size.z * 0.2)
	label.basis = Basis(Vector3.UP, float(mark[2])) * Basis(Vector3.RIGHT, -PI / 2.0)


func _mark(mark: Array, height: float, parent: Node3D) -> Label3D:
	var ink := Color(INKS[int(mark[3]) % INKS.size()])
	ink.a = 0.82
	var text := "%s\n%s\nSKYRISE MAIL ROOM" % [_words()[int(mark[3])], mark[4]]
	var label := words(text, height, Vector3.ZERO, ink, "bold", parent)
	label.line_spacing = -12.0
	return label
