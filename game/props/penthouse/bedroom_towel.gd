extends PenthouseRoom
## A towel off the warm rail.

var _pile: Node3D
var _left := 3


func _ready() -> void:
	_pile = pivot(Vector3(0, 0, 0))
	for i: int in 3:
		var one := pivot(Vector3(0, 0.012 + i * 0.062, 0.004 * (i % 2)), _pile)
		_fold(one, i)
	handle("Take a towel", Vector3(0.44, 0.22, 0.34), Vector3(0, 0.1, 0), func(player: Player) -> void:
		var hands := Hands.of(player)
		if hands.item != null and hands.item.id == &"towel" and _left < 3:
			hands.discard()
			_pile.get_child(_left).call(&"show")
			_left += 1
			sound(S + "cloth", Vector3.ZERO, -10.0)
			return
		if _left == 0:
			Captions.say(self, "The shelf is still warm.")
			return
		_left -= 1
		_pile.get_child(_left).call(&"hide")
		sound(S + "cloth", Vector3.ZERO, -8.0)
		var towel := Held.new(&"towel", "Warm towel", Vector3(0.38, 0.06, 0.28))
		_fold(towel, _left)
		towel.pose = Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.2, -0.32, -0.55))
		towel.verb = "Dry off"
		towel.on_use = func(by: Player) -> void:
			Sounds.play(by.camera, S + "cloth", Vector3(0, 0, -0.2), -6.0, 0.9)
			Captions.say(by, ["Warm, as if off somebody's shoulders.", "Dry. Drier than you were.", "It smells of cedar."].pick_random())
		hands.take(towel))


func _fold(home: Node3D, number: int) -> void:
	rounded(Vector3(0.38, 0.056, 0.28), 0.026, Vector3(0, 0.028, 0), "pent_cream" if number % 2 == 0 else "pent_velvet", home)
	box(Vector3(0.02, 0.058, 0.282), Vector3(0.12, 0.028, 0), "pent_brass" if number % 2 else "pent_rust", home)
