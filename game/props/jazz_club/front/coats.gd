class_name LullFrontCoats
extends Prop
## Coats on the hat check's rail, each with something in its pocket. One can be worn.
## The origin is on the floor, and the coats face +Z. The rail is the prop's boxes.

const RAIL := 1.72
## Cloth, what is in the pocket, and how long the coat is.
const COATS: Array[Array] = [
	["#2f3a52 r0.95", "Navy overcoat. In the pocket: two ticket stubs and a wishbone.", 1.0],
	["#6b4c33 r0.95", "Camel hair. In the pocket: a list. Eggs, lamp oil, reeds.", 0.96],
	["#1d1c20 r0.95", "Chesterfield. In the pocket: a tuning fork. It says A. Someone has scratched “no.”", 1.04],
	["#73303a r0.9", "Lady’s red wool. In the pocket: one long glove, right hand.", 0.98],
	["#4b5442 r0.95", "Loden. In the pocket: a map of this floor. It has one more door on it.", 1.0],
	["#a7a297 r0.95", "Raincoat. It is wet. It has not rained up here.", 1.02],
]

var searched: Array[int] = []

var _coats: Array[Node3D] = []


func _ready() -> void:
	remember()
	for i: int in COATS.size():
		var hook := pivot(Vector3(-0.5 + i * 0.2, RAIL, 0))
		hook.rotation.y = -1.15
		_coat(hook, COATS[i][0], COATS[i][2])
		LullFront.merge(hook)
		_coats.append(hook)
		handle("Search the pockets", Vector3(0.18, 0.95, 0.4), Vector3(-0.5 + i * 0.2, 1.12, 0.03), func(_player: Player) -> void:
			sound("jazz_front_fold", hook.position, -9.0, 0.85)
			var tween := create_tween().set_trans(Tween.TRANS_SINE)
			for angle: float in [0.09, -0.06, 0.03, 0.0]:
				tween.tween_property(hook, "rotation:z", angle, 0.22)
			if not searched.has(i):
				searched.append(i)
			Captions.say(self, COATS[i][1], 5.5))


func _coat(root: Node3D, cloth: String, long: float) -> void:
	var felt := Blocks.material(cloth)
	tube([Vector3(0, 0.05, 0), Vector3(0.022, 0.03, 0), Vector3(0, 0.0, 0), Vector3(0, -0.02, 0)], 0.003, LullFront.NICKEL, root)
	tube([Vector3(-0.18, -0.09, 0), Vector3(-0.05, -0.03, 0), Vector3(0.05, -0.03, 0), Vector3(0.18, -0.09, 0)], 0.009, LullFront.DARK_WOOD, root)
	var hem := -1.12 * long
	part(Shapes.lathe(PackedVector2Array([Vector2(0.2, hem), Vector2(0.21, hem + 0.03), Vector2(0.178, -0.7), Vector2(0.155, -0.48), Vector2(0.168, -0.3), Vector2(0.184, -0.17), Vector2(0.165, -0.115), Vector2(0.1, -0.07), Vector2(0.055, -0.045), Vector2(0.05, -0.01)]), felt, 16, Vector2(1.0, 0.42)), Vector3.ZERO, root)
	for side: float in [-1.0, 1.0]:
		var arm := part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.66), Vector2(0.05, -0.66), Vector2(0.054, -0.6), Vector2(0.05, -0.35), Vector2(0.062, -0.08), Vector2(0.04, -0.01), Vector2(0, 0.0)]), felt, 10), Vector3(side * 0.165, -0.11, 0.01), root)
		arm.rotation = Vector3(-0.04, 0, side * 0.1)
		var lapel := part(Shapes.prism(PackedVector2Array([Vector2(0, -0.34), Vector2(side * 0.085, -0.13), Vector2(side * 0.06, -0.11), Vector2(side * 0.085, -0.085), Vector2(side * 0.04, -0.03), Vector2(0, -0.08)]), 0.01, felt), Vector3(side * 0.004, 0, 0.072), root)
		lapel.rotation = Vector3(-0.06, side * 0.2, 0)
		rounded(Vector3(0.1, 0.035, 0.01), 0.004, Vector3(side * 0.095, -0.64, 0.066), cloth, root).rotation = Vector3(-0.09, side * 0.4, 0)
	for i: int in 3:
		cylinder(0.012, 0.008, Vector3(-0.012, -0.4 - i * 0.13, 0.074 + i * 0.004), LullFront.BLACK, root).rotation.x = PI / 2.0


func capture() -> Array:
	return searched


func restore(state: Array) -> void:
	searched.assign(state.map(func(n: Variant) -> int: return int(n)))
