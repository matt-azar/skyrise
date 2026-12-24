extends Prop
## Nadia's chair. A whistle hangs on one arm and a megaphone stands on the other.

var _megaphone: Held


func _ready() -> void:
	var rope: Array[Vector3] = [Vector3(0.31, 1.985, 0.14), Vector3(0.345, 1.9, 0.15), Vector3(0.35, 1.8, 0.16)]
	tube(rope, 0.003, GymClub.ORANGE)
	cylinder(0.014, 0.022, Vector3(0.35, 1.785, 0.16), "chrome").rotation.x = PI / 2.0
	box(Vector3(0.02, 0.012, 0.03), Vector3(0.35, 1.795, 0.18), "chrome")
	handle("Blow the whistle", Vector3(0.18, 0.32, 0.2), Vector3(0.35, 1.87, 0.17), _on_whistle)
	_megaphone = GymPoolGear.megaphone()
	_megaphone.position = Vector3(-0.3, 1.985, 0.04)
	add_child(_megaphone)
	Blocks.light_from_probes(_megaphone)
	handle("Take the megaphone", Vector3(0.26, 0.3, 0.42), Vector3(-0.32, 2.12, 0.05), _on_megaphone)
	words("LIFEGUARD", 0.09, Vector3(0, 2.0, -0.255), Color("f1ece0"), "round").rotation.x = deg_to_rad(-5)
	var back := words("LIFEGUARD", 0.09, Vector3(0, 2.0, -0.313), Color("f1ece0"), "round")
	back.rotation = Vector3(deg_to_rad(5), PI, 0)


func _on_whistle(_player: Player) -> void:
	sound("gym_pool_whistle", Vector3(0, 2.2, 0.2), 0.0, randf_range(0.98, 1.02))
	GymPool.of(self).ivy.rest(24.0) # Whoever is swimming stops, politely.
	GymClub.tell(self, &"whistle", {})


func _on_megaphone(player: Player) -> void:
	if Hands.has(self, "megaphone"):
		Hands.of(player).discard()
		_megaphone.show()
	elif _megaphone.visible:
		_megaphone.hide()
		Hands.of(player).take(GymPoolGear.megaphone())
	else:
		_megaphone.show()
