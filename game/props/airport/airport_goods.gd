class_name AirportGoods
## Small things to carry on this floor: food, what the machine sells, and what
## Lost and Found hands over.


static func make(kind: String) -> Held:
	var item: Held
	match kind:
		"sandwich":
			item = Held.new(&"airport_sandwich", "Sandwich", Vector3(0.12, 0.05, 0.1))
			for layer: Array in [["#d9b98a r0.9", 0.012, 0.006], ["#7f9a4c r0.8", 0.004, 0.014], ["#e8cf7a r0.6", 0.005, 0.019], ["#d9b98a r0.9", 0.012, 0.028]]:
				_add(item, Shapes.prism(PackedVector2Array([Vector2(-0.055, -0.03), Vector2(0.055, -0.03), Vector2(0, 0.03)]), layer[1], Blocks.material(layer[0])), Vector3(0, layer[2], 0), Vector3(-PI / 2.0, 0, 0))
			_eaten(item, "Eat", "airport_bite", "Egg and cress. Somebody made this for somebody.")
		"pillow":
			item = Held.new(&"airport_pillow", "Neck pillow", Vector3(0.28, 0.1, 0.26))
			var path := PackedVector3Array()
			for i: int in 15:
				var a := deg_to_rad(-230.0 + i * 20.0)
				path.append(Vector3(cos(a) * 0.09, 0.05, sin(a) * 0.09))
			_add(item, Shapes.tube(path, 0.045, Blocks.material("#4b5a78 r0.95"), 14), Vector3.ZERO)
			for end: int in [0, 14]:
				_add(item, Shapes.sphere(Vector3.ONE * 0.09, Blocks.material("#4b5a78 r0.95"), 14), path[end])
			item.pose.origin = Vector3(0.2, -0.32, -0.5)
			item.verb = "Rest your eyes"
			item.on_use = _rest
		"plugs":
			item = Held.new(&"airport_plugs", "Ear plugs", Vector3(0.06, 0.02, 0.05))
			for side: float in [-1.0, 1.0]:
				_add(item, Blocks.rounded_mesh(Vector3(0.013, 0.026, 0.013), 0.006, "#e8b23c r0.9"), Vector3(side * 0.014, 0.013, 0), Vector3(0, 0, side * 0.3))
			item.pose.origin = Vector3(0.12, -0.13, -0.3)
			item.verb = "Put them in"
			item.on_use = _plug.bind(item)
		"map":
			item = AirportCard.new(&"airport_map", "Terminal map", Vector2(0.24, 0.17), "#ece6d2", [
				["CONCOURSE D", "sign", 0.024, Vector2(0, 0.066), "7a2f2a"],
				["Gate  Gate  Gate  Gate\n D1     D2     D3     D4", "sign_light", 0.016, Vector2(0, 0.028), "23272b"],
				["YOU ARE HERE", "sign", 0.02, Vector2(0, -0.012), "b0302a"],
				["All other parts of the airport are shown\non the other side.", "sign_light", 0.012, Vector2(0, -0.04), "23272b"],
				["(The other side is blank.)", "hand", 0.017, Vector2(0.02, -0.068), "26304a"]])
		"sock":
			item = Held.new(&"airport_sock", "One sock", Vector3(0.1, 0.03, 0.18))
			_add(item, Blocks.rounded_mesh(Vector3(0.062, 0.016, 0.13), 0.007, "#7c2f3a r0.95"), Vector3(0, 0.008, -0.03))
			_add(item, Blocks.rounded_mesh(Vector3(0.12, 0.016, 0.06), 0.007, "#7c2f3a r0.95"), Vector3(0.03, 0.008, 0.05))
			_add(item, Blocks.rounded_mesh(Vector3(0.064, 0.018, 0.026), 0.007, "#d9d2bd r0.95"), Vector3(0, 0.009, -0.09))
			item.verb = "Look for the other"
			item.on_use = func(player: Player) -> void: Captions.say(player, "It must be somewhere it makes sense.")
		"air":
			item = Held.new(&"airport_air", "Duty-free air", Vector3(0.07, 0.13, 0.07))
			_add(item, Blocks.cylinder_mesh(Vector3(0.064, 0.122, 0.064), "#d8dfe2 r0.3 m0.4"), Vector3(0, 0.061, 0))
			_add(item, Blocks.cylinder_mesh(Vector3(0.0645, 0.05, 0.0645), "#2c6f78 r0.4"), Vector3(0, 0.07, 0))
			_eaten(item, "Open", "airport_psst", "Smells of a much larger airport.", true)
		"warm":
			item = Held.new(&"airport_warm", "Coffee, hot", Vector3(0.08, 0.1, 0.08))
			_add(item, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.036, 0.092), Vector2(0.033, 0.092), Vector2(0.032, 0.08), Vector2(0, 0.08)]), Blocks.material("#e9e4d4 r0.7")), Vector3.ZERO)
			_add(item, Blocks.cylinder_mesh(Vector3(0.063, 0.002, 0.063), "#2a170d r0.2"), Vector3(0, 0.081, 0))
			_eaten(item, "Drink", "airport_sip", "Two sugars. Not how you take it.")
		"umbrella":
			item = Held.new(&"airport_umbrella", "Umbrella", Vector3(0.08, 0.08, 0.7))
			_add(item, Shapes.lathe(PackedVector2Array([Vector2(0.008, 0), Vector2(0.032, 0.05), Vector2(0.012, 0.46), Vector2(0.004, 0.52)]), Blocks.material("#1d2a3c r0.8"), 12), Vector3(0, 0.035, 0.08), Vector3(-PI / 2.0, 0, 0))
			_add(item, Shapes.tube(PackedVector3Array([Vector3(0, 0.035, 0.08), Vector3(0, 0.035, 0.25), Vector3(0, 0.02, 0.28), Vector3(0, 0.0, 0.26)]), 0.009, Blocks.material("#6b4426 r0.4")), Vector3.ZERO)
			item.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0.2, 0)), Vector3(0.24, -0.36, -0.55))
			item.data["metal"] = true
			item.verb = "Shake it out"
			item.on_use = func(player: Player) -> void: Captions.say(player, "It is raining on the inside of it.")
		"glove":
			item = Held.new(&"airport_glove", "Glove, right hand", Vector3(0.09, 0.03, 0.18))
			_add(item, Blocks.rounded_mesh(Vector3(0.07, 0.018, 0.1), 0.008, "#7a2f36 r0.95"), Vector3(0, 0.009, 0.02))
			for finger: int in 4:
				_add(item, Blocks.rounded_mesh(Vector3(0.015, 0.015, 0.06), 0.007, "#7a2f36 r0.95"), Vector3(-0.026 + finger * 0.017, 0.009, -0.05))
			_add(item, Blocks.rounded_mesh(Vector3(0.017, 0.015, 0.05), 0.007, "#7a2f36 r0.95"), Vector3(-0.046, 0.009, 0.01), Vector3(0, 0.7, 0))
			item.verb = "Try it on"
			item.on_use = func(player: Player) -> void: Captions.say(player, "Its other half is going round downstairs.")
		"watch":
			item = Held.new(&"airport_watch", "Wristwatch", Vector3(0.06, 0.03, 0.09))
			_add(item, Shapes.lathe(PackedVector2Array([Vector2(0.034, 0), Vector2(0.034, 0.02), Vector2(0.032, 0.02), Vector2(0.032, 0)]), Blocks.material("#3a2618 r0.6")), Vector3(0, 0.034, 0), Vector3(0, 0, PI / 2.0))
			_add(item, Blocks.cylinder_mesh(Vector3(0.036, 0.008, 0.036), "#b9985a r0.25 m0.8"), Vector3(0, 0.07, 0))
			_add(item, Blocks.cylinder_mesh(Vector3(0.031, 0.001, 0.031), "#f0ebda r0.4 g0.1"), Vector3(0, 0.0745, 0))
			item.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0, 0)), Vector3(0.1, -0.16, -0.3))
			item.data["metal"] = true
			item.verb = "Wind it"
			item.on_use = func(player: Player) -> void:
				Sounds.play(player, "airport_wind", Vector3.UP * 1.3, -10.0)
				Captions.say(player, "3:40. It has been right the whole time.")
		"nothing":
			item = Held.new(&"airport_nothing", "Nothing, in a box", Vector3(0.12, 0.09, 0.12))
			_add(item, Blocks.box_mesh(Vector3(0.12, 0.08, 0.12), "#a9835a r0.9"), Vector3(0, 0.04, 0))
			_add(item, Blocks.box_mesh(Vector3(0.07, 0.001, 0.04), "#ece6d2 r0.8"), Vector3(0, 0.0805, 0))
			item.verb = "Shake it"
			item.on_use = func(player: Player) -> void: Captions.say(player, "Nothing rattles. The label says: Nothing, 1 of 2.")
	if item == null:
		push_error("No such thing as " + kind)
		return null
	return item


static func _add(item: Held, mesh: Mesh, at: Vector3, turn := Vector3.ZERO) -> void:
	Blocks.add_mesh(item, "Part", mesh, at).rotation = turn


static func _eaten(item: Held, verb: String, noise: String, line: String, keeps := false) -> void:
	item.verb = verb
	item.on_use = func(player: Player) -> void:
		Sounds.play(player, noise, Vector3.UP * 1.4, -8.0)
		Captions.say(player, line)
		if keeps:
			item.verb = ""
			item.title += ", empty"
			item.on_use = Callable()
			Hands.of(player).describe()
		else:
			Hands.of(player).discard()


## A few seconds of dark. It is still twenty to four.
static func _rest(player: Player) -> void:
	if player.frozen:
		return
	player.frozen = true
	var dark := CanvasLayer.new()
	var lids := ColorRect.new()
	lids.color = Color(0, 0, 0, 0)
	lids.set_anchors_preset(Control.PRESET_FULL_RECT)
	lids.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.add_child(lids)
	player.add_child(dark)
	var nap := dark.create_tween()
	nap.tween_property(lids, "color:a", 1.0, 1.4)
	nap.tween_interval(3.2)
	nap.tween_callback(func() -> void: Captions.say(player, "You rest for hours. It is 3:40."))
	nap.tween_property(lids, "color:a", 0.0, 1.8)
	nap.tween_callback(func() -> void:
		player.frozen = false
		dark.queue_free())


static func _plug(player: Player, item: Held) -> void:
	var airport := Airport.of(player)
	if airport == null:
		return
	airport.plugged = not airport.plugged
	item.verb = "Take them out" if airport.plugged else "Put them in"
	Hands.of(player).describe()
	Captions.say(player, "The terminal goes away. One small sound does not." if airport.plugged else "It all comes back at once.")
