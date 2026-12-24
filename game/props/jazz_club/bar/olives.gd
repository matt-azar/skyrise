extends Prop
## A jar of olives, with picks in a copper thimble beside it.

var _eaten := 0


func _ready() -> void:
	var jar := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.055, 0.01), Vector2(0.055, 0.12), Vector2(0.045, 0.135), Vector2(0.047, 0.15), Vector2(0.0445, 0.15), Vector2(0.043, 0.134), Vector2(0.0525, 0.119), Vector2(0.0525, 0.012), Vector2(0, 0.008)]), null, 24), Vector3.ZERO)
	jar.material_override = BarGlass.clear_glass()
	var still := pivot(Vector3.ZERO)
	for i: int in 34:
		var out := 0.04 * sqrt((i % 7) / 6.0)
		ball(0.0115, Vector3(cos(i * 2.4) * out, 0.022 + (i / 34.0) * 0.082, sin(i * 2.4) * out), "#7f8c36 r0.3", still)
		if i % 3 == 0:
			ball(0.004, Vector3(cos(i * 2.4) * (out + 0.009), 0.022 + (i / 34.0) * 0.082, sin(i * 2.4) * (out + 0.009)), "#b8402a r0.3", still)
	lathe([Vector2(0, 0), Vector2(0.017, 0), Vector2(0.02, 0.05), Vector2(0.018, 0.05), Vector2(0.015, 0.004), Vector2(0, 0.004)], Vector3(-0.09, 0, 0.02), "#c77a55 r0.3 m0.9", still)
	for i: int in 7:
		var pick := cylinder(0.0012, 0.08, Vector3(-0.09 + cos(i) * 0.008, 0.045, 0.02 + sin(i) * 0.008), "#c9c8c4 r0.25 m1", still)
		pick.rotation = Vector3(sin(i) * 0.18, 0, -cos(i) * 0.18)
	BarMesh.merge(still)
	handle("Take an olive", Vector3(0.16, 0.17, 0.14), Vector3(-0.02, 0.08, 0), _take)


func _take(player: Player) -> void:
	var held := Held.new(&"olive", "Olive", Vector3(0.03, 0.03, 0.1))
	held.add_child(HotelGlass.garnish("olive"))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.3, 0.3, 0.3)), Vector3(0.13, -0.13, -0.32))
	held.verb = "Eat"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "bite", Vector3(0, -0.1, -0.3), -14.0, 1.3)
		_eaten += 1
		if _eaten in [1, 3, 6]:
			Captions.say(by, {1: "Salt, and a good reason to order something.", 3: "That is supper, by some standards.", 6: "Gus counts these too."}[_eaten])
		Hands.of(by).discard()
	Hands.of(player).take(held)
	sound("splat", Vector3(0, 0.1, 0), -26.0, 1.8)
