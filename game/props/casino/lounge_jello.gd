extends Prop
## A jello tower of five tiers. It minds being touched, and gives a helping to a plate.

var _tiers: Array[Node3D] = []
var _shaken := 0.0
var _time := 0.0


func _ready() -> void:
	HotelFood.turned(self, [0.0, 0.0, 0.07, 0.0, 0.02, 0.02, 0.016, 0.07, 0.19, 0.085, 0.192, 0.09, 0.0, 0.09], Vector3.ZERO, "#cfe6e4 r0.1", 24)
	var paints: Array[String] = ["#ff3a2a r0.08 g0.35 a0.85", "#ffb020 r0.08 g0.35 a0.85", "#2fd07a r0.08 g0.3 a0.85", "#2a9cff r0.08 g0.35 a0.85", "#ff4f8f r0.08 g0.35 a0.85"]
	var under: Node3D = self
	for i: int in 5:
		var wide := 0.15 - 0.024 * i
		var tier := pivot(Vector3(0, 0.09 if i == 0 else 0.075, 0), under)
		var outline: Array[float] = [0.0, 0.0, wide, 0.0, wide * 0.96, 0.05, wide * 0.86, 0.074, 0.0, 0.074]
		HotelFood.turned(tier, outline, Vector3.ZERO, paints[i], 12)
		_tiers.append(tier)
		under = tier
	HotelFood.ball(under, Vector3.ONE * 0.034, Vector3(0, 0.085, 0), "#b01828 r0.2", 12)
	var serve := handle("Serve yourself some jello", Vector3(0.34, 0.5, 0.34), Vector3(0, 0.27, 0), func(player: Player) -> void:
		_shaken = 1.0
		_time = 0.0
		set_process(true)
		sound("casino_lounge_jiggle", Vector3(0, 0.3, 0), -4.0)
		if CasinoLoungePlate.in_hand(player) == null:
			Captions.say(self, "It says no, for quite some time.")
		else:
			CasinoLoungePlate.add(player, "jello", self))
	serve.name = "Serve"
	set_process(false)
	Blocks.light_from_probes(self)


func _process(delta: float) -> void:
	_time += delta
	_shaken = maxf(_shaken - delta * 0.45, 0.0)
	for i: int in _tiers.size():
		var sway := 0.075 * _shaken * _shaken * sin(_time * 13.0 - i * 0.7)
		_tiers[i].rotation = Vector3(sway * 0.4, 0, sway)
		_tiers[i].scale = Vector3(1.0 - sway * 0.4, 1.0 + sway * 0.4, 1.0 - sway * 0.4)
	if _shaken <= 0.0:
		set_process(false)
