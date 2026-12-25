class_name RomeCampLarder
extends Prop
## What the mess has to put in the pot, on a plank. Everything here goes in by the handful.

## What it is called, and its color.
const STORES: Array[Array] = [["lentils", "#6a4a24 r1"], ["onion", "#c9b48a r0.7"], ["bacon", "#8a4236 r0.6"], ["salt", "#d8d4c8 r1"], ["vinegar", "#3f1a18 r0.15"], ["fish sauce", "#5a3d18 r0.15"]]


func _ready() -> void:
	for i: int in STORES.size():
		var at := Vector3(-0.62 + i * 0.248, 0.47, 0.03 * (i % 2 * 2 - 1))
		var what: String = STORES[i][0]
		var wet := what in ["vinegar", "fish sauce"]
		if wet:
			part(RomeFinds.mesh("jug_round" if what == "vinegar" else "flask"), at).scale = Vector3.ONE * 0.8
		else:
			part(RomeFinds.mesh("bowl_clay" if i % 2 == 0 else "bowl_red"), at)
			_fill(what, at, STORES[i][1])
		handle("Add " + what, Vector3(0.2, 0.2, 0.26), at + Vector3(0, 0.09, 0), func(_player: Player) -> void: _add(what, at))


func _fill(what: String, at: Vector3, color: String) -> void:
	match what:
		"onion":
			for i: int in 4:
				var onion := part(RomeFinds.mesh("onion"), at + Vector3([-0.028, 0.03, 0.0, 0.003][i], 0.021 + (0.036 if i == 3 else 0.0), [-0.018, -0.016, 0.032, 0.0][i]))
				onion.scale = Vector3.ONE * 0.62
				onion.rotation = Vector3(0.3 * i, 1.9 * i, 0.2)
		"bacon":
			for i: int in 3:
				rounded(Vector3(0.09, 0.018, 0.05), 0.006, at + Vector3(0, 0.028 + i * 0.018, 0.004 * i), color if i != 1 else "#c9a08a r0.6").rotation.y = i * 0.5
		_:
			part(Shapes.lathe(PackedVector2Array([Vector2(0.066, 0), Vector2(0.04, 0.016), Vector2(0, 0.022)]), Blocks.material(color), 16), at + Vector3(0, 0.038, 0))


func _add(what: String, at: Vector3) -> void:
	var pot := get_tree().get_first_node_in_group(&"rome_camp_pot") as RomeCampPot
	if pot == null:
		return
	sound("rome_camp_drop", at, -12.0, 1.3)
	pot.add(what)
