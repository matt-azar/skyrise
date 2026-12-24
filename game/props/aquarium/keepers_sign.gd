extends Prop
## A brass sign on a stand.

@export var title := "EXHIBIT 9"
@export var text := "is resting."
@export var small := "Thank you for your patience."


func _ready() -> void:
	var face := pivot(Vector3(0, 1.193, 0.0215))
	face.rotation.x = deg_to_rad(-14)
	words(title, 0.064, Vector3(0, 0.062, 0.001), Color("e6c98a"), "sign", face)
	words(text, 0.056, Vector3(0, -0.012, 0.001), Color("f4f3e6"), "serif", face)
	words(small, 0.024, Vector3(0, -0.084, 0.001), Color("b9cfc4"), "sign_light", face)
