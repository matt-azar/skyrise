extends Prop
## A music stand with a sheet on it. Its desk goes up and down.

const SHEETS: Array[String] = ["alto", "bass", "treble", "gallery"]
const HEIGHTS: Array[float] = [1.0, 1.12, 1.26]

@export var sheet := 0

var at := 1

var _desk: Node3D
var _paper: Document


func _ready() -> void:
	remember()
	_desk = pivot(Vector3(0, HEIGHTS[at], 0))
	var iron := "cathedral_iron"
	var pieces: Array[Array] = [
		[Ironwork.rod(Vector3(0, -0.2, 0), Vector3(0, 0.12, 0), 0.008, iron), Vector3.ZERO],
		[Blocks.box_mesh(Vector3(0.44, 0.012, 0.05), iron), Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.005, 0.03))],
	]
	for x: float in [-0.21, -0.07, 0.07, 0.21]:
		pieces.append([Ironwork.rod(Vector3(x, 0.0, 0.01), Vector3(x, 0.3, -0.1), 0.004, iron, 5), Vector3.ZERO])
	pieces.append([Ironwork.rod(Vector3(-0.21, 0.3, -0.1), Vector3(0.21, 0.3, -0.1), 0.005, iron, 5), Vector3.ZERO])
	part(Ironwork.join(pieces, "cathedral_school_stand"), Vector3.ZERO, _desk)
	_paper = Document.new()
	_paper.text = "cathedral_school/part_" + SHEETS[sheet]
	_paper.lying = false
	_paper.position = Vector3(0, 0.155, -0.036)
	_paper.rotation.x = -0.35
	_desk.add_child(_paper)
	handle("Raise or lower the stand", Vector3(0.12, 0.7, 0.12), Vector3(0, 0.55, 0), func(_player: Player) -> void:
		at = (at + 1) % HEIGHTS.size()
		sound("cathedral_school_tin", Vector3(0, 1, 0), -10.0, 0.7)
		create_tween().tween_property(_desk, "position:y", HEIGHTS[at], 0.35).set_trans(Tween.TRANS_SINE))


func capture() -> Variant:
	return at


func restore(state: Variant) -> void:
	at = clampi(int(state), 0, HEIGHTS.size() - 1)
	_desk.position.y = HEIGHTS[at]
