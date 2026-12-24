class_name MobyWorksTambourine
## The tambourine itself, for its nail and for the hand.

const OUT := 0.13


static func mesh() -> ArrayMesh:
	var mold := MobyWorksMold.new()
	mold.lathe([Vector2(OUT - 0.006, -0.024), Vector2(OUT, -0.024), Vector2(OUT, 0.024), Vector2(OUT - 0.006, 0.024), Vector2(OUT - 0.006, -0.024)], Vector3.ZERO, "#7a2f25 r0.55", Vector3.ZERO, 28)
	mold.lathe([Vector2(0, 0.0215), Vector2(OUT - 0.004, 0.0215), Vector2(OUT + 0.002, 0.016), Vector2(OUT + 0.002, 0.024), Vector2(OUT - 0.004, 0.0255), Vector2(0, 0.0255)], Vector3.ZERO, "#c9b68e r0.7", Vector3.ZERO, 28)
	for i: int in 7:
		var angle := TAU * i / 7.0
		var at := Vector3(sin(angle), 0, cos(angle)) * OUT
		mold.box(Vector3(0.042, 0.022, 0.009), at + Vector3(0, -0.004, 0), "#17100c r1", Vector3(0, rad_to_deg(angle), 0))
		for y: float in [-0.007, -0.001]:
			mold.rod(0.0145, 0.0022, at + Vector3(0, y, 0), "#a5823e r0.35 m0.85", Vector3(6, 0, 4), 10)
	return mold.mesh()


static func make() -> Held:
	var held := Held.new(&"tambourine", "Tambourine", Vector3(0.27, 0.05, 0.27))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.95, 0.1, 0.15)), Vector3(0.14, -0.17, -0.46))
	held.mass = 0.3
	var arm := Node3D.new()
	arm.position.y = 0.025
	held.add_child(arm)
	var look := MeshInstance3D.new()
	look.mesh = mesh()
	arm.add_child(look)
	held.verb = "Beat"
	held.data = {"beats": 0}
	held.on_use = func(_player: Player) -> void:
		var beats := int(held.data.beats) + 1
		held.data["beats"] = beats
		var hit := beats % 4 != 0
		Sounds.play(held, "moby_works_tambourine" if hit else "moby_works_tambourine_shake", Vector3.ZERO, -3.0, randf_range(0.97, 1.04))
		var swing := held.create_tween()
		if hit:
			swing.tween_property(arm, "position", Vector3(0, 0.0, 0.03), 0.04)
			swing.tween_property(arm, "position", Vector3(0, 0.025, 0), 0.16).set_trans(Tween.TRANS_BACK)
		else:
			for i: int in 4:
				swing.tween_property(arm, "rotation:z", 0.25 if i % 2 == 0 else -0.25, 0.05)
			swing.tween_property(arm, "rotation:z", 0.0, 0.05)
		if beats == 12:
			Captions.say(held, "“Rig-a-dig, dig, dig!”")
	return held
