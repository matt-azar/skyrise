extends Prop
## Dr. Hale's frock coat and hat on their hooks. The pockets are worth a look.

const POCKETS := [
	"A handkerchief, ironed in 1887.",
	"A list, in pencil: chalk, lime, moon (ask C.), candles.",
	"Two peppermints and the paper from a third.",
	"A train ticket he never used. The lecture ran long.",
	"A note, folded small: \"You were very good tonight. I heard every word. C.\"",
]

var found := 0

var _coat: Node3D
var _hat: Node3D


func _ready() -> void:
	remember()
	_coat = pivot(Vector3(-0.12, 0.04, 0.09))
	var cloth := "#15141a r0.95"
	part(Shapes.lathe(PackedVector2Array([Vector2(0.27, -1.16), Vector2(0.24, -0.9), Vector2(0.19, -0.56), Vector2(0.21, -0.3), Vector2(0.21, -0.14), Vector2(0.13, -0.05), Vector2(0.055, -0.02), Vector2(0.03, -0.01)]), Blocks.material(cloth), 20, Vector2(1.0, 0.34)), Vector3.ZERO, _coat)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.17, -0.1, 0.01), Vector3(side * 0.235, -0.24, 0.03), Vector3(side * 0.25, -0.46, 0.055), Vector3(side * 0.235, -0.68, 0.085)] as Array[Vector3], 0.047, cloth, _coat)
		cylinder(0.05, 0.05, Vector3(side * 0.235, -0.675, 0.085), "#1f1e28 r0.8", _coat)
		var lapel := part(Shapes.prism(PackedVector2Array([Vector2(0, -0.44), Vector2(side * 0.075, -0.16), Vector2(side * 0.1, -0.13), Vector2(side * 0.06, -0.05), Vector2(side * 0.015, -0.03)]), 0.008, Blocks.material("#24222c r0.45")), Vector3(0, 0, 0.074), _coat)
		lapel.rotation.x = -0.02
		for i: int in 3:
			ball(0.009, Vector3(side * 0.045, -0.46 - i * 0.07, 0.076), "#0c0c10 r0.2", _coat)
		rounded(Vector3(0.11, 0.035, 0.012), 0.004, Vector3(side * 0.125, -0.62, 0.066), "#1f1e28 r0.8", _coat)
	box(Vector3(0.03, 0.42, 0.006), Vector3(0, -0.2, 0.07), "#e4dfd0 r0.9", _coat)
	_hat = pivot(Vector3(0.25, 0.05, 0.14))
	lathe([Vector2(0.15, -0.006), Vector2(0.155, 0.0), Vector2(0.15, 0.006), Vector2(0.088, 0.008), Vector2(0.09, 0.03), Vector2(0.083, 0.09), Vector2(0.094, 0.166), Vector2(0.088, 0.172), Vector2(0, 0.172)], Vector3.ZERO, "#14100e r0.35", _hat)
	lathe([Vector2(0.09, 0.012), Vector2(0.0935, 0.014), Vector2(0.0915, 0.045), Vector2(0.088, 0.046)], Vector3.ZERO, "#24222c r0.4", _hat)
	_hat.rotation.x = 1.15
	handle("Look in the pockets", Vector3(0.5, 0.8, 0.28), Vector3(-0.12, -0.5, 0.12), func(_by: Player) -> void:
		sound("hospital_theater_rustle", Vector3(0, -0.5, 0.1), -14.0, 1.2)
		Captions.say(self, POCKETS[found % POCKETS.size()])
		found += 1)
	handle("Tip the hat", Vector3(0.26, 0.28, 0.24), Vector3(0.26, 0.08, 0.14), func(_by: Player) -> void:
		sound("hospital_theater_rustle", Vector3(0.25, 0.1, 0.1), -20.0, 1.5)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_hat, ^"rotation:x", 0.75, 0.3)
		tween.tween_property(_hat, ^"rotation:x", 1.15, 0.5))


func capture() -> Variant:
	return found


func restore(state: Variant) -> void:
	found = int(state)
