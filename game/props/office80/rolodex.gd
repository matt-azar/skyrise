extends Prop
## A wheel of cards with everyone Brandt might need. Some of the notes are his.

const AXLE := Vector3(0, 0.082, 0)
const NEAR := 0.022
const CARD := Vector2(0.104, 0.062)
const LEAN := -0.24
const DOWN := 1.95

var card := 0

var _station: PropStation
var _knobs: Node3D
var _front: Array = []
var _moving: Array = []
var _tween: Tween


func _ready() -> void:
	remember()
	var fan := pivot(AXLE)
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for i: int in 34:
		var angle := lerpf(LEAN - 0.09, -2.5, i / 33.0) if i < 24 else lerpf(DOWN + 0.05, 2.9, (i - 24) / 9.0)
		_blank(fan, angle + random.randf_range(-0.012, 0.012), "#ece6d4 r0.9" if i % 5 else "#d8c8a0 r0.9")
	Office80Brandt.fuse(fan)
	_knobs = pivot(AXLE)
	for side: float in [-1.0, 1.0]:
		cylinder(0.027, 0.016, Vector3(side * 0.077, 0, 0), "#1c1a18 r0.45", _knobs).rotation.z = PI / 2.0
		for i: int in 14:
			box(Vector3(0.0165, 0.003, 0.004), Vector3(side * 0.077, 0.0265 * cos(TAU * i / 14.0), 0.0265 * sin(TAU * i / 14.0)), "#1c1a18 r0.45", _knobs).rotation.x = TAU * i / 14.0
	cylinder(0.02, 0.14, Vector3.ZERO, "#2a2825 r0.5", _knobs).rotation.z = PI / 2.0
	Office80Brandt.fuse(_knobs)
	_front = _leaf()
	_moving = _leaf()
	(_moving[0] as Node3D).hide()
	_station = station("Look through the cards", "[A] [D] or wheel  Turn     [Q]  Next letter", Vector3(0.2, 0.17, 0.17), Vector3(0, 0.085, 0), Vector3(0, 0.215, 0.235), Vector3(0, 0.128, -0.012))
	_station.field_of_view = 36.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		var step := Office80Brandt.step_of(event)
		if step == 0 and event.is_action_pressed(&"interact"):
			step = 1
		if step != 0:
			turn(step)
		elif event.is_action_pressed(&"extra"):
			_next_letter())
	_write(_front, card)


func capture() -> Variant:
	return card


func restore(state: Variant) -> void:
	card = posmod(int(state), cards().size())
	_write(_front, card)


static func cards() -> Array:
	return Office80Brandt.data().cards


func turn(step: int) -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
	var old := card
	card = posmod(card + step, cards().size())
	var leaf := _moving[0] as Node3D
	leaf.show()
	_write(_moving, old if step > 0 else card)
	_write(_front, card if step > 0 else old)
	leaf.rotation.x = LEAN if step > 0 else DOWN
	_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if step > 0 else Tween.EASE_OUT)
	_tween.tween_property(leaf, "rotation:x", DOWN if step > 0 else LEAN, 0.16)
	_tween.parallel().tween_property(_knobs, "rotation:x", _knobs.rotation.x + step * 0.35, 0.16)
	_tween.tween_callback(func() -> void:
		leaf.hide()
		_write(_front, card))
	sound("office80_desk_card_flip", AXLE, -9.0, randf_range(0.94, 1.08))


func _next_letter() -> void:
	var letter := String(cards()[card].name)[0]
	var ahead := 1
	while ahead < cards().size() and String(cards()[posmod(card + ahead, cards().size())].name)[0] == letter:
		ahead += 1
	card = posmod(card + ahead - 1, cards().size())
	turn(1)


func _blank(parent: Node3D, angle: float, material: String) -> MeshInstance3D:
	var out := Vector3(0, cos(angle), sin(angle))
	var node := box(Vector3(CARD.x, CARD.y, 0.0005), out * (NEAR + CARD.y / 2.0), material, parent)
	node.rotation.x = angle
	return node


## A card with writing: the node, then its name, line, number, note and tab.
func _leaf() -> Array:
	var leaf := pivot(AXLE)
	leaf.rotation.x = LEAN
	_blank(leaf, 0.0, "#f0ead8 r0.9")
	box(Vector3(CARD.x - 0.008, 0.0006, 0.0002), Vector3(0, NEAR + 0.0435, 0.0004), "#b5562a r0.8", leaf)
	box(Vector3(0.014, 0.01, 0.0005), Vector3(0, NEAR + CARD.y + 0.004, 0), "#f0ead8 r0.9", leaf)
	Office80Brandt.fuse(leaf)
	var made: Array = [leaf]
	for row: Array in [["typed", 0.0082, 0.0495, Office80Brandt.INK], ["typed", 0.0056, 0.0375, Office80Brandt.INK], ["typed", 0.0082, 0.0285, Color("7a2a22")], ["hand", 0.0092, 0.0125, Office80Brandt.HAND], ["bold", 0.0085, CARD.y + 0.0042, Color("7a2a22")]]:
		var line := words("", row[1], Vector3(-CARD.x / 2.0 + 0.006, NEAR + float(row[2]), 0.0006), row[3], row[0], leaf)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.double_sided = false
		line.width = (CARD.x - 0.010) / line.pixel_size
		made.append(line)
	var note := made[4] as Label3D
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.line_spacing = -20.0
	var letter := made[5] as Label3D
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.width = 0.0
	letter.position.x = 0.0
	return made


func _write(leaf: Array, which: int) -> void:
	var entry: Dictionary = cards()[which]
	for pair: Array in [[1, entry.name], [2, entry.line], [3, entry.number], [4, entry.get("hand", "")], [5, String(entry.name)[0]]]:
		(leaf[pair[0]] as Label3D).text = pair[1]
