extends Prop
## Fortune cookies by the register. Take as many as you like.


func _ready() -> void:
	handle("Take a fortune cookie", Vector3(0.24, 0.26, 0.24), Vector3(0, 0.13, 0), _give)
	for i: int in 9:
		_cookie(self).position = Vector3(cos(i * 2.4) * 0.05, 0.03 + i * 0.012, sin(i * 2.4) * 0.05)


func _cookie(parent: Node3D) -> Node3D:
	var root := pivot(Vector3.ZERO, parent)
	root.rotation = Vector3(randf(), randf() * 6.0, randf())
	for side: float in [-1.0, 1.0]:
		var half := part(Shapes.sphere(Vector3(0.032, 0.024, 0.042), Blocks.material("#d8a050 r0.5"), 12), Vector3(side * 0.011, 0, 0), root)
		half.rotation.z = side * 0.6
	return root


func _give(player: Player) -> void:
	var cookie := Held.new(&"fortune_cookie", "Fortune cookie", Vector3(0.05, 0.03, 0.05))
	_cookie(cookie).position.y = 0.015
	cookie.pose = Transform3D(Basis.IDENTITY, Vector3(0.14, -0.17, -0.4))
	cookie.verb = "Crack open"
	cookie.on_use = func(by: Player) -> void:
		var fortunes: Array = FoodCourt.data().fortunes
		var number := int(Facts.value("food_court.fortunes", 0))
		Facts.put("food_court.fortunes", number + 1)
		var slip := Held.new(&"fortune", "Fortune", Vector3(0.09, 0.004, 0.03))
		box(Vector3(0.15, 0.0006, 0.03), Vector3.ZERO, "#f8f4ea r0.9", slip)
		var line := words(fortunes[number % fortunes.size()], 0.0085, Vector3(0, 0.001, 0), Color("a02828"), "typed", slip)
		line.rotation.x = -PI / 2.0
		line.width = 0.14 / line.pixel_size
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.line_spacing = -14.0
		slip.pose = Transform3D(Basis(Vector3.RIGHT, 1.3), Vector3(0, -0.07, -0.22))
		Sounds.play(by.camera, "crack", Vector3(0, -0.1, -0.3), -8.0)
		Hands.of(by).discard()
		Hands.of(by).take(slip)
	Hands.of(player).take(cookie)
