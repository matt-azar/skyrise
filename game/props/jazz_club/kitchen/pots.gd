class_name LullKitchenPots
## The three that stand at the back of the range: grits, coffee, and syrup in warm water.


## Grits want stirring, or they go to lumps.
class Grits extends LullKitchenPan:
	var done := 0.0
	var lumps := 0.0
	var _spoon: Node3D
	var _top: MeshInstance3D
	var _bubble: AudioStreamPlayer3D
	var _steam: CPUParticles3D
	var _handle: Interactable
	var _time := 0.0

	func _build() -> void:
		show_mesh("grits_pot", func() -> Mesh: return PenthouseLarder.gather([
			[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.105, 0), Vector2(0.112, 0.006), Vector2(0.113, 0.135), Vector2(0.118, 0.14), Vector2(0.107, 0.14), Vector2(0.105, 0.01), Vector2(0, 0.008)], "#ddd3ba r0.2", 30), Vector3.ZERO],
			[PenthouseLarder.turned([Vector2(0.1125, 0.136), Vector2(0.1195, 0.1405), Vector2(0.1125, 0.1425), Vector2(0.106, 0.1405)], "#1f2a52 r0.25", 30), Vector3.ZERO],
			[PenthouseLarder.bent([Vector3(0.112, 0.105, -0.03), Vector3(0.15, 0.108, -0.028), Vector3(0.15, 0.108, 0.028), Vector3(0.112, 0.105, 0.03)], 0.006, "#1f2a52 r0.25", 8), Vector3.ZERO],
			[PenthouseLarder.bent([Vector3(-0.112, 0.105, -0.03), Vector3(-0.15, 0.108, -0.028), Vector3(-0.15, 0.108, 0.028), Vector3(-0.112, 0.105, 0.03)], 0.006, "#1f2a52 r0.25", 8), Vector3.ZERO]]))
		_top = LullKitchenFood.lump(self, "grits_top", [[Vector3.ZERO, Vector3(0.212, 0.016, 0.212)]], Vector3.UP * 0.088, Color("f2e8cc"), 0.35)
		_spoon = Node3D.new()
		_spoon.position = Vector3(0, 0.08, 0)
		add_child(_spoon)
		show_mesh("grits_spoon", func() -> Mesh: return PenthouseLarder.bent([Vector3(0.03, -0.04, 0), Vector3(0.075, 0.07, 0.01), Vector3(0.11, 0.17, 0.016)], 0.0065, LullKitchenFood.WOOD, 8), Vector3.ZERO, _spoon)
		_bubble = range_.loop("loop_jazz_kitchen_grits", position + Vector3.UP * 0.1, -12.0, 8.0)
		_steam = LullKitchenRange.wisp(self, Vector3(0, 0.15, 0), 0.06, 10)
		_handle = range_.handle("", Vector3(0.27, 0.2, 0.24), Vector3(0, 0.1, 0), _use, self)

	func refresh(held: Held) -> void:
		_handle.prompt = "Spoon on some grits" if held is LullKitchenPlate else "Stir the grits"

	func _use(player: Player) -> void:
		if Hands.of(player).item is LullKitchenPlate:
			if done < 0.7:
				Captions.say(self, "The grits are not cooked yet." if range_.lit[LullKitchenRange.GRITS] else "The grits are cold. Light the ring under them.")
			elif LullKitchenFood.serve(player, {"id": "grits", "done": 1.0, "lumps": lumps}):
				noise("moby_town_splat", -16.0, 1.2)
			return
		lumps = maxf(lumps - 0.5, 0.0)
		noise("jazz_kitchen_iron", -22.0, 0.8)
		create_tween().tween_property(_spoon, "rotation:y", _spoon.rotation.y + TAU, 1.0).set_trans(Tween.TRANS_SINE)
		Captions.say(self, "The grits are cold. Light the ring under them." if heat < 0.2 else "The grits are smooth." if lumps < 0.2 else "The grits are still lumpy.")

	func _cook(delta: float, _lit: bool) -> void:
		_time += delta
		if heat > 0.5:
			done = minf(done + delta / 14.0, 1.0)
			lumps = minf(lumps + delta / 55.0, 1.0)
		_steam.emitting = heat > 0.5
		_top.scale.y = 1.0 + 0.35 * heat * sin(_time * 5.0)
		set_loudness(_bubble, clampf(heat * 1.4 - 0.4, 0.0, 1.0), -12.0)

	func state() -> Dictionary:
		return {"done": done, "lumps": lumps}

	func set_state(was: Dictionary) -> void:
		done = float(was.get("done", 0.0))
		lumps = float(was.get("lumps", 0.0))


## A percolator with a glass knob. It stops when the coffee is strong.
class Coffee extends LullKitchenPan:
	var water := 1.0
	var grounds := true
	var brewed := 0.0
	var pot: Held
	var _handle: Interactable
	var _blip: AudioStreamPlayer3D
	var _steam: CPUParticles3D
	var _knob: MeshInstance3D
	var _time := 0.0

	func _build() -> void:
		_stand_pot()
		_blip = range_.loop("loop_jazz_kitchen_percolator", position + Vector3.UP * 0.2, -8.0, 11.0)
		_steam = LullKitchenRange.wisp(self, Vector3(-0.12, 0.17, 0.0), 0.012, 9)
		_handle = range_.handle("", Vector3(0.24, 0.27, 0.2), Vector3(0, 0.13, 0), _use, self)

	func _stand_pot() -> void:
		pot = Held.new(&"lull_coffee_pot", "Coffee pot", Vector3(0.16, 0.24, 0.16))
		pot.pose = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.2, -0.38, -0.55))
		pot.data = {"water": water}
		PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_percolator", func() -> Mesh: return PenthouseLarder.gather([
			[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.083, 0.006), Vector2(0.074, 0.09), Vector2(0.062, 0.165), Vector2(0.064, 0.17), Vector2(0.056, 0.182), Vector2(0.03, 0.196), Vector2(0.018, 0.198)], "#2c5a48 r0.18", 30), Vector3.ZERO],
			[PenthouseLarder.turned([Vector2(0.0622, 0.163), Vector2(0.0665, 0.1665), Vector2(0.0622, 0.17)], "#12100f r0.3", 30), Vector3.ZERO],
			[PenthouseLarder.bent([Vector3(-0.066, 0.12, 0), Vector3(-0.09, 0.14, 0), Vector3(-0.112, 0.168, 0)], 0.011, "#2c5a48 r0.18", 10), Vector3.ZERO],
			[PenthouseLarder.bent([Vector3(0.062, 0.15, 0), Vector3(0.108, 0.155, 0), Vector3(0.118, 0.1, 0), Vector3(0.1, 0.05, 0), Vector3(0.076, 0.045, 0)], 0.007, "#12100f r0.3", 9), Vector3.ZERO]])), Vector3.ZERO, pot)
		_knob = PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_glass_knob", func() -> Mesh: return PenthouseLarder.turned([Vector2(0.017, 0), Vector2(0.019, 0.008), Vector2(0.016, 0.022), Vector2(0, 0.029)], "#ffffff", 16)), Vector3(0, 0.196, 0), pot)
		add_child(pot)
		pot.transform = Transform3D(Basis(Vector3.UP, 0.5), Vector3.ZERO)
		Blocks.light_from_probes(pot)
		_tint()

	func _tint() -> void:
		var shade := snappedf(brewed, 0.25)
		_knob.material_override = Blocks.material(LullKitchenFood.paint(Color("dfeaea").lerp(Color("4a2208"), shade), 0.05, " a0.55"))

	func refresh(held: Held) -> void:
		if pot == null:
			_handle.prompt = "Put the pot back" if held != null and held.id == &"lull_coffee_pot" else "Room for the coffee pot"
		elif held != null and held.id == &"lull_grounds":
			_handle.prompt = "Put the coffee in"
		elif PenthouseLarder.can_fill(held):
			_handle.prompt = "Pour some coffee"
		else:
			_handle.prompt = "Take the empty pot" if water < 0.1 else "Look at the coffee"

	func _use(player: Player) -> void:
		var hands := Hands.of(player)
		var held := hands.item
		if pot == null:
			if held != null and held.id == &"lull_coffee_pot":
				water = float(held.data.water)
				hands.discard()
				_stand_pot()
				noise("jazz_kitchen_iron", -14.0, 1.4)
				if water > 0.9 and not grounds:
					Captions.say(self, "The pot has water. Now it needs ground coffee, from the mill in the corner.")
		elif held != null and held.id == &"lull_grounds":
			if grounds:
				Captions.say(self, "There is coffee in the basket already.")
				return
			grounds = true
			brewed = 0.0
			hands.discard()
			noise("jazz_kitchen_sift", -20.0, 0.7)
		elif PenthouseLarder.can_fill(held):
			if brewed < 0.6:
				Captions.say(self, "The coffee is ready when the glass knob turns brown." if range_.lit[LullKitchenRange.COFFEE] else "The coffee has not brewed. Light the ring under it.")
				return
			PenthouseLarder.pour(held, "coffee")
			noise("penthouse_kitchen_pour", -12.0)
			hands.describe()
			water = maxf(water - 0.25, 0.0)
			if water < 0.1:
				water = 0.0
				grounds = false
				brewed = 0.0
				Captions.say(self, "That was the last cup. The pot can be filled at the sink.")
				_tint()
		elif water < 0.1:
			var taken := pot
			pot = null
			remove_child(taken)
			taken.data["water"] = 0.0
			hands.take(taken)
		else:
			Captions.say(self, "The coffee is ready. The cups hang over the counter." if brewed > 0.6 else "The pot is filled. Light the ring under it." if grounds else "The pot needs ground coffee, from the mill in the corner.")
		range_.wake()

	func left_alone() -> void:
		if pot == null: # Whoever puts things back put it back.
			_stand_pot()

	func _cook(delta: float, lit: bool) -> void:
		_time += delta
		var going := pot != null and lit and heat > 0.7 and water > 0.0 and grounds
		if going and brewed < 1.0:
			var was := snappedf(brewed, 0.25)
			brewed = minf(brewed + delta / 14.0, 1.0)
			if snappedf(brewed, 0.25) != was:
				_tint()
		if pot != null:
			_knob.position.y = 0.196 + (0.0012 * absf(sin(_time * 11.0)) if going else 0.0)
		_steam.emitting = pot != null and heat > 0.7 and water > 0.0
		set_loudness(_blip, (1.0 if brewed < 1.0 else 0.45) if going else 0.0, -8.0)

	func state() -> Dictionary:
		return {"water": water, "grounds": grounds, "brewed": brewed}

	func set_state(was: Dictionary) -> void:
		water = float(was.get("water", 1.0))
		grounds = bool(was.get("grounds", true))
		brewed = float(was.get("brewed", 0.0))
		if pot == null:
			_stand_pot()
		_tint()


## The syrup jug, standing in a pan of water. Warm syrup pours better.
class Syrup extends LullKitchenPan:
	var warm := 0.0
	var jug: Held
	var _handle: Interactable
	var _steam: CPUParticles3D

	func _build() -> void:
		show_mesh("syrup_pan", func() -> Mesh: return PenthouseLarder.gather([
			[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.085, 0), Vector2(0.09, 0.005), Vector2(0.092, 0.055), Vector2(0.095, 0.057), Vector2(0.087, 0.057), Vector2(0.085, 0.008), Vector2(0, 0.006)], LullKitchenFood.COPPER, 28), Vector3.ZERO],
			[PenthouseLarder.turned([Vector2(0, 0.04), Vector2(0.086, 0.04)], "#a8c4c0 r0.04 a0.6", 24), Vector3.ZERO],
			[PenthouseLarder.bent([Vector3(0.06, 0.045, 0.065), Vector3(0.1, 0.055, 0.105), Vector3(0.14, 0.062, 0.145)], 0.007, "#b8924e r0.32 m0.9", 8), Vector3.ZERO]]))
		_stand_jug()
		_steam = LullKitchenRange.wisp(self, Vector3(0, 0.07, 0), 0.05, 7)
		_handle = range_.handle("", Vector3(0.2, 0.22, 0.2), Vector3(0, 0.11, 0), _use, self)

	func _stand_jug() -> void:
		jug = jug_held()
		add_child(jug)
		jug.transform = Transform3D(Basis(Vector3.UP, 0.7), Vector3(0, 0.008, 0))
		Blocks.light_from_probes(jug)

	static func jug_held() -> Held:
		var held := Held.new(&"lull_syrup", "Jug of syrup", Vector3(0.13, 0.17, 0.11))
		held.pose = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.18, -0.32, -0.48))
		held.verb = "Taste it"
		held.on_use = func(player: Player) -> void:
			Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -12.0, 1.2)
			Captions.say(player, "It is maple syrup with a little rum in it.")
		PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_jug", func() -> Mesh: return PenthouseLarder.gather([
			[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.05, 0.012), Vector2(0.052, 0.05), Vector2(0.04, 0.095), Vector2(0.034, 0.125), Vector2(0.041, 0.155), Vector2(0.037, 0.155), Vector2(0.03, 0.125), Vector2(0.03, 0.12), Vector2(0, 0.12)], "#e6dabd r0.2", 26), Vector3.ZERO],
			[PenthouseLarder.turned([Vector2(0.0525, 0.028), Vector2(0.0535, 0.032), Vector2(0.0525, 0.046)], "#d9694f r0.3", 26), Vector3.ZERO],
			[PenthouseLarder.turned([Vector2(0, 0.118), Vector2(0.03, 0.121)], "#5a240a r0.04", 20), Vector3.ZERO],
			[PenthouseLarder.bent([Vector3(0.037, 0.145, 0), Vector3(0.075, 0.142, 0), Vector3(0.08, 0.095, 0), Vector3(0.05, 0.055, 0)], 0.006, "#e6dabd r0.2", 8), Vector3.ZERO],
			[PenthouseLarder.bent([Vector3(-0.034, 0.142, 0), Vector3(-0.044, 0.15, 0), Vector3(-0.05, 0.157, 0)], 0.009, "#e6dabd r0.2", 8), Vector3.ZERO]])), Vector3.ZERO, held)
		return held

	func refresh(held: Held) -> void:
		if jug != null:
			_handle.prompt = "Take the syrup"
		else:
			_handle.prompt = "Put the syrup back" if held != null and held.id == &"lull_syrup" else "Warm water, for the syrup"
		if held != null and held.id == &"lull_syrup" and jug == null:
			held.title = "Jug of %s syrup" % ("warm" if float(held.data.get("warm", 0.0)) > 0.6 else "cold")

	func _use(player: Player) -> void:
		var hands := Hands.of(player)
		if jug != null:
			var taken := jug
			jug = null
			remove_child(taken)
			taken.data["warm"] = warm
			taken.title = "Jug of %s syrup" % ("warm" if warm > 0.6 else "cold")
			hands.take(taken)
			noise("jazz_kitchen_plate", -16.0, 0.8)
		elif Hands.has(self, "lull_syrup"):
			warm = float(hands.item.data.get("warm", 0.0))
			hands.discard()
			_stand_jug()
			noise("jazz_kitchen_plate", -14.0, 0.7)
		else:
			Captions.say(self, "The water keeps the jug of syrup warm.")
		range_.wake()

	func left_alone() -> void:
		if jug == null and not Hands.has(self, "lull_syrup"):
			_stand_jug()

	func _cook(delta: float, _lit: bool) -> void:
		warm = move_toward(warm, heat, delta / 10.0)
		_steam.emitting = heat > 0.6

	func state() -> Dictionary:
		return {"warm": warm}

	func set_state(was: Dictionary) -> void:
		warm = float(was.get("warm", 0.0))
		if jug == null:
			_stand_jug()
