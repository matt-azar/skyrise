extends Prop
## A dish of change by the register. NEED ONE? it says, and means it.

const ENOUGH := 6

var _coins: Array[MeshInstance3D] = []


func _ready() -> void:
	for i: int in 11:
		var a := i * 2.4
		var coin := cylinder(0.012, 0.002, Vector3(cos(a) * 0.012 * sqrt(i), 0.016 + 0.0018 * (i % 4), sin(a) * 0.012 * sqrt(i)), "#c4c8c8 r0.3 m0.9" if i % 4 else "#a86a3c r0.4 m0.9")
		coin.rotation = Vector3(0.15 * sin(a), 0, 0.15 * cos(a))
		_coins.append(coin)
	words("NEED ONE?\nTAKE FOUR.", 0.018, Vector3(0, 0.07, -0.05), Color(0.06, 0.09, 0.1), "hand")
	handle("Take four quarters", Vector3(0.18, 0.14, 0.18), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		var stop := RestStop.of(self)
		if stop.quarters() >= ENOUGH:
			Captions.say(self, "%s That is plenty." % stop.purse())
			return
		stop.give_quarters(4)
		sound("reststop_coin", Vector3.ZERO, -8.0)
		Captions.say(self, stop.purse()))
