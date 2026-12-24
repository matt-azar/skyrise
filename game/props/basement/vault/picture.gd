extends Prop
## One of the shelter's notices, or another flat picture. Faces +Z.

@export var file := "posters.jpg"
## Which part of the picture, counted across and then down.
@export var index := 0
@export var across := 3
@export var down := 2
@export var width := 0.5
@export var height := 0.6875
@export var frame := ""
@export var glow := 0.0
@export var framed := 0.03
## Lies face up instead of hanging.
@export var flat := false


func _ready() -> void:
	if flat:
		rotate_object_local(Vector3.RIGHT, -PI / 2.0)
	@warning_ignore("integer_division")
	var part_at := Vector2(index % across, index / across) / Vector2(across, down)
	VaultKit.picture(self, file, Rect2(part_at, Vector2.ONE / Vector2(across, down)), Vector2(width, height), Vector3(0, 0, 0.012), glow)
	box(Vector3(width, height, 0.008), Vector3(0, 0, 0.005), "#cfc8b0 r0.8" if frame.is_empty() else frame)
	if not frame.is_empty():
		for side: float in [-1.0, 1.0]:
			box(Vector3(framed, height + framed * 2.0, 0.035), Vector3(side * (width + framed) / 2.0, 0, 0.0175), frame)
			box(Vector3(width, framed, 0.035), Vector3(0, side * (height + framed) / 2.0, 0.0175), frame)
