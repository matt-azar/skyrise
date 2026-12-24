extends Prop
## The pins on the noticeboard. The notes are props of their own.

const PINS: Array[Vector2] = [Vector2(-0.62, 0.385), Vector2(-0.33, 0.39), Vector2(-0.02, 0.4), Vector2(0.33, 0.355), Vector2(0.62, 0.38), Vector2(-0.6, -0.055), Vector2(-0.18, -0.09), Vector2(0.24, -0.02), Vector2(0.6, -0.04)]


func _ready() -> void:
	add_child(Kitchen.model("notice_pins", func(root: Node3D) -> void:
		for i: int in PINS.size():
			Kitchen.ball(root, Vector3(0.014, 0.014, 0.012), Vector3(PINS[i].x, PINS[i].y, 0.03), "#d88a28 r0.3" if i % 3 != 1 else "#202224 r0.3", 10)))
