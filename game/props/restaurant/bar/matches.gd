extends Prop
## A china pot of match boxes, with the house's name on them. Take one and strike it.


func _ready() -> void:
	for i: int in 3:
		var box_ := pivot(Vector3(-0.008 + i * 0.012, 0.03, 0.004 * (i % 2)))
		box_.rotation = Vector3(0.1 * (i - 1), 0.3 * i, PI / 2.0 + 0.25 * (i - 1))
		_draw(box_)
	handle("Take a box of matches", Vector3(0.1, 0.1, 0.1), Vector3(0, 0.05, 0), func(player: Player) -> void: take(player))
	Blocks.light_from_probes(self)


func _draw(to: Node3D) -> void:
	box(Vector3(0.05, 0.013, 0.032), Vector3(0, 0.0065, 0), "#14565c r0.6", to)
	box(Vector3(0.0515, 0.009, 0.029), Vector3(0, 0.0065, 0), "#d8cba8 r0.9", to)
	words("Personne", 0.0095, Vector3(0, 0.0132, 0), Color("e6c878"), "deco", to).rotation.x = -PI / 2.0


func take(player: Player) -> Held:
	var held := Held.new(&"matches", "Matches", Vector3(0.05, 0.013, 0.032))
	_draw(held)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.7, 0.3, 0)), Vector3(0.16, -0.17, -0.36))
	held.verb = "Strike a match"
	held.data = {"left": 7}
	held.on_use = func(by: Player) -> void: HotelMatches._strike(by, held)
	Hands.of(player).take(held)
	sound("gumball", Vector3.ZERO, -26.0, 2.0)
	return held
