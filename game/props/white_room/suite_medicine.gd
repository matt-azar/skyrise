extends WhiteRoomProp
## Medicine by the bed: a bottle, a spoon and three small glasses to be taken in
## order.

const LINES: Array[String] = ["The first one tastes of mint.", "The second one tastes of the first one.", "The third is water. You feel looked after."]

var taken := 0

var _full: Array[MeshInstance3D] = []


func _ready() -> void:
	middle = Vector3(0, 0.08, 0)
	var parts: Array = [
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.021, 0), Vector2(0.023, 0.006), Vector2(0.023, 0.07), Vector2(0.01, 0.086), Vector2(0.01, 0.1)]), Blocks.material("#5a3414 r0.1 a0.8")), Vector3(-0.045, 0, -0.045)],
		[Blocks.cylinder_mesh(Vector3(0.022, 0.016, 0.022), "#e8e4d8 r0.6"), Vector3(-0.045, 0.106, -0.045)],
		[Blocks.box_mesh(Vector3(0.034, 0.034, 0.0006), "#efe9d8 r0.9"), Vector3(-0.045, 0.04, -0.0215)],
		[Shapes.sphere(Vector3(0.024, 0.006, 0.034), Blocks.material("#d4d6d4 r0.18 m0.7"), 12), Vector3(-0.08, 0.004, 0.02)],
		[Blocks.box_mesh(Vector3(0.005, 0.002, 0.08), "#d4d6d4 r0.18 m0.7"), Vector3(-0.08, 0.004, 0.075)]]
	for i: int in 3:
		var at := _glass_at(i)
		parts.append([Shapes.lathe(PackedVector2Array([Vector2(0, 0.004), Vector2(0.013, 0.004), Vector2(0.018, 0.045), Vector2(0.0195, 0.045), Vector2(0.0145, 0), Vector2(0, 0)]), Blocks.material("#dfeae8 r0.05 a0.35"), 18), at])
		_full.append(cylinder(0.0145, 0.024, at + Vector3(0, 0.0165, 0), ["#7fa890 r0.1 a0.85", "#b98a5a r0.1 a0.85", "#dfeae8 r0.05 a0.5"][i]))
	part(WhiteRoomMeshes.gather(parts), Vector3.ZERO)
	var words_on := words("FOR\nTHE GUEST", 0.008, Vector3(-0.045, 0.04, -0.021), Color("2a2622"), "typed")
	words_on.visibility_range_end = 3.0
	handle("Take the medicine", Vector3(0.18, 0.12, 0.16), Vector3(0, 0.05, 0), _drink)
	remember()
	live()


func _glass_at(number: int) -> Vector3:
	return Vector3(0.005 + 0.043 * number, 0, 0.012 + 0.012 * (number % 2))


func _drink(player: Player) -> void:
	if taken >= 3:
		Captions.say(self, "All three are empty. Somebody will be pleased.")
		return
	Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -18.0, 1.2)
	Captions.say(self, LINES[taken])
	taken += 1
	_show()


func _show() -> void:
	for i: int in 3:
		_full[i].visible = i >= taken


func _grow_old(_age: int, instant: bool) -> void:
	if not instant:
		taken = 0
	_show()


func capture() -> Variant:
	return taken


func restore(state: Variant) -> void:
	taken = int(state)
	_show()
