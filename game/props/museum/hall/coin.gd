class_name MuseumCoin
## Coins and pressed pennies for the hall's donation funnel and penny press.

const COPPER := "#b4683a r0.35 m0.8"


static func cent() -> Held:
	var coin := Held.new(&"museum_coin", "Cent", Vector3(0.03, 0.012, 0.03))
	var disc := MeshInstance3D.new()
	disc.mesh = Blocks.cylinder_mesh(Vector3(0.024, 0.0025, 0.024), COPPER)
	disc.position.y = 0.0015
	coin.add_child(disc)
	coin.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.3, 0)), Vector3(0.1, -0.12, -0.3))
	coin.verb = "Look"
	coin.on_use = func(by: Player) -> void:
		Captions.say(by, "One cent, dated 1931. It looks new.")
	return coin


static func pressed(design: String, motto: String) -> Held:
	var penny := Held.new(StringName("museum_penny:" + design), "Pressed penny", Vector3(0.05, 0.012, 0.03))
	var oval := MeshInstance3D.new()
	oval.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.012, 0), Vector2(0.0125, 0.0007), Vector2(0.012, 0.0014), Vector2(0, 0.0014)]),
			Blocks.material(COPPER), 24, Vector2(1.75, 1.0))
	penny.add_child(oval)
	var label := Label3D.new()
	label.text = design.to_upper()
	label.font = Lettering.font("deco")
	label.font_size = 48
	label.outline_size = 0
	label.pixel_size = 0.0052 / 48.0
	label.modulate = Color(0.34, 0.16, 0.08)
	label.position.y = 0.002
	label.rotation.x = -PI / 2.0
	penny.add_child(label)
	penny.pose = Transform3D(Basis.from_euler(Vector3(1.15, 0, 0)), Vector3(0.055, -0.07, -0.2))
	penny.verb = "Look"
	penny.on_use = func(by: Player) -> void:
		Captions.say(by, "%s. Around the edge: \u201c%s\u201d" % [design, motto])
	return penny
