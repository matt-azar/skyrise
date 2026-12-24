class_name PierSign
extends Prop
## A painted board with bulbs around it. It hangs on a wall or from wires, with
## its origin at the middle of the bottom edge and its face toward +Z.

@export_multiline var text := "CLOUD PIER"
@export_multiline var small := ""
@export var width := 2.0
@export var height := 0.6
@export var board := "pier_wall_coral"
@export var ink := Color("e2d2aa")
@export var font := "sign"
## Letter height in metres, or 0 to fill the board.
@export var letters := 0.0
@export var bulbs := true
## Steps a second for bulbs that chase.
@export var chase := 0.0
## Writes on the back too, for signs that hang in the open.
@export var both_sides := false


func _ready() -> void:
	rounded(Vector3(width, height, 0.05), 0.02, Vector3(0, height / 2.0, 0.025), "pier_iron_cream")
	rounded(Vector3(width - 0.07, height - 0.07, 0.03), 0.012, Vector3(0, height / 2.0, 0.042), board)
	if both_sides:
		rounded(Vector3(width - 0.07, height - 0.07, 0.03), 0.012, Vector3(0, height / 2.0, 0.008), board)
	for side: int in 2 if both_sides else 1:
		var face := pivot(Vector3(0, height / 2.0, 0.06 if side == 0 else -0.01))
		face.rotation.y = PI * side
		var lines := text.count("\n") + 1
		var room := height - 0.16
		var share := 0.7 if not small.is_empty() else 1.0
		var tall := letters if letters > 0.0 else room * share / lines / 1.15
		var label := words(text, tall, Vector3(0, room * (1.0 - share) / 2.0, 0), ink, font, face)
		_fit(label, width - 0.2)
		if not small.is_empty():
			_fit(words(small, room * 0.2, Vector3(0, -room * 0.37, 0), ink, "sign_light", face), width - 0.2)
		if bulbs:
			var half := Vector2(width / 2.0 - 0.018, height / 2.0 - 0.018)
			PierBulbs.along(face, PackedVector3Array([Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)]), 0.12, Color("ffb860"), chase, 0.016, true)


static func _fit(label: Label3D, most: float) -> void:
	var wide := label.get_aabb().size.x
	if wide > most:
		label.pixel_size *= most / wide
