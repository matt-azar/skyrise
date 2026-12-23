extends Prop
## Bronze letters over the hall's south windows.

@export var title := "THE WEXCOMBE MUSEUM OF NATURAL HISTORY"
@export var line := "Everything  That  Was  Here"
@export var height := 0.4


func _ready() -> void:
	var bronze := Color(0.2, 0.13, 0.06)
	words(title, height, Vector3(0, 0.16, 0.02), bronze, "deco")
	words(line, height * 0.5, Vector3(0, -0.24, 0.02), Color(0.3, 0.2, 0.1), "deco")
	for side: float in [-1.0, 1.0]:
		box(Vector3(2.4, 0.012, 0.012), Vector3(side * 3.6, -0.25, 0.01), "museum_brass")
