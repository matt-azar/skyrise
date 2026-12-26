extends Prop
## A steel desk. Its two drawer stacks stand on dark plinths, which are made here because its other
## parts carry baked light and must keep their shape.


func _ready() -> void:
	for x: float in [-0.53, 0.53]:
		box(Vector3(0.38, 0.062, 0.64), Vector3(x, 0.031, 0), "#1e1c1b r0.5")
