extends PenthouseRoom
## Two robes on two hooks, with initials.

const ROBES: Array[Array] = [
	[Color(1.25, 1.22, 1.15), "A.V.", "The robe is damp at the cuffs."],
	[Color(0.3, 0.52, 0.42), "E.H.", "The robe is new, and still tied with ribbon."],
]


func _ready() -> void:
	for i: int in 2:
		var robe := pivot(Vector3((i - 0.5) * 0.62, 1.72, 0.1))
		var body := (load("res://art/models/clothes_bathrobe/clothes_bathrobe.gltf") as PackedScene).instantiate() as Node3D
		body.position.y = -1.12
		robe.add_child(body)
		for shape: Node in body.find_children("*", "MeshInstance3D", true, false):
			var worn := shape as MeshInstance3D
			for surface: int in worn.mesh.get_surface_count():
				var dyed := worn.mesh.surface_get_material(surface).duplicate() as StandardMaterial3D
				dyed.albedo_color = ROBES[i][0]
				worn.set_surface_override_material(surface, dyed)
		Blocks.light_from_probes(body)
		words(ROBES[i][1], 0.032, Vector3(-0.008, -0.33, 0.044), Color("8a5a2a") if i == 0 else Color("d0a850"), "script", robe)
		var line := String(ROBES[i][2])
		handle("Feel the robe" , Vector3(0.44, 1.2, 0.26), robe.position + Vector3(0, -0.55, 0.02), func(_player: Player) -> void:
			sound(S + "cloth", robe.position, -8.0)
			var sway := create_tween().set_trans(Tween.TRANS_SINE)
			for angle: float in [0.06, -0.04, 0.02, 0.0]:
				sway.tween_property(robe, "rotation:z", angle, 0.28)
			Captions.say(self, line))
