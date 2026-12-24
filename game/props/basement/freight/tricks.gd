class_name FreightTricks
## What using a find does. Everything can at least have its tag read.

const HATS: Array[String] = ["fedora", "bowler", "boater", "cap"]


static func give(item: Held) -> void:
	var kind := String(item.data.kind)
	item.verb = "Read the tag"
	var trick := Callable()
	match kind:
		"umbrella":
			item.verb = "Open"
			trick = _umbrella
		"bell":
			item.verb = "Ring"
			trick = func(player: Player, _item: Held) -> void: Sounds.play(player, "freight_hand_bell", Vector3(0, 1.4, 0), -8.0)
		"trumpet":
			item.verb = "Blow"
			trick = func(player: Player, _item: Held) -> void: Sounds.play(player, "freight_trumpet", Vector3(0, 1.4, 0), -6.0, [0.75, 0.84, 1.0, 1.12].pick_random())
		"accordion":
			item.verb = "Squeeze"
			trick = func(player: Player, _item: Held) -> void: Sounds.play(player, "freight_accordion", Vector3(0, 1.4, 0), -8.0, [0.84, 1.0, 1.12].pick_random())
		"drum":
			item.verb = "Tap"
			trick = func(player: Player, _item: Held) -> void: Sounds.play(player, "freight_drum", Vector3(0, 1.2, 0), -6.0, randf_range(0.95, 1.05))
		"music_box":
			item.verb = "Play"
			trick = _music_box
		"alarm_clock":
			item.verb = "Wind"
			trick = _alarm
		"camera":
			item.verb = "Take a picture"
			trick = _camera
		"typewriter":
			item.verb = "Type"
			trick = func(player: Player, _item: Held) -> void: Sounds.play(player, "freight_type", Vector3(0, 1.3, 0), -10.0)
		"telephone":
			item.verb = "Listen"
			trick = func(player: Player, _item: Held) -> void:
				Sounds.play(player, "freight_receiver", Vector3(0, 1.5, 0), -12.0)
				Captions.say(player, "The cord ends in the air. Somebody is saying numbers, quietly.")
		"shell":
			item.verb = "Listen"
			trick = func(player: Player, _item: Held) -> void:
				Sounds.play(player, "freight_shell", Vector3(0, 1.6, 0), -8.0)
				Captions.say(player, "The elevator, going down.")
		"ear_trumpet":
			item.verb = "Listen"
			trick = func(player: Player, _item: Held) -> void:
				Sounds.play(player, "freight_shell", Vector3(0, 1.6, 0), -10.0, 0.7)
				Captions.say(player, "Footsteps. They stop when you stop.")
		"snow_globe":
			item.verb = "Shake"
			trick = _snow
		"bear", "doll":
			item.verb = "Squeeze"
			trick = func(player: Player, _item: Held) -> void: Sounds.play(player, "freight_squeak", Vector3(0, 1.3, 0), -10.0, 1.0 if kind == "bear" else 1.4)
		"ball":
			item.verb = "Bounce"
			trick = _bounce
		"radio":
			item.verb = "Turn the knob"
			trick = func(player: Player, _item: Held) -> void: Sounds.play(player, "freight_static", Vector3(0, 1.3, 0), -10.0, randf_range(0.9, 1.1))
	if kind in HATS:
		item.verb = "Try on"
		trick = _hat
	item.on_use = func(player: Player) -> void:
		if trick.is_valid() and not item.get_meta(&"reading", false):
			trick.call(player, item)
		else:
			read(item, not item.get_meta(&"reading", false))


## Brings the tag close, or lets it hang again.
static func read(item: Held, close: bool) -> void:
	var paper := item.get_node_or_null(^"Tag") as Node3D
	if paper == null:
		return
	item.set_meta(&"reading", close)
	var home: Transform3D = item.get_meta(&"hang")
	var near := item.pose.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(-0.03, -0.015, -0.215))
	paper.create_tween().tween_property(paper, "transform", near if close else home, 0.25).set_trans(Tween.TRANS_SINE)
	Sounds.play(item, "page", Vector3.ZERO, -16.0, 1.3)


static func _umbrella(player: Player, item: Held) -> void:
	var body := item.get_node(^"Thing") as MeshInstance3D
	var opening: bool = not item.get_meta(&"open", false)
	item.set_meta(&"open", opening)
	body.mesh = FreightThings.mesh("umbrella_open" if opening else "umbrella", String(item.data.tint))
	body.transform = Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(-0.1, 0.1, 0.1)) if opening else Transform3D.IDENTITY
	item.verb = "Close" if opening else "Open"
	Sounds.play(player, "hotel_umbrella", Vector3(0, 1.4, 0), -8.0, 1.0 if opening else 1.25)
	Hands.of(player).describe()


## Worn hats show as a brim along the top of the view.
static func _hat(player: Player, item: Held) -> void:
	var worn: bool = not item.get_meta(&"worn", false)
	item.set_meta(&"worn", worn)
	var tag := item.get_node(^"Tag") as Node3D
	tag.visible = not worn
	var body := item.get_node(^"Thing") as MeshInstance3D
	var on := item.pose.affine_inverse() * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.105, -0.075))
	body.transform = on if worn else Transform3D.IDENTITY
	item.verb = "Take off" if worn else "Try on"
	Sounds.play(player, "page", Vector3(0, 1.6, 0), -16.0, 0.8)
	Hands.of(player).describe()


static func _music_box(player: Player, item: Held) -> void:
	var speaker := item.get_node_or_null(^"Tune") as AudioStreamPlayer3D
	if speaker == null:
		speaker = AudioStreamPlayer3D.new()
		speaker.name = "Tune"
		speaker.stream = Sounds.stream("freight_music_box")
		speaker.volume_db = -8.0
		item.add_child(speaker)
	if speaker.playing:
		speaker.stop()
	else:
		speaker.play()
	item.verb = "Stop" if speaker.playing else "Play"
	Hands.of(player).describe()


static func _alarm(player: Player, item: Held) -> void:
	Sounds.play(player, "hotel_wind", Vector3(0, 1.4, 0), -12.0)
	var wait := item.create_tween()
	wait.tween_interval(6.0)
	wait.tween_callback(func() -> void: Sounds.play(item, "freight_alarm", Vector3.ZERO, -6.0))


static func _camera(player: Player, item: Held) -> void:
	Sounds.play(player, "camera_flash", Vector3(0, 1.5, 0), -10.0)
	var light := OmniLight3D.new()
	light.light_energy = 6.0
	light.omni_range = 12.0
	light.light_bake_mode = Light3D.BAKE_DISABLED
	light.position = Vector3(0, 0.05, -0.15)
	item.add_child(light)
	var fade := light.create_tween()
	fade.tween_property(light, "light_energy", 0.0, 0.25)
	fade.tween_callback(light.queue_free)


static func _snow(player: Player, item: Held) -> void:
	Sounds.play(player, "freight_glass", Vector3(0, 1.4, 0), -16.0)
	var shake := item.create_tween()
	for i: int in 4:
		shake.tween_property(item, "rotation:z", 0.25 if i % 2 == 0 else -0.25, 0.07)
	shake.tween_property(item, "rotation:z", 0.0, 0.1)
	Captions.say(player, "Snow falls on a small tower. One window comes on.")


static func _bounce(player: Player, item: Held) -> void:
	var body := item.get_node(^"Thing") as MeshInstance3D
	if item.has_meta(&"bouncing"):
		return
	item.set_meta(&"bouncing", true)
	var home := body.position
	var hop := body.create_tween()
	hop.tween_property(body, "position:y", home.y - 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	hop.tween_callback(func() -> void: Sounds.play(player, "freight_ball", Vector3.ZERO, -8.0))
	hop.tween_property(body, "position:y", home.y, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_callback(func() -> void: item.remove_meta(&"bouncing"))
