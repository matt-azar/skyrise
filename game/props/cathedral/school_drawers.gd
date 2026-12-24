class_name CathedralSchoolDrawers
extends Prop
## The library's catalogue. Each of thirty drawers slides out and has a card worth reading.

const WIDE := 0.22
const HIGH := 0.15
const ROWS := 6
const COLUMNS := 5
const PULL := 0.19

var out := -1

var _drawers: Array[Node3D] = []


func _ready() -> void:
	var letters := "ABCDEFGHIJKLMNOPQRSTUVWXYZÆŒ&?"
	for i: int in ROWS * COLUMNS:
		var drawer := pivot(Vector3((i % COLUMNS - 2) * WIDE, 0.512 + (ROWS - 1 - i / COLUMNS) * HIGH + 0.066, 0.47))
		var tag := TextMesh.new()
		tag.text = letters[i]
		tag.font = Lettering.font("serif_bold")
		tag.font_size = 32
		tag.pixel_size = 0.028 / 32.0
		tag.depth = 0.001
		tag.curve_step = 6.0
		tag.material = Blocks.material("#2a2622 r0.9")
		part(Ironwork.join([
			[Ironwork.box(Vector3(WIDE - 0.018, HIGH - 0.018, 0.018), 0.003, "cathedral_oak_loose"), Vector3.ZERO],
			[Blocks.box_mesh(Vector3(0.09, 0.042, 0.004), "#a8843f r0.32 m0.9"), Vector3(0, 0.024, 0.01)], [Blocks.box_mesh(Vector3(0.078, 0.032, 0.005), "#dccfae r0.9"), Vector3(0, 0.024, 0.0105)], [tag, Vector3(0, 0.024, 0.0132)],
			[Shapes.sphere(Vector3(0.026, 0.026, 0.026), Blocks.material("#a8843f r0.32 m0.9"), 8), Vector3(0, -0.032, 0.018)],
			[Blocks.box_mesh(Vector3(WIDE - 0.03, 0.006, 0.36), "#7a5a3a r0.8"), Vector3(0, -0.055, -0.19)], [Blocks.box_mesh(Vector3(WIDE - 0.05, 0.085, 0.30), "#d5c7a2 r0.95"), Vector3(0, -0.012, -0.19)],
		]), Vector3.ZERO, drawer)
		drawer.set_meta(&"letter", letters[i])
		handle("Pull out %s" % letters[i], Vector3(WIDE - 0.02, HIGH - 0.02, 0.05), Vector3(0, 0, 0.01), func(_player: Player) -> void: pull(i), drawer)
		_drawers.append(drawer)


func pull(i: int) -> void:
	sound("cathedral_school_drawer", _drawers[i].position, -9.0, randf_range(0.95, 1.1))
	if out >= 0:
		_slide(out, 0.0)
	if out == i:
		out = -1
		return
	out = i
	_slide(i, PULL)
	var cards: Array = CathedralSchoolKit.words().cards
	Captions.say(self, cards[i % cards.size()], 6.0)


func _slide(i: int, to: float) -> void:
	create_tween().tween_property(_drawers[i], "position:z", 0.47 + to, 0.28).set_trans(Tween.TRANS_SINE)
