class_name LitCase
extends Prop
## A glass case with a lamp in its lid. The labels lean on a rail outside the
## glass, where they can be picked up and read.

const FLOOR_HEIGHT := 0.8
const RAIL := Vector3(0, 0.836, 0.219)


func _ready() -> void:
	_fill()


## Override to put things inside.
func _fill() -> void:
	pass


## A label on the rail. `text` is in data/documents/arcade_decor.json.
func card(text: String, x: float) -> Document:
	var made := Document.new()
	made.name = "Card_" + text
	made.text = "arcade_decor/" + text
	made.lying = false
	made.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-55)), RAIL + Vector3(x, 0, 0))
	add_child(made)
	return made


## The light that falls out of the case. The bright strip is in the prop's data.
func light_up(xs: Array[float], color: Color) -> void:
	for x: float in xs:
		lamp(Vector3(x, 1.62, 0.12), color, 1.3, 1.7)
