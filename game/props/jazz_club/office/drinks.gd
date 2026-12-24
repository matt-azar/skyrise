class_name LullOfficeDrinks
extends Prop
## A tray with rye, ginger ale and water, some glasses, and a plant that has done well out of it.

const BOTTLES: Array[Array] = [["Rye", "#8a4a16 r0.05 a0.82", "OLD PATIENCE", Vector3(-0.33, 0.866, 0.17)], ["Ginger ale", "#d8b45a r0.05 a0.7", "TAMSIN'S GINGER", Vector3(-0.22, 0.866, 0.14)], ["Water", "#c8d8dc r0.05 a0.45", "", Vector3(-0.1, 0.866, 0.16)]]

var watered := 0

var _plant: Node3D
var _bottles: Array[Node3D] = []


func _ready() -> void:
	remember()
	for i: int in 3:
		var bottle := pivot(BOTTLES[i][3])
		var glass := Blocks.material(String(BOTTLES[i][1]))
		if i < 2:
			part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.038, 0.006), Vector2(0.038, 0.13), Vector2(0.03, 0.155), Vector2(0.0135, 0.18), Vector2(0.0125, 0.225), Vector2(0.0155, 0.227), Vector2(0.0155, 0.236), Vector2(0, 0.236)]), glass, 20), Vector3.ZERO, bottle)
			cylinder(0.013, 0.02, Vector3(0, 0.246, 0), "#a87a4c r0.95" if i == 0 else "#c9c8c4 r0.25 m1", bottle)
			part(Shapes.lathe(PackedVector2Array([Vector2(0.0386, 0.03), Vector2(0.0386, 0.11)]), Blocks.material("#efe0bc r0.8" if i == 0 else "#28443c r0.7"), 20), Vector3.ZERO, bottle)
			words(BOTTLES[i][2], 0.0088, Vector3(0, 0.072, 0.0392), Color("5a1f1c" if i == 0 else "ece2c6"), "deco", bottle).visibility_range_end = 2.5
		else:
			part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.003), Vector2(0.05, 0.003), Vector2(0.056, 0.05), Vector2(0.045, 0.12), Vector2(0.034, 0.15), Vector2(0.044, 0.19)]), glass, 22), Vector3.ZERO, bottle)
			part(Shapes.lathe(PackedVector2Array([Vector2(0.052, 0.045), Vector2(0.047, 0.1), Vector2(0, 0.1)]), Blocks.material("#b8ccd2 r0.04 a0.35"), 20), Vector3.ZERO, bottle)
			tube([Vector3(0.044, 0.17, 0), Vector3(0.085, 0.15, 0), Vector3(0.08, 0.07, 0), Vector3(0.054, 0.05, 0)], 0.006, "#c8d8dc r0.05 a0.6", bottle)
		_bottles.append(bottle)
		handle("Pour some %s" % String(BOTTLES[i][0]).to_lower(), Vector3(0.1, 0.26, 0.12), (BOTTLES[i][3] as Vector3) + Vector3(0, 0.12, 0), func(by: Player) -> void: pour(i, by))
	for i: int in 4:
		part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.004), Vector2(0.026, 0.004), Vector2(0.031, 0.078), Vector2(0.033, 0.078), Vector2(0.029, 0.0), Vector2(0, 0)]), Blocks.material("#d8e4e2 r0.04 a0.35"), 16), Vector3(-0.36 + i * 0.072, 0.866, 0.29 - 0.008 * (i % 2)))
	_plant = pivot(Vector3(0.38, 0.85, 0.12))
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.068, 0.09), Vector2(0.074, 0.092), Vector2(0.074, 0.108), Vector2(0.062, 0.108), Vector2(0.06, 0.09), Vector2(0, 0.09)], Vector3.ZERO, "#a8583a r0.85", _plant)
	var leaves: Array = []
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i: int in 16:
		var angle := i * 2.4
		var lean := dice.randf_range(0.25, 0.95)
		var long := dice.randf_range(0.14, 0.24)
		var path := PackedVector3Array()
		for k: int in 6:
			var t := k / 5.0
			path.append(Vector3(cos(angle) * lean * long * t, 0.09 + long * (t - lean * 0.55 * t * t), sin(angle) * lean * long * t))
		leaves.append([_leaf(path, 0.011), Transform3D.IDENTITY])
	part(LullAlley.joined(leaves), Vector3.ZERO, _plant)
	handle("Look at the plant", Vector3(0.2, 0.3, 0.2), Vector3(0.38, 1.0, 0.12), _on_plant)


static func _leaf(path: PackedVector3Array, wide: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green := (Blocks.material("#4a6a34 r0.5") as StandardMaterial3D)
	tool.set_material(green)
	for face: int in 2:
		for i: int in path.size() - 1:
			var along := (path[i + 1] - path[i]).normalized()
			var side := along.cross(Vector3.UP).normalized()
			var a := side * wide * sin(PI * (0.12 + 0.88 * i / (path.size() - 1.0)))
			var c := side * wide * sin(PI * (0.12 + 0.88 * (i + 1) / (path.size() - 1.0)))
			var corners: Array[Vector3] = [path[i] - a, path[i] + a, path[i + 1] + c, path[i] - a, path[i + 1] + c, path[i + 1] - c]
			if face == 1:
				corners.reverse()
			for corner: Vector3 in corners:
				tool.set_normal(side.cross(along).normalized() * (1.0 if face == 1 else -1.0))
				tool.add_vertex(corner)
	return tool.commit()


func pour(which: int, player: Player) -> void:
	var bottle := _bottles[which]
	sound("freight_pour", bottle.position, -12.0, 1.35)
	var tip := create_tween().set_trans(Tween.TRANS_SINE)
	tip.tween_property(bottle, ^"rotation:x", 0.7, 0.3)
	tip.parallel().tween_property(bottle, ^"position:y", 0.95, 0.3)
	tip.tween_interval(0.6)
	tip.tween_property(bottle, ^"rotation:x", 0.0, 0.3)
	tip.parallel().tween_property(bottle, ^"position:y", 0.866, 0.3)
	var glass := Held.new([&"jazz_rye", &"jazz_ginger", &"jazz_water"][which], "Glass of " + String(BOTTLES[which][0]).to_lower(), Vector3(0.07, 0.09, 0.07))
	Blocks.add_mesh(glass, "Glass", Shapes.lathe(PackedVector2Array([Vector2(0, 0.004), Vector2(0.026, 0.004), Vector2(0.031, 0.078), Vector2(0.033, 0.078), Vector2(0.029, 0.0), Vector2(0, 0)]), Blocks.material("#d8e4e2 r0.04 a0.35"), 18), Vector3(0, -0.04, 0))
	Blocks.add_mesh(glass, "Drink", Shapes.lathe(PackedVector2Array([Vector2(0, 0.006), Vector2(0.025, 0.006), Vector2(0.0275, 0.042), Vector2(0, 0.042)]), Blocks.material(String(BOTTLES[which][1])), 18), Vector3(0, -0.04, 0))
	glass.verb = "Drink"
	glass.on_use = func(by: Player) -> void:
		Sounds.play(by, "hotel_clink", Vector3.ZERO, -14.0, 0.8)
		Captions.say(by, ["It tastes like the end of a good night.", "Sharp, sweet, and slightly flat. Like the piano.", "The plant looks at you."][which], 3.5)
		Hands.of(by).discard()
	Hands.of(player).take(glass)


func _on_plant(player: Player) -> void:
	if Hands.has(self, "jazz_water") or Hands.has(self, "jazz_rye") or Hands.has(self, "jazz_ginger"):
		Hands.of(player).discard()
		watered += 1
		sound("freight_pour", _plant.position, -16.0, 1.6)
		_grow(false)
		Captions.say(self, "It takes it like a professional.")
	else:
		Captions.say(self, "A spider plant. The tag on the tray says the water is for it. So was some of the rye.", 4.0)


func _grow(instant: bool) -> void:
	var to := Vector3.ONE * (1.0 + 0.05 * mini(watered, 6))
	if instant:
		_plant.scale = to
	else:
		create_tween().tween_property(_plant, ^"scale", to, 1.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func capture() -> Variant:
	return watered


func restore(state: Variant) -> void:
	watered = int(state)
	_grow(true)
