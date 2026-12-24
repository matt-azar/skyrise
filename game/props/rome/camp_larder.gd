class_name RomeCampLarder
extends Prop
## What the mess has to put in the pot, on a plank. Everything here goes in by the handful.

## What it is called, its color, and what the bowl holds it as.
const STORES: Array[Array] = [["lentils", "#6a4a24 r1"], ["onion", "#c9b48a r0.7"], ["bacon", "#8a4236 r0.6"], ["salt", "#d8d4c8 r1"], ["vinegar", "#3f1a18 r0.15"], ["fish sauce", "#5a3d18 r0.15"]]


func _ready() -> void:
	for i: int in STORES.size():
		var at := Vector3(-0.62 + i * 0.248, 0.47, 0.03 * (i % 2 * 2 - 1))
		var what: String = STORES[i][0]
		var wet := what in ["vinegar", "fish sauce"]
		if wet:
			lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.052, 0.05), Vector2(0.048, 0.1), Vector2(0.02, 0.14), Vector2(0.018, 0.18), Vector2(0.026, 0.19), Vector2(0, 0.185)], at, "#a5613c r0.8" if i % 2 == 0 else "#7c4a30 r0.8")
		else:
			lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.09, 0.045), Vector2(0.095, 0.06), Vector2(0.088, 0.06), Vector2(0.0, 0.03)], at, "#6b4a2f r0.75" if i % 2 == 0 else "#a5613c r0.85")
			_fill(what, at + Vector3(0, 0.045, 0), STORES[i][1])
		handle("Add " + what, Vector3(0.2, 0.2, 0.26), at + Vector3(0, 0.09, 0), func(_player: Player) -> void: _add(what, at))


func _fill(what: String, at: Vector3, color: String) -> void:
	match what:
		"onion":
			for i: int in 4:
				ball(0.034, at + Vector3([-0.03, 0.035, 0.0, 0.005][i], 0.012 + (0.035 if i == 3 else 0.0), [-0.02, -0.015, 0.035, 0.0][i]), "#b98a4a r0.5")
		"bacon":
			for i: int in 3:
				rounded(Vector3(0.09, 0.018, 0.05), 0.006, at + Vector3(0, 0.008 + i * 0.018, 0.004 * i), color if i != 1 else "#c9a08a r0.6").rotation.y = i * 0.5
		_:
			part(Shapes.lathe(PackedVector2Array([Vector2(0.08, 0), Vector2(0.05, 0.022), Vector2(0, 0.03)]), Blocks.material(color), 16), at)


func _add(what: String, at: Vector3) -> void:
	var pot := get_tree().get_first_node_in_group(&"rome_camp_pot") as RomeCampPot
	if pot == null:
		return
	sound("rome_camp_drop", at, -12.0, 1.3)
	pot.add(what)
