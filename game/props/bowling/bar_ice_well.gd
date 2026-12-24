extends Prop
## A steel well of ice behind the bar. It is always full.


func _ready() -> void:
	const Mixing := preload("res://game/props/bowling/bar_mixing.gd")
	for i: int in 5:
		Mixing.ice_heap(self, self, Vector3(-0.17 + i * 0.085, 0.70 + 0.012 * (i % 2), 0), 0.115, 26)
	box(Vector3(0.45, 0.02, 0.23), Vector3(0, 0.68, 0), "#c4d2da r0.2")
	var scoop := pivot(Vector3(0.12, 0.76, 0.03))
	scoop.rotation = Vector3(0.3, 0.6, 0.35)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.002, 0), Vector2(0.026, 0.004), Vector2(0.03, 0.02), Vector2(0.03, 0.08), Vector2(0.028, 0.08), Vector2(0.026, 0.02)]), Blocks.material("chrome"), 20), Vector3.ZERO, scoop).rotation.x = PI / 2.0
	tube([Vector3(0, 0, -0.005), Vector3(0, 0.012, -0.06), Vector3(0, 0.014, -0.12)], 0.007, "chrome", scoop)
	handle("Take some ice", Vector3(0.46, 0.14, 0.26), Vector3(0, 0.75, 0), func(_player: Player) -> void:
		sound("ice_drop", Vector3(0, 0.75, 0), -8.0, randf_range(0.9, 1.1))
		var glass := BarDrinks.glass_in_hand(self)
		if glass == null:
			Captions.say(self, "Cold, and clear all the way through.")
		elif glass.ice < 5 and glass.room_left() > BarGlass.CUBE_OUNCES:
			glass.add_ice()
		else:
			Captions.say(self, "No room for more."))
