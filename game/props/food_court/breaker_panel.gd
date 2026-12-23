extends Prop
## One breaker for each stall's sign, and one whose label has worn off.


func _ready() -> void:
	var stalls: Array = FoodCourt.data().stalls
	for i: int in stalls.size() + 1:
		var y := 1.62 - i * 0.12
		var lever := pivot(Vector3(0.07, y, 0.06))
		rounded(Vector3(0.05, 0.03, 0.05), 0.008, Vector3(0, 0, 0.02), "#1c1c1e r0.4", lever)
		var last := i == stalls.size()
		words("" if last else String(stalls[i].name).capitalize(), 0.026, Vector3(-0.07, y, 0.061), Color("222226"), "hand")
		var use := handle("Breaker, label worn off" if last else String(stalls[i].name).capitalize() + " sign", Vector3(0.3, 0.1, 0.08), Vector3(0, y, 0.08), func(_player: Player) -> void:
			sound("breaker", Vector3(0, y, 0.1), -4.0)
			if last:
				lever.rotation.x = 0.5
				Captions.say(self, "Somewhere below, something large stops. A moment later it starts again.")
				create_tween().tween_property(lever, "rotation:x", -0.5, 0.2).set_delay(3.0)
				return
			for sign_prop: Node in get_tree().get_nodes_in_group(&"food_neon"):
				if sign_prop.get(&"stall") == stalls[i].id:
					sign_prop.call(&"switch", not sign_prop.get(&"on")))
		use.name = "Breaker%d" % i
		lever.rotation.x = -0.5
		if not last:
			lever.set_meta(&"stall", stalls[i].id)


func _process(_delta: float) -> void:
	for sign_prop: Node in get_tree().get_nodes_in_group(&"food_neon"):
		for child: Node in get_children():
			if child.has_meta(&"stall") and child.get_meta(&"stall") == sign_prop.get(&"stall"):
				(child as Node3D).rotation.x = -0.5 if sign_prop.get(&"on") else 0.5
