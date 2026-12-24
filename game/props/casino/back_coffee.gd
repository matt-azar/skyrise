extends Prop
## The Eye's coffee: a percolator on a hot plate, and four cups. It is not good coffee.

const SIPS := 3
const CUPS := 4
const SAYS: Array[String] = ["Hot, at least.", "It has been on since the opening.", "You are now extremely awake."]

var _cups: Array[MeshInstance3D] = []


func _ready() -> void:
	var art := BowlingAssembly.new()
	art.rounded(Vector3(0.24, 0.045, 0.24), 0.01, Vector3(-0.2, 0.022, 0), "#ecdcb6 r0.4")
	art.cylinder(0.085, 0.01, Vector3(-0.2, 0.048, 0), "#17130f r0.5")
	art.lathe([Vector2(0.08, 0), Vector2(0.083, 0.01), Vector2(0.062, 0.19), Vector2(0.064, 0.2), Vector2(0.04, 0.225), Vector2(0.012, 0.23), Vector2(0, 0.23)], Vector3(-0.2, 0.053, 0), "#c9ccd0 r0.2 m0.9", Vector3.ZERO, 22)
	art.ball(Vector3(0.034, 0.03, 0.034), Vector3(-0.2, 0.295, 0), "#d8ecf4 r0.1")
	art.tube([Vector3(-0.2, 0.17, 0.066), Vector3(-0.2, 0.2, 0.105), Vector3(-0.2, 0.235, 0.125)], 0.013, "#c9ccd0 r0.2 m0.9")
	art.tube([Vector3(-0.2, 0.235, -0.062), Vector3(-0.2, 0.23, -0.12), Vector3(-0.2, 0.12, -0.115), Vector3(-0.2, 0.09, -0.078)], 0.011, "#17130f r0.4")
	art.ball(Vector3.ONE * 0.016, Vector3(-0.12, 0.024, 0.122), "#ff8a4a g2")
	art.cylinder(0.05, 0.004, Vector3(0.3, 0.002, 0.08), "#ecdcb6 r0.4", Vector3.ZERO, 20) # Sugar
	for i: int in 5:
		art.box(Vector3.ONE * 0.013, Vector3(0.28 + (i % 3) * 0.018, 0.01 + (i / 3) * 0.013, 0.075 + (i % 2) * 0.012), "#fbf8f0 r0.8", Vector3(0, i * 31.0, 0))
	part(art.build(), Vector3.ZERO)
	for i: int in CUPS:
		_cups.append(part(_cup(false), Vector3(0.03 + (i % 2) * 0.11, 0, -0.08 + (i / 2) * 0.12)))
		_cups[i].rotation.y = i * 1.1
	handle("Pour a cup of coffee", Vector3(0.6, 0.32, 0.36), Vector3(-0.06, 0.16, 0), _pour)


func _pour(player: Player) -> void:
	if Hands.has(self, "casino_coffee"):
		var mine := Hands.carried(self)
		mine.data["sips"] = SIPS
		mine.verb = "Drink"
		Hands.of(player).describe()
		sound("casino_back_pour", Vector3(-0.2, 0.2, 0), -8.0)
		return
	for cup: MeshInstance3D in _cups: # They are washed and back by the time the last one goes.
		if cup == _cups.back() and not cup.visible:
			for one: MeshInstance3D in _cups:
				one.show()
	for cup: MeshInstance3D in _cups:
		if cup.visible:
			cup.hide()
			break
	sound("casino_back_pour", Vector3(-0.2, 0.2, 0), -8.0)
	var held := Held.new(&"casino_coffee", "Coffee", Vector3(0.09, 0.08, 0.09))
	var mesh := MeshInstance3D.new()
	mesh.mesh = _cup(true)
	held.add_child(mesh)
	held.verb = "Drink"
	held.data = {"sips": SIPS}
	held.on_use = func(who: Player) -> void:
		var left := int(held.data.sips)
		if left <= 0:
			Captions.say(held, "Empty. There is a ring at the bottom, and a comet.", 3.0)
			return
		held.data["sips"] = left - 1
		Sounds.play(held, "freight_sip", Vector3.ZERO, -8.0)
		Captions.say(held, SAYS[SIPS - left], 3.0)
		if left == 1:
			held.verb = "Look in the cup"
			Hands.of(who).describe()
	Hands.of(player).take(held)


func _cup(full: bool) -> ArrayMesh:
	var art := BowlingAssembly.new()
	art.lathe([Vector2(0.026, 0), Vector2(0.036, 0.012), Vector2(0.04, 0.075), Vector2(0.037, 0.075), Vector2(0.033, 0.015), Vector2(0, 0.012)], Vector3.ZERO, "#2fa39b r0.3", Vector3.ZERO, 16)
	art.tube([Vector3(0.038, 0.062, 0), Vector3(0.062, 0.056, 0), Vector3(0.06, 0.028, 0), Vector3(0.036, 0.022, 0)], 0.005, "#2fa39b r0.3", 6)
	if full:
		art.cylinder(0.036, 0.001, Vector3(0, 0.064, 0), "#2a1710 r0.1", Vector3.ZERO, 16)
	return art.build()
