extends PenthouseRoom
## A wardrobe to look through. The clothes slide along the rail one by one, and
## coats have pockets.

const RAIL := 1.86

@export var guest := false

## Kind, cloth, second cloth, what it is, and what is in the pocket.
const CLOTHES: Array[Array] = [
	["coat", "#24282c r0.9", "#101214 r0.5", "A black overcoat. Brushed, and still a little cold.", "A matchbook from the Halcyon Room. One match left."],
	["jacket", "#15181a r0.8", "#0c0d0e r0.3", "A dinner jacket. A dried green carnation in the lapel.", "Place cards, blank, tied with thread."],
	["gown", "pent_velvet", "pent_brass", "A long green gown. It has danced.", ""],
	["coat", "#6b5a42 r0.95", "#4a3d2c r0.9", "A camel coat. The city's rain is still in it.", "PIECE"],
	["shirt", "#dcd8cc r0.9", "#c8c2b2 r0.9", "White shirts, one hanger for all three.", ""],
	["cape", "#1b2430 r0.8", "pent_rust", "An opera cape, lined in rust silk.", "A program: The Long Interval, in two acts. The second act is crossed out."],
	["jacket", "#4a4f4c r0.95", "#3a3e3c r0.9", "A gray tweed. Leather at the elbows, chalk on the cuff.", "A pencil stub and a paper: 4,112. It has been folded for a long time."],
	["robe", "pent_rust", "pent_cream", "A silk robe, embroidered A.V.", "A cough drop. You leave it."],
	["coat", "#2c3a34 r0.95", "#1c2622 r0.9", "A green raincoat, one size smaller than everything else.", "Elevator tokens? No. Buttons. All the same."],
]
const DRESS: Array[Array] = [["dress", "#b9a878 r0.4", "pent_brass", "One dress, the color of lamplight. The tag says Ivy. It has never been worn.", ""]]

var _hung: Array[Node3D] = []
var _rows: Array[Array] = []
var _chosen := 0
var _station: PropStation
var _wide := 1.0


func _ready() -> void:
	remember()
	_wide = 0.62 if guest else 1.06
	var leaf := Vector3(0.72 if guest else 1.17, 1.98, 0.028)
	for side: float in [-1.0, 1.0]:
		var hinge := door(Vector3(side * (leaf.x + 0.004), 1.17, 0.315), leaf, -side, "the wardrobe", "pent_walnut", 112.0)
		_decorate(hinge, leaf, side)
		await FloorManager.breathe(self)
	for one: Moving in moving: # Both doors go together.
		one.changed = func(now: bool, instant: bool) -> void:
			for other: Moving in moving:
				if other != one and other.is_open != now:
					move(other, now, instant)
			if _station != null:
				_station.enabled = now
	var rail := cylinder(0.012, 2.0 * _wide + 0.16, Vector3(0, RAIL, 0), "pent_brass")
	rail.rotation.z = PI / 2.0
	_rows.assign(DRESS if guest else CLOTHES)
	if guest:
		for i: int in 9:
			_rows.insert(i if i < 5 else i + 1, ["hanger", "", "", "", ""])
	for row: Array in _rows:
		var one := pivot(Vector3(0, RAIL, 0))
		_make(one, row)
		merge_parts(one)
		_hung.append(one)
		await FloorManager.breathe(self)
	_chosen = 5 if guest else 0
	_station = station("Look through the clothes", "", Vector3(_wide * 2.0, 1.3, 0.3), Vector3(0, 1.35, 0.14), Vector3(0, 1.5, 1.45), Vector3(0, 1.28, 0))
	_station.enabled = false
	var glow := lamp(Vector3(0, 1.75, 0.5), Color("ffd09a"), 0.8, 2.4) # Only while looking, to see dark cloth by.
	glow.hide()
	_station.finished.connect(glow.hide)
	_station.began.connect(func() -> void:
		glow.show()
		_describe(true)
		set_process(true))
	_station.pressed.connect(_on_pressed)
	_place(1.0)
	set_process(false)


func _decorate(hinge: Node3D, leaf: Vector3, side: float) -> void:
	# Half a sunrise on each door, so the pair makes a whole one.
	var middle := -side * leaf.x
	for i: int in 5:
		var angle := PI / 2.0 * (i + 0.5) / 5.0
		var way := Vector3(side * sin(angle), cos(angle), 0)
		var ray := box(Vector3(0.006, 0.44, 0.003), Vector3(middle, -0.2, 0.0155) + way * (0.36 if leaf.x > 0.6 else 0.3), "pent_brass", hinge)
		ray.rotation.z = -side * angle
	for step: int in 3:
		box(Vector3(0.004, 1.86 - step * 0.12, 0.003), Vector3(-side * (0.05 + step * 0.02), 0, 0.0155), "pent_brass", hinge)
	rounded(Vector3(0.018, 0.34, 0.03), 0.008, Vector3(middle + side * 0.035, -0.12, 0.034), "pent_brass", hinge)
	ball(0.02, Vector3(middle + side * 0.035, 0.07, 0.03), "pent_brass", hinge)
	merge_parts(hinge)


## Builds one garment hanging from y = 0, its shoulders along Z.
func _make(one: Node3D, row: Array) -> void:
	var kind := String(row[0])
	var turn := pivot(Vector3.ZERO, one)
	turn.rotation.y = PI / 2.0
	tube([Vector3(0, -0.075, 0), Vector3(0, -0.02, 0), Vector3(0.016, 0.0, 0), Vector3(0.012, 0.017, 0), Vector3(-0.006, 0.02, 0), Vector3(-0.015, 0.008, 0)], 0.0022, "pent_brass", turn)
	tube([Vector3(-0.2, -0.14, 0), Vector3(-0.1, -0.095, 0), Vector3(0, -0.075, 0), Vector3(0.1, -0.095, 0), Vector3(0.2, -0.14, 0)], 0.008, "pent_walnut", turn)
	if kind == "hanger":
		tube([Vector3(-0.19, -0.14, 0), Vector3(0.19, -0.14, 0)], 0.005, "pent_walnut", turn)
		return
	var main := cloth(row[1])
	var second := String(row[2])
	var hem := -1.2
	var outline: Array[Vector2] = []
	match kind:
		"coat": outline = [Vector2(0.235, -1.25), Vector2(0.225, -0.95), Vector2(0.2, -0.6), Vector2(0.215, -0.3), Vector2(0.215, -0.19), Vector2(0.17, -0.12), Vector2(0.075, -0.085)]
		"robe": outline = [Vector2(0.24, -1.3), Vector2(0.21, -0.9), Vector2(0.18, -0.62), Vector2(0.2, -0.3), Vector2(0.21, -0.19), Vector2(0.17, -0.12), Vector2(0.075, -0.085)]
		"jacket": outline = [Vector2(0.215, -0.82), Vector2(0.2, -0.6), Vector2(0.185, -0.52), Vector2(0.21, -0.28), Vector2(0.215, -0.19), Vector2(0.17, -0.12), Vector2(0.075, -0.085)]
		"shirt": outline = [Vector2(0.2, -0.8), Vector2(0.195, -0.5), Vector2(0.205, -0.25), Vector2(0.2, -0.18), Vector2(0.16, -0.12), Vector2(0.065, -0.075)]
		"cape": outline = [Vector2(0.27, -1.2), Vector2(0.25, -0.8), Vector2(0.225, -0.4), Vector2(0.2, -0.2), Vector2(0.15, -0.13), Vector2(0.075, -0.07)]
		"gown": outline = [Vector2(0.28, -1.5), Vector2(0.2, -1.1), Vector2(0.15, -0.75), Vector2(0.115, -0.5), Vector2(0.15, -0.3), Vector2(0.15, -0.2), Vector2(0.12, -0.17)]
		"dress": outline = [Vector2(0.27, -1.25), Vector2(0.24, -1.0), Vector2(0.15, -0.72), Vector2(0.125, -0.52), Vector2(0.155, -0.3), Vector2(0.16, -0.21), Vector2(0.13, -0.17)]
	hem = outline[0].y
	var folds := {"coat": 7, "robe": 8, "jacket": 5, "shirt": 6, "cape": 11, "gown": 12, "dress": 13}[kind] as int
	part(folded(outline, Vector2(1.0, 0.34), folds, 0.09 if kind in ["coat", "jacket", "shirt"] else 0.17, main), Vector3.ZERO, turn)
	if kind in ["coat", "jacket", "robe", "shirt"]:
		var cuff := -0.72
		for side: float in [-1.0, 1.0]:
			var sleeve := folded([Vector2(0.056, cuff), Vector2(0.058, -0.45), Vector2(0.062, -0.25), Vector2(0.05, -0.15), Vector2(0.012, -0.12)], Vector2(0.95, 1.05), 4, 0.06, main)
			part(sleeve, Vector3(side * 0.2, 0, 0.015), turn).rotation.z = side * 0.06
			if kind == "robe":
				cylinder(0.063, 0.07, Vector3(side * 0.245, cuff + 0.04, 0.015), second, turn).rotation.z = side * 0.06
			# Lapels, lying on the chest.
			var lapel := box(Vector3(0.035 if kind != "shirt" else 0.02, 0.36 if kind != "robe" else 0.7, 0.006), Vector3(side * 0.046, -0.28 if kind != "robe" else -0.42, 0.073), second, turn)
			lapel.rotation = Vector3(-0.03, 0, side * 0.17)
		if kind != "robe":
			for i: int in 3:
				ball(0.008, Vector3(0.008, -0.44 - i * 0.12, 0.071), second if kind != "shirt" else "#a8a08c r0.4", turn)
		if kind in ["coat", "jacket"]:
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.1, 0.022, 0.006), 0.003, Vector3(side * 0.115, -0.6, 0.066), second, turn)
	if kind == "robe":
		rounded(Vector3(0.37, 0.05, 0.135), 0.02, Vector3(0, -0.62, 0), second, turn)
		rounded(Vector3(0.04, 0.42, 0.01), 0.004, Vector3(0.05, -0.83, 0.075), second, turn)
	if kind == "cape":
		rounded(Vector3(0.05, 0.9, 0.01), 0.004, Vector3(0.0, -0.65, 0.082), second, turn)
		ball(0.013, Vector3(0, -0.14, 0.055), "pent_brass", turn)
	if kind in ["gown", "dress"]:
		for side: float in [-1.0, 1.0]:
			tube([Vector3(side * 0.11, -0.18, 0.02), Vector3(side * 0.115, -0.11, 0.0), Vector3(side * 0.11, -0.18, -0.03)], 0.004, String(row[1]), turn)
		for i: int in 3:
			part(folded([Vector2(0.126 + i * 0.004, -0.55 - i * 0.02), Vector2(0.126 + i * 0.004, -0.535 - i * 0.02)], Vector2(1.03, 0.4), 6, 0.0, Blocks.material(second)), Vector3.ZERO, turn)
	if kind == "dress":
		box(Vector3(0.03, 0.05, 0.001), Vector3(0.13, -0.27, 0.06), "#efe6d0 r0.9", turn)


## Spreads the clothes, leaving room round the chosen one.
func _place(amount: float) -> void:
	var looking := _station != null and _station.in_use()
	for i: int in _hung.size():
		var along := lerpf(-_wide, _wide, (i + 0.5) / _hung.size())
		var turn := 0.05 * sin(i * 2.4)
		var out := 0.0
		if looking:
			var step := i - _chosen
			along = signf(step) * (0.3 + (absf(step) - 1.0) * minf(0.085, (_wide - 0.32) / maxf(_hung.size() - 2, 1))) if step != 0 else 0.0
			turn = -1.25 if step == 0 else turn
			out = 0.12 if step == 0 else 0.0
		_hung[i].position.x = lerpf(_hung[i].position.x, along, amount)
		_hung[i].position.z = lerpf(_hung[i].position.z, out, amount)
		_hung[i].rotation.y = lerpf(_hung[i].rotation.y, turn, amount)


func _process(delta: float) -> void:
	_place(1.0 - exp(-7.0 * delta))
	if not _station.in_use() and absf(_hung[_chosen].position.z) < 0.001:
		set_process(false)


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0:
		var next := clampi(_chosen + step, 0, _rows.size() - 1)
		if next != _chosen:
			_chosen = next
			sound(S + "hangers", Vector3(0, RAIL, 0), -14.0, randf_range(0.92, 1.1))
			_describe(false)
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
		_check_pocket()


func _describe(first: bool) -> void:
	var row: Array = _rows[_chosen]
	var words := String(row[3])
	if row[0] == "hanger":
		words = "" if not first else "Nine empty hangers, ready."
		if not first:
			var count := _rows.slice(0, _chosen + 1).filter(func(other: Array) -> bool: return other[0] == "hanger").size()
			words = "An empty hanger. That makes %d." % count
	if not words.is_empty():
		Captions.say(self, words)
	_station.say_hint("[A] [D]  Slide the hangers" + ("      [E]  Check the pockets" if not String(row[4]).is_empty() else "") + "      [Esc]  Step back")


func _check_pocket() -> void:
	var found := String(_rows[_chosen][4])
	if found.is_empty():
		return
	sound(S + "cloth", Vector3(0, 1.3, 0.2), -8.0)
	if found != "PIECE":
		Captions.say(self, found)
		return
	if Hands.has(self, "puzzle_piece") or Facts.has("penthouse.jigsaw"):
		Captions.say(self, "Only lint, now.")
		return
	Captions.say(self, "A piece of a jigsaw puzzle: one lit window.")
	Hands.of(_station.player).take(lost_piece())
	fact("puzzle_piece")


## The piece that is missing from the guest room's puzzle.
static func lost_piece() -> Held:
	var piece := Held.new(&"puzzle_piece", "Puzzle piece", Vector3(0.1, 0.008, 0.1))
	var shape := MeshInstance3D.new()
	shape.mesh = PenthouseJigsaw.piece_mesh(PenthouseJigsaw.LOST)
	shape.position.y = 0.002
	piece.add_child(shape)
	piece.pose = Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0.13, -0.13, -0.33))
	return piece
