extends PenthouseRoom
## Two robes on two hooks, with initials.

const ROBES: Array[Array] = [
	["pent_cream", "A.V.", "Damp at the cuffs. A ticket for the cloakroom is still pinned to it."],
	["pent_velvet", "I.", "Dry, folded once, tied with ribbon. It has never been worn."],
]


func _ready() -> void:
	for i: int in 2:
		var robe := pivot(Vector3((i - 0.5) * 0.62, 1.72, 0.1))
		var body := folded([Vector2(0.21, -1.12), Vector2(0.185, -0.7), Vector2(0.15, -0.35), Vector2(0.1, -0.1), Vector2(0.03, 0.0)], Vector2(1.0, 0.45), 8, 0.16, cloth(ROBES[i][0]))
		part(body, Vector3.ZERO, robe)
		for side: float in [-1.0, 1.0]:
			part(folded([Vector2(0.06, -0.74), Vector2(0.055, -0.4), Vector2(0.03, -0.16)], Vector2(1, 0.8), 4, 0.1, cloth(ROBES[i][0])), Vector3(side * 0.15, 0, 0.02), robe)
		rounded(Vector3(0.05, 0.62, 0.012), 0.004, Vector3(0.02, -0.55, 0.082), "pent_brass" if i else "pent_rust", robe)
		merge_parts(robe)
		words(ROBES[i][1], 0.045, Vector3(-0.07, -0.42, 0.083), Color("8a5a2a") if i == 0 else Color("d0a850"), "script", robe)
		var line := String(ROBES[i][2])
		handle("Feel the robe" , Vector3(0.44, 1.2, 0.26), robe.position + Vector3(0, -0.55, 0.02), func(_player: Player) -> void:
			sound(S + "cloth", robe.position, -8.0)
			var sway := create_tween().set_trans(Tween.TRANS_SINE)
			for angle: float in [0.06, -0.04, 0.02, 0.0]:
				sway.tween_property(robe, "rotation:z", angle, 0.28)
			Captions.say(self, line))
