class_name AirportGoods
## Small things to carry on this floor: food, what the machine sells, and what
## Lost and Found hands over.


static func make(kind: String) -> Held:
	var item: Held
	match kind:
		"sandwich":
			item = Held.new(&"airport_sandwich", "Sandwich", Vector3(0.12, 0.05, 0.1))
			_model(item, "sandwich")
			_eaten(item, "Eat", "airport_bite", "The sandwich is egg and cress.")
		"pillow":
			item = Held.new(&"airport_pillow", "Neck pillow", Vector3(0.28, 0.1, 0.26))
			_model(item, "pillow")
			item.pose.origin = Vector3(0.2, -0.32, -0.5)
			item.verb = "Rest your eyes"
			item.on_use = _rest
		"plugs":
			item = Held.new(&"airport_plugs", "Ear plugs", Vector3(0.06, 0.02, 0.05))
			for side: float in [-1.0, 1.0]:
				_model(item, "plug", Vector3(side * 0.014, 0, 0)).rotation.z = side * 0.3
			item.pose.origin = Vector3(0.12, -0.13, -0.3)
			item.verb = "Put them in"
			item.on_use = _plug.bind(item)
		"map":
			item = AirportCard.new(&"airport_map", "Terminal map", Vector2(0.24, 0.17), "#ece6d2", [
				["CONCOURSE D", "sign", 0.024, Vector2(0, 0.066), "7a2f2a"],
				["Gate  Gate  Gate  Gate\n D1     D2     D3     D4", "sign_light", 0.016, Vector2(0, 0.028), "23272b"],
				["YOU ARE HERE", "sign", 0.02, Vector2(0, -0.012), "b0302a"],
				["Baggage claim and Lost and Found\nare on the level below.", "sign_light", 0.012, Vector2(0, -0.048), "23272b"]])
		"sock":
			item = Held.new(&"airport_sock", "Travel socks", Vector3(0.1, 0.03, 0.18))
			_model(item, "socks")
			item.verb = "Read the label"
			item.on_use = func(player: Player) -> void: Captions.say(player, "Wool and nylon, sizes 9 to 12.")
		"air":
			item = Held.new(&"airport_air", "Air freshener", Vector3(0.07, 0.13, 0.07))
			_model(item, "can")
			_eaten(item, "Spray", "airport_psst", "It smells of pine.", true)
		"warm":
			item = Held.new(&"airport_warm", "Coffee, hot", Vector3(0.08, 0.1, 0.08))
			_model(item, "cup")
			_eaten(item, "Drink", "airport_sip", "The coffee has two sugars in it.")
		"umbrella":
			item = Held.new(&"airport_umbrella", "Umbrella", Vector3(0.08, 0.08, 0.7))
			_model(item, "umbrella")
			item.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0.2, 0)), Vector3(0.24, -0.36, -0.55))
			item.data["metal"] = true
			item.verb = "Shake it out"
			item.on_use = func(player: Player) -> void: Captions.say(player, "The umbrella is still wet.")
		"glove":
			item = Held.new(&"airport_glove", "Glove, right hand", Vector3(0.09, 0.03, 0.18))
			var glove := _model(item, "glove")
			glove.scale.x = -1.0 # It is modeled as a left hand's.
			AirportKit.tint(glove, "airport_cloth", Color("7a2f36"))
			item.verb = "Try it on"
			item.on_use = func(player: Player) -> void: Captions.say(player, "The label says size 8.")
		"watch":
			item = Held.new(&"airport_watch", "Wristwatch", Vector3(0.06, 0.03, 0.09))
			_model(item, "watch")
			item.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0, 0)), Vector3(0.1, -0.16, -0.3))
			item.data["metal"] = true
			item.verb = "Wind it"
			item.on_use = func(player: Player) -> void:
				Sounds.play(player, "airport_wind", Vector3.UP * 1.3, -10.0)
				Captions.say(player, "The watch says 3:40.")
		"parcel":
			item = Held.new(&"airport_parcel", "Small parcel", Vector3(0.12, 0.09, 0.12))
			_model(item, "parcel")
			item.verb = "Read the label"
			item.on_use = func(player: Player) -> void: Captions.say(player, "The label says: Hold for collection at gate D2.")
	if item == null:
		push_error("No such thing as " + kind)
		return null
	return item


static func _model(item: Held, node: String, at := Vector3.ZERO) -> MeshInstance3D:
	return Blocks.add_mesh(item, "Part", AirportKit.mesh("contents/contents", node), at)


static func _eaten(item: Held, verb: String, noise: String, line: String, keeps := false) -> void:
	item.verb = verb
	item.on_use = func(player: Player) -> void:
		Sounds.play(player, noise, Vector3.UP * 1.4, -8.0)
		Captions.say(player, line)
		if not keeps:
			Hands.of(player).discard()


## A few seconds of dark.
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
	nap.tween_callback(func() -> void: Captions.say(player, "You rest for a while."))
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
