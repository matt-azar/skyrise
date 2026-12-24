extends Prop
## The break room's coffee urn. It is always full and always hot.

var _light: MeshInstance3D


func _ready() -> void:
	_light = ball(0.012, Vector3(0.09, 0.075, 0.155), "#ff6a3a r0.3 g1.6")
	handle("Pour a coffee", Vector3(0.42, 0.62, 0.42), Vector3(0, 0.31, 0.02), func(player: Player) -> void:
		sound("freight_pour", Vector3(0, 0.12, 0.2), -8.0)
		Hands.of(player).take(_cup()))
	var basement := Basement.of(self)
	basement.power_changed.connect(func(on: bool) -> void: _light.visible = on)


static func _cup() -> Held:
	var item := Held.new(&"cup", "Coffee", Vector3(0.08, 0.1, 0.08))
	var m := FreightMesh.new()
	m.look(0.0, 0.3).lathe([[0.034, 0.0], [0.038, 0.09], [0.034, 0.09], [0.031, 0.075], [0.0, 0.075]], Vector3.ZERO, "#dfd6bf", Vector3.ZERO, 14).tube([Vector3(0.036, 0.075, 0), Vector3(0.062, 0.065, 0), Vector3(0.058, 0.03, 0), Vector3(0.036, 0.022, 0)], 0.005, "#dfd6bf").box(Vector3(0.001, 0.02, 0.03), Vector3(-0.037, 0.04, 0), "#2f4a38")
	m.look(0.0, 0.1).cyl(0.0335, 0.002, Vector3(0, 0.074, 0), "#24140c", Vector3.ZERO, 14)
	var cup := MeshInstance3D.new()
	cup.mesh = m.mesh()
	item.add_child(cup)
	item.verb = "Drink"
	item.data = {"sips": 4}
	item.on_use = func(player: Player) -> void:
		if int(item.data.sips) <= 0:
			Captions.say(player, "Empty.")
			return
		item.data.sips = int(item.data.sips) - 1
		Sounds.play(player, "freight_sip", Vector3(0, 1.6, 0), -12.0)
		var tip := item.create_tween()
		tip.tween_property(item, "rotation:x", 0.7, 0.25)
		tip.tween_property(item, "rotation:x", 0.0, 0.35)
		if int(item.data.sips) == 0:
			Captions.say(player, "There is a name on the bottom of the mug. It is yours, misspelled.")
	return item
