class_name CasinoShowToys
extends Prop
## The prop table in the wings. Everything on it has its outline in white tape, and does what
## it does on stage. The origin is on the table top, and the front is +Z.

const CANE := &"casino_cane"

var _cane: Node3D


func _ready() -> void:
	# A tambourine, maracas, a slapstick, a dove in a hat, and a cane.
	var tambourine := pivot(Vector3(-0.72, 0.03, 0.02))
	part(Shapes.lathe(PackedVector2Array([Vector2(0.125, 0.0), Vector2(0.13, 0.05), Vector2(0.115, 0.05), Vector2(0.115, 0.0)]), Blocks.material("#c8452f r0.4")), Vector3(0, -0.028, 0), tambourine)
	cylinder(0.118, 0.004, Vector3(0, 0.018, 0), "#f4efe2 r0.7", tambourine)
	for i: int in 6:
		cylinder(0.018, 0.012, Vector3(0.122, 0, 0).rotated(Vector3.UP, TAU * i / 6.0), "#e8b04a r0.25 m0.8", tambourine)
	_use("Shake the tambourine", tambourine, Vector3(0.3, 0.14, 0.3), "haunted_parlor_jingle", Vector3(0.25, 0, 0.3))
	var maracas := pivot(Vector3(-0.32, 0.045, 0.02))
	for x: float in [-0.05, 0.05]:
		part(Shapes.sphere(Vector3(0.08, 0.075, 0.1), Blocks.material("#2fa39b r0.35" if x < 0.0 else "#dd7a2c r0.35"), 12), Vector3(x, 0, -0.06), maracas)
		tube([Vector3(x, -0.01, -0.02), Vector3(x * 1.4, -0.03, 0.13)], 0.009, "walnut", maracas)
	_use("Shake the maracas", maracas, Vector3(0.26, 0.14, 0.32), "loop_none", Vector3(0.4, 0.2, 0))
	var slap := pivot(Vector3(0.06, 0.015, 0.03))
	for y: float in [0.0, 0.018]:
		box(Vector3(0.055, 0.01, 0.34), Vector3(0, y, 0), "#d9b98a r0.6", slap)
	_use("Clap the slapstick", slap, Vector3(0.16, 0.12, 0.4), "foley_slapstick", Vector3(0.3, 0, 0))
	var hat := pivot(Vector3(0.42, 0.0, 0.0))
	part(Shapes.lathe(PackedVector2Array([Vector2(0.095, 0.0), Vector2(0.1, 0.15), Vector2(0.155, 0.155), Vector2(0.155, 0.165), Vector2(0.092, 0.165), Vector2(0.085, 0.02), Vector2(0.0001, 0.02)]), Blocks.material("#1b1b26 r0.4")), Vector3.ZERO, hat)
	var dove := pivot(Vector3(0, 0.02, 0), hat)
	part(Shapes.sphere(Vector3(0.08, 0.085, 0.15), Blocks.material("#f6f3ea r0.8"), 12), Vector3(0, 0.04, 0), dove)
	part(Shapes.sphere(Vector3(0.05, 0.055, 0.055), Blocks.material("#f6f3ea r0.8"), 10), Vector3(0, 0.1, 0.055), dove)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.01, 0), Vector2(0.01, 0), Vector2(0, 0.025)]), 0.008, Blocks.material("#dd7a2c r0.5")), Vector3(0, 0.1, 0.085), dove).rotation.x = PI / 2.0
	handle("Look in the hat", Vector3(0.32, 0.22, 0.32), Vector3(0.42, 0.1, 0), func(_player: Player) -> void:
		sound("haunted_attic_wings", Vector3(0.42, 0.2, 0), -8.0)
		var tween := create_tween().set_trans(Tween.TRANS_BACK)
		tween.tween_property(dove, "position:y", 0.17, 0.25)
		tween.tween_property(dove, "rotation:y", dove.rotation.y + 0.9, 0.4)
		tween.tween_interval(1.4)
		tween.tween_property(dove, "position:y", 0.02, 0.35)
		Captions.say(self, "A dove. Plaster. It still looks around first.", 3.0))
	_cane = pivot(Vector3(0.86, 0.02, 0.0))
	_make_cane(_cane, Basis(Vector3.RIGHT, PI / 2.0))
	handle("Take the cane", Vector3(0.2, 0.12, 0.8), Vector3(0.86, 0.04, 0), func(player: Player) -> void:
		if Hands.has(self, String(CANE)):
			Hands.of(player).discard()
			_cane.visible = true
		elif _cane.visible:
			_cane.visible = false
			var held := Held.new(CANE, "Cane", Vector3(0.05, 0.05, 0.8))
			_make_cane(held, Basis.IDENTITY)
			held.pose = Transform3D(Basis.from_euler(Vector3(-0.3, 0, 0.5)), Vector3(0.28, -0.42, -0.6))
			held.verb = "Twirl"
			held.on_use = func(by: Player) -> void:
				Sounds.play(by, "gym_hall_whoosh", Vector3.ZERO, -10.0, 1.3)
				held.create_tween().tween_property(held, "rotation:z", 0.5, 0.5).from(0.5 + TAU)
			Hands.of(player).take(held)
		sound("hotel_stand", Vector3(0.86, 0.1, 0), -10.0))


func _make_cane(parent: Node3D, turn: Basis) -> void:
	for piece: Array in [["#1b1b26 r0.25", -0.36, 0.33, 0.011], ["#f4efe2 r0.3", 0.33, 0.4, 0.012], ["#f4efe2 r0.3", -0.4, -0.36, 0.012]]:
		part(Shapes.tube(PackedVector3Array([turn * Vector3(0, piece[1], 0), turn * Vector3(0, piece[2], 0)]), piece[3], Blocks.material(piece[0]), 10), Vector3.ZERO, parent)


func _use(prompt: String, thing: Node3D, size: Vector3, noise: String, swing: Vector3) -> void:
	var rest := thing.position
	handle(prompt, size, rest + Vector3(0, size.y * 0.3, 0), func(_player: Player) -> void:
		for i: int in 3 if noise != "foley_slapstick" else 1:
			sound(noise if noise != "loop_none" else "casino_show_powder", rest, -6.0, randf_range(0.95, 1.1) * (1.0 if noise != "loop_none" else 1.8))
			var tween := create_tween()
			tween.tween_property(thing, "position", rest + Vector3(0, 0.12, 0), 0.07)
			tween.parallel().tween_property(thing, "rotation", swing, 0.07)
			tween.tween_property(thing, "position", rest, 0.13)
			tween.parallel().tween_property(thing, "rotation", Vector3.ZERO, 0.13)
			await tween.finished)
