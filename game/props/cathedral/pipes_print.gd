class_name CathedralPipesPrint
extends Prop
## An engraving in an oak frame, from the atlas to a French organ builder's manual of 1849.
## The sheet comes from tools/cathedral/pipes_prints.py.

const CELLS: Dictionary[String, Rect2] = { # Parts of the sheet
	"bellows": Rect2(0.0, 0.135, 0.3333, 0.23), "inside": Rect2(0.3333, 0.0, 0.3333, 0.5), "case": Rect2(0.6667, 0.0, 0.3333, 0.5),
	"tools": Rect2(0.0, 0.5, 0.3333, 0.5), "gothic": Rect2(0.3333, 0.5, 0.3333, 0.5), "small": Rect2(0.6667, 0.5, 0.3333, 0.5),
}
const ABOUT: Dictionary[String, String] = {
	"bellows": "One plays, one pumps. Paris, 1849, after an older plate. Someone has written \"us\" under the one pumping.",
	"inside": "Inside a great organ, seen from behind the pipes. The church is beyond. Paris, 1849.",
	"case": "An organ case in the French taste. In pencil: \"Too many cherubs.\"",
	"tools": "A builder's tools. The compasses and the tuning cones have not changed.",
	"gothic": "A Gothic case. In pencil: \"This. But leave room for the window.\"",
	"small": "Small organs, and a very old one worked by two men standing on the bellows.",
}

@export var picture := "case"
@export var height := 0.6
@export var at := Vector3(0, 1.6, 0.0)


func _ready() -> void:
	var cell := CELLS[picture]
	var size := Vector2(height * cell.size.x * 1920.0 / (cell.size.y * 1920.0), height)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-size.x, -size.y, 0) / 2.0, Vector3(-size.x, size.y, 0) / 2.0, Vector3(size.x, size.y, 0) / 2.0, Vector3(size.x, -size.y, 0) / 2.0])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(cell.position.x, cell.end.y), cell.position, Vector2(cell.end.x, cell.position.y), cell.end])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, Blocks.material("cathedral_pipes_prints"))
	part(mesh, at + Vector3(0, 0, 0.022))
	const EDGE := 0.035
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(EDGE, size.y + EDGE * 2.0, 0.04), 0.008, at + Vector3(side * (size.x + EDGE) / 2.0, 0, 0.02), "#33231a r0.5")
		rounded(Vector3(size.x, EDGE, 0.04), 0.008, at + Vector3(0, side * (size.y + EDGE) / 2.0, 0.02), "#33231a r0.5")
	box(Vector3(size.x, size.y, 0.01), at + Vector3(0, 0, 0.012), "#33231a r0.7")
	handle("Look at the engraving", Vector3(size.x, size.y, 0.06), at + Vector3(0, 0, 0.03), func(_player: Player) -> void:
		Captions.say(self, ABOUT[picture], 5.0))
