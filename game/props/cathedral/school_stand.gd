extends Prop
## A music stand with a sheet on it. Its desk goes up and down. Both parts are made by
## tools/cathedral/school_sculpt.py.

const SHEETS: Array[String] = ["alto", "bass", "treble", "gallery"]
const HEIGHTS: Array[float] = [1.0, 1.12, 1.26]

@export var sheet := 0

var at := 1

var _desk: Node3D
var _paper: Document


func _ready() -> void:
	remember()
	_desk = pivot(Vector3(0, HEIGHTS[at], 0))
	part(CathedralSchoolKit.carved("stand", "desk"), Vector3.ZERO, _desk)
	_paper = Document.new()
	_paper.text = "cathedral_school/part_" + SHEETS[sheet]
	_paper.lying = false
	_paper.position = Vector3(0, 0.1410, -0.0412) # On the ledge, a few millimeters before the board.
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
