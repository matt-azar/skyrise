## A sole in brown butter, with half a lemon. It is eaten down to a very tidy skeleton.


static func draw(root: Node3D, data: Dictionary) -> void:
	var left := clampf(float(data.get("left", 1.0)), 0.0, 1.0)
	var done := float(data.get("done", 1.0))
	var gold := Color("e9dcc0").lerp(Color("cf9038"), smoothstep(0.15, 1.0, done)).lerp(Color("4a2812"), smoothstep(1.15, 2.0, done))
	_add(root, Shapes.lathe(PackedVector2Array([Vector2(0.095, 0), Vector2(0.09, 0.0015), Vector2(0, 0.002)]), Blocks.material("#b06d22 r0.08 a0.75"), 24, Vector2(1.0, 0.7)), Vector3(0, 0.012, 0))
	var skin := RestKitchen.wet(gold, 0.32)
	# The bones, which the fillets hide.
	_add(root, RestKitchen.bar([Vector3(-0.08, 0.021, 0), Vector3(0.085, 0.021, 0)], 0.0022, "#efe8d6 r0.5"), Vector3.ZERO)
	for i: int in 9:
		var wide := 0.036 * sin(PI * (i + 1.0) / 10.5)
		_add(root, RestKitchen.bar([Vector3(0, 0.02, -wide), Vector3(-0.008, 0.021, 0), Vector3(0, 0.02, wide)], 0.0011, "#efe8d6 r0.5", 4), Vector3(-0.062 + i * 0.016, 0, 0))
	# Three helpings, from the tail to the head.
	for k: int in ceili(left * 3.0 - 0.05):
		var from := -0.3 + 0.2 * k * 1.0
		_add(root, Shapes.prism(_slice(from + 0.004, from + 0.196), 0.013, skin), Vector3(0, 0.0205, 0)).rotation.x = -PI / 2.0
		var ridge := _add(root, Shapes.sphere(Vector3(0.056, 0.008, 0.05), skin, 12), Vector3((from + 0.1) * 0.33, 0.0265, 0))
		ridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Head and tail stay to the end.
	_add(root, Shapes.prism(PackedVector2Array([Vector2(-0.099, -0.024), Vector2(-0.099, 0.024), Vector2(-0.114, 0.012), Vector2(-0.119, -0.002), Vector2(-0.112, -0.016)]), 0.009, skin), Vector3(0, 0.0195, 0)).rotation.x = -PI / 2.0
	_add(root, RestKitchen.orb(Vector3(0.005, 0.003, 0.005), "#14120f r0.1", 7), Vector3(-0.106, 0.0245, 0.006))
	_add(root, Shapes.prism(PackedVector2Array([Vector2(0.086, -0.006), Vector2(0.112, -0.022), Vector2(0.108, 0.0), Vector2(0.112, 0.022), Vector2(0.086, 0.006)]), 0.004, skin), Vector3(0, 0.02, 0)).rotation.x = -PI / 2.0
	if data.get("parsley", true) and left > 0.0:
		for i: int in ceili(12 * left):
			_add(root, RestKitchen.orb(Vector3(0.007, 0.003, 0.005), "#3f7a2c r0.7", 6), Vector3(-0.085 + 0.015 * i, 0.0305, 0.012 * sin(i * 2.4))).rotation.y = i
	if data.get("lemon", true):
		_add(root, RestKitchen.turned([0, 0, 0.012, 0.003, 0.021, 0.013, 0.022, 0.022], "#e9cb35 r0.45", 16), Vector3(0.05, 0.012, 0.066))
		_add(root, RestKitchen.turned([0.022, 0.022, 0.0195, 0.0225, 0, 0.023], "#f7ea9c r0.25", 16), Vector3(0.05, 0.012, 0.066))


## Part of a leaf shape, between two places along it, which runs from -0.3 to 0.3.
static func _slice(from: float, to: float) -> PackedVector2Array:
	var above := PackedVector2Array()
	var below := PackedVector2Array()
	for i: int in 7:
		var x := lerpf(from, to, i / 6.0)
		var half := 0.05 * sqrt(maxf(1.0 - pow(x / 0.34, 2.0), 0.0))
		above.append(Vector2(x * 0.33, half))
		below.append(Vector2(x * 0.33, -half))
	below.reverse()
	above.append_array(below)
	return above


static func taste(data: Dictionary) -> String:
	var good := float(data.get("quality", 1.0))
	return "Butter, lemon, the sea. Nothing in the way." if good > 0.85 else "Very good sole. The butter arrived a moment before you did." if good > 0.55 else "The fish did its part."


static func _add(root: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	root.add_child(node)
	return node
