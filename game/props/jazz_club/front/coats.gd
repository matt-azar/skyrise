class_name LullFrontCoats
extends Prop
## Coats on the hat check's rail, each with something in its pocket. One can be worn.
## The origin is on the floor, and the coats face +Z. The rail is the prop's boxes.

const RAIL := 1.72
## Its model, what is in the pocket, and how long the coat is.
const COATS: Array[Array] = [
	["CoatNavy", "Navy overcoat. There are two ticket stubs in the pocket.", 1.0],
	["CoatCamel", "Camel hair coat. There is a shopping list in the pocket: eggs, lamp oil, reeds.", 0.96],
	["CoatBlack", "Chesterfield. There is a tuning fork in the pocket.", 1.04],
	["CoatRed", "Red wool coat. There is a glove in the pocket.", 0.98],
	["CoatLoden", "Loden coat. There is a subway map in the pocket.", 1.0],
	["Raincoat", "Raincoat. The pockets are empty.", 1.02],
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


func _coat(root: Node3D, model: String, long: float) -> void:
	tube([Vector3(0, 0.05, 0), Vector3(0.022, 0.03, 0), Vector3(0, 0.0, 0), Vector3(0, -0.05, 0)], 0.003, LullFront.NICKEL, root)
	part(LullShapes.mesh(model), Vector3(0, -0.035, 0), root).scale.y = long


func capture() -> Array:
	return searched


func restore(state: Array) -> void:
	searched.assign(state.map(func(n: Variant) -> int: return int(n)))
