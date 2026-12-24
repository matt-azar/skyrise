class_name HotelPost
## Paper things to carry: envelopes, postcards and the hotel's matches. Anything
## whose id starts with "letter" fits the mail chute.

const INK := Color(0.16, 0.19, 0.36)


static func letter(to := "") -> Held:
	var held := Held.new(&"letter", "Envelope" if to.is_empty() else "Letter", Vector3(0.17, 0.004, 0.11))
	held.data = {"to": to}
	_add(held, Vector3(0.17, 0.003, 0.11), "#efe6d0 r0.8", Vector3(0, 0.0015, 0))
	_add(held, Vector3(0.02, 0.0036, 0.025), "#7a2430 r0.7", Vector3(0.067, 0.0018, -0.034))
	if not to.is_empty():
		_words(held, to, 0.013, Vector3(-0.005, 0.0038, 0.01), "hand", INK)
	_words(held, "THE EVENHOLM", 0.0065, Vector3(-0.045, 0.0038, -0.042), "deco", Color(0.35, 0.25, 0.12))
	held.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.1, 0)), Vector3(0.13, -0.17, -0.38))
	return held


## A card of the hotel at dusk. Using it turns it over.
static func postcard() -> Held:
	var held := Held.new(&"letter:postcard", "Postcard", Vector3(0.15, 0.004, 0.1))
	held.data = {"to": "", "back": false}
	var card := Node3D.new()
	card.name = "Card"
	held.add_child(card)
	_add(card, Vector3(0.15, 0.002, 0.1), "#efe6d0 r0.8", Vector3(0, 0.002, 0))
	_add(card, Vector3(0.14, 0.0024, 0.09), "#27405a r0.6", Vector3(0, 0.0021, 0))
	for step: int in 4: # The hotel, in steps, with one window lit.
		_add(card, Vector3(0.05 - step * 0.011, 0.0002, 0.016), "#c9a55c r0.6", Vector3(0, 0.0034 + step * 0.0001, 0.028 - step * 0.016))
	_add(card, Vector3(0.004, 0.0002, 0.005), "#fff0b0 g1.5", Vector3(0.006, 0.0039, -0.004))
	_words(card, "The Evenholm", 0.011, Vector3(0, 0.0035, 0.041), "script", Color(0.96, 0.87, 0.66))
	var back := Node3D.new()
	back.rotation.z = PI
	card.add_child(back)
	_words(back, "Lovely here. So quiet.\nThey know my name already.\nI don't think I gave it.", 0.0085, Vector3(-0.002, 0.0005, 0), "hand", INK)
	held.verb = "Turn over"
	held.on_use = func(_by: Player) -> void:
		held.data.back = not held.data.back
		card.create_tween().tween_property(card, "rotation:z", PI if held.data.back else 0.0, 0.3)
	held.pose = Transform3D(Basis.from_euler(Vector3(1.15, 0.05, 0)), Vector3(0.09, -0.12, -0.3))
	return held


## Matches with the hotel's crest. Each one burns for a while.
static func matches() -> Held:
	var held := Held.new(&"matches", "Matchbook", Vector3(0.05, 0.012, 0.05))
	held.data = {"left": 12}
	_add(held, Vector3(0.05, 0.008, 0.045), "#1f4034 r0.6", Vector3(0, 0.004, 0))
	_add(held, Vector3(0.051, 0.0085, 0.008), "#c9a55c r0.5", Vector3(0, 0.004, 0.015))
	_words(held, "Evenholm", 0.0095, Vector3(0, 0.0085, -0.006), "deco", Color(0.93, 0.76, 0.44))
	var flame := OmniLight3D.new()
	flame.light_color = Color("#ffb060")
	flame.omni_range = 3.5
	flame.position = Vector3(-0.03, 0.09, -0.02)
	flame.visible = false
	held.add_child(flame)
	var stick := _add(held, Vector3(0.003, 0.06, 0.003), "#d8bd8a r0.9", Vector3(-0.03, 0.035, -0.02))
	var fire := MeshInstance3D.new()
	fire.mesh = Shapes.sphere(Vector3(0.012, 0.03, 0.012), Blocks.material("#ffc060 g5"), 10)
	fire.position = Vector3(-0.03, 0.078, -0.02)
	held.add_child(fire)
	fire.hide()
	stick.hide()
	held.verb = "Strike a match"
	held.on_use = func(by: Player) -> void:
		if flame.visible:
			return
		if int(held.data.left) == 0:
			Captions.say(by, "No matches left.")
			return
		held.data.left = int(held.data.left) - 1
		Sounds.play(by.camera, "hotel_match", Vector3(0, -0.1, -0.3), -10.0)
		for thing: Node3D in [flame, fire, stick]:
			thing.show()
		var burn := held.create_tween()
		for i: int in 40:
			burn.tween_property(flame, "light_energy", randf_range(0.7, 1.1) * (1.0 if i < 34 else (40 - i) / 7.0), 0.22)
		burn.tween_callback(func() -> void:
			for thing: Node3D in [flame, fire, stick]:
				thing.hide())
	held.pose = Transform3D(Basis.from_euler(Vector3(0.7, 0.3, 0)), Vector3(0.13, -0.16, -0.36))
	return held


static func _add(parent: Node3D, size: Vector3, paint: String, at: Vector3) -> MeshInstance3D:
	return Blocks.add_mesh(parent, "Part", Blocks.box_mesh(size, paint), at)


static func _words(parent: Node3D, text: String, height: float, at: Vector3, font: String, ink: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font(font)
	label.font_size = 48
	label.pixel_size = height / 48.0
	label.outline_size = 0
	label.modulate = ink
	label.position = at
	label.rotation.x = -PI / 2.0
	parent.add_child(label)
