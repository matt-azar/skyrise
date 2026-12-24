extends Prop
## Eight candles on an iron hoop, hung from a beam. Their light is in the floor's data.


func _ready() -> void:
	for i: int in 8:
		var angle := TAU * i / 8.0
		RomeFlame.add(self, Vector3(cos(angle) * 0.512, 0.146 + 0.02 * (i % 3), sin(angle) * 0.512), 0.06)
