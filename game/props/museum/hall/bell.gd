extends Prop
## The front desk's bell.


func _ready() -> void:
	lathe([Vector2(0.05, 0), Vector2(0.052, 0.012), Vector2(0.046, 0.016)], Vector3.ZERO, "#1b1a18 r0.4")
	# A dome with a lip, and the plunger's mushroom button in a collar.
	lathe([Vector2(0.046, 0.016), Vector2(0.048, 0.019), Vector2(0.045, 0.023), Vector2(0.043, 0.034), Vector2(0.036, 0.045),
			Vector2(0.024, 0.053), Vector2(0.012, 0.057), Vector2(0.01, 0.061), Vector2(0.005, 0.062), Vector2(0.005, 0.068),
			Vector2(0.014, 0.07), Vector2(0.015, 0.074), Vector2(0.011, 0.079), Vector2(0, 0.081)], Vector3.ZERO, "chrome")
	for i: int in 3: # The screws that hold the base down.
		var at := Vector3(sin(TAU * i / 3.0 + 0.5), 0, cos(TAU * i / 3.0 + 0.5)) * 0.049
		ball(0.004, at + Vector3(0, 0.012, 0), "museum_brass")
	handle("Ring bell", Vector3(0.12, 0.1, 0.12), Vector3(0, 0.05, 0), _ring)


func _ring(_player: Player) -> void:
	sound("order_bell", Vector3(0, 0.05, 0), -6.0, 1.25)
	fact("museum/desk_bell")
