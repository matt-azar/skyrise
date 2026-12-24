extends Prop
## A wall of small paper windows, one for each night of the count. They start
## out lit and go dark as the count falls. Anyone can put up tonight's.

const COLUMNS := 42
const ROWS := 13
const STEP := Vector2(0.098, 0.132)
const ADDED := 14

var extra := 0

var _all: MultiMeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var random := RandomNumberGenerator.new()
	random.seed = 4112
	var card := QuadMesh.new()
	card.size = Vector2(0.078, 0.108)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/penthouse/model_paper_window.gdshader")
	card.material = paint
	var places: Array[Transform3D] = []
	var colors: Array[Color] = []
	var last := COLUMNS * ROWS - ADDED
	for i: int in COLUMNS * ROWS:
		var turn := Basis.from_euler(Vector3(random.randf_range(-0.16, 0.0), random.randf_range(-0.05, 0.05), random.randf_range(-0.05, 0.05)))
		places.append(Transform3D(turn, _spot(i) + Vector3(0, 0, random.randf() * 0.004)))
		var lit := random.randf() < pow(1.0 - float(i) / last, 1.6) if i < last - 1 else i == last - 1
		var glow := Color(0.86, 0.58, 0.24).lerp(Color(0.78, 0.46, 0.2), random.randf())
		colors.append(Color(glow if lit or i >= last else Color(0.05, 0.075, 0.09).lerp(Color(0.08, 0.1, 0.1), random.randf()), random.randf()))
	_all = PenthouseModelKit.many(self, card, places, colors)
	_handle = handle("Put up tonight's window", Vector3(0.5, 0.3, 0.3), Vector3(2.3, 0.78, 0.2), _put_up)
	_show()
	Blocks.light_from_probes(self)


## They fill the wall from the top left, a row at a time.
func _spot(i: int) -> Vector3:
	return Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * STEP.x, 2.86 - i / COLUMNS * STEP.y, 0.036)


func capture() -> Variant:
	return extra


func restore(state: Variant) -> void:
	extra = clampi(int(state), 0, ADDED)
	_show()


func _put_up(_player: Player) -> void:
	extra += 1
	sound("page", Vector3(2.0, 1.3, 0.2), -10.0, 1.3)
	Captions.say(self, "Lit. That makes %d." % (extra + 1) if extra < ADDED else "The wall is full.", 2.5)
	_show()


func _show() -> void:
	_all.multimesh.visible_instance_count = COLUMNS * ROWS - ADDED + extra
	_handle.enabled = extra < ADDED
