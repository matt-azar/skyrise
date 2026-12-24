extends Prop
## The front desk's bell. Nobody comes.

var _rung := 0


func _ready() -> void:
	lathe([Vector2(0.05, 0), Vector2(0.052, 0.012), Vector2(0.046, 0.016)], Vector3.ZERO, "#1b1a18 r0.4")
	lathe([Vector2(0.045, 0.018), Vector2(0.043, 0.034), Vector2(0.03, 0.05), Vector2(0.006, 0.057), Vector2(0.006, 0.07), Vector2(0, 0.07)], Vector3.ZERO, "chrome")
	handle("Ring bell", Vector3(0.12, 0.1, 0.12), Vector3(0, 0.05, 0), _ring)


func _ring(_player: Player) -> void:
	sound("order_bell", Vector3(0, 0.05, 0), -6.0, 1.25)
	_rung += 1
	if _rung == 3:
		Captions.say(self, "The echo takes a long time to finish.")
	fact("museum/desk_bell")
