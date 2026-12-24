class_name LabHangarMarks
extends Prop
## Stencils and signs on the hangar's walls, as one mesh. It stands at the plan's origin.

const NORTH := -14.85
const SOUTH := -2.3
const WEST := -19.835
const EAST := 3.9
const BLACK := "#34332f r0.95"


func _ready() -> void:
	var made := BowlingAssembly.new()
	made.text("1", 3.6, Vector3(WEST + 0.006, 4.9, -12.7), BLACK, "bold", Vector3(0, 90, 0))
	made.text("BAY", 0.8, Vector3(WEST + 0.006, 6.0, -10.3), BLACK, "bold", Vector3(0, 90, 0))
	made.text("LEAVE THE LIGHT ON", 0.42, Vector3(WEST + 0.006, 4.75, -6.6), BLACK, "bold", Vector3(0, 90, 0))
	made.text("HANGAR", 0.62, Vector3(-9.0, 5.35, SOUTH - 0.006), BLACK, "bold", Vector3(0, 180, 0))
	made.text("51", 1.5, Vector3(-17.4, 5.0, SOUTH - 0.006), BLACK, "bold", Vector3(0, 180, 0))
	made.text("BAY DOORS", 0.24, Vector3(-17.2, 2.55, NORTH + 0.006), BLACK, "bold")
	made.text("GALLERY", 0.3, Vector3(-1.6, 5.55, NORTH + 0.006), BLACK, "bold")
	made.text("PHYSICS", 0.2, Vector3(EAST - 0.006, 2.45, -3.7), BLACK, "bold", Vector3(0, -90, 0))
	made.text("6.2 M CLEAR", 0.16, Vector3(-15.3, 5.9, NORTH + 0.006), BLACK, "bold")
	part(made.build(), Vector3.ZERO)
	LabHangarKit.faces(self, [
		["sign_doors", Vector2(0.72, 0.512), Vector3(-15.35, 2.05, NORTH + 0.012)],
		["sign_field", Vector2(0.72, 0.512), Vector3(-6.05, 2.1, SOUTH - 0.012), Vector3(0, 180, 0)],
		["sign_field", Vector2(0.72, 0.512), Vector3(1.9, 1.75, SOUTH - 0.012), Vector3(0, 180, 0)],
		["sign_over", Vector2(0.62, 0.441), Vector3(-5.2, 2.35, SOUTH - 0.012), Vector3(0, 180, 0)],
		["sign_scrap", Vector2(0.62, 0.441), Vector3(WEST + 0.012, 2.0, -4.0), Vector3(0, 90, 0)],
		["blackboard", Vector2(2.0, 1.087), Vector3(WEST + 0.05, 2.52, -9.6), Vector3(0, 90, 0)],
		["blueprint", Vector2(0.62, 0.427), Vector3(-18.5, 1.6, NORTH + 0.012), Vector3(0, 0, 1.5)],
	])
