extends Prop
## A penny press. Drop in a coin, pick a picture and turn the crank three times.

const DESIGNS: Array[Array] = [["whale", "whale"], ["octopus", "octopus"], ["tower", "tower"], ["well", "Well"]]
const TURNS := 3.0 * TAU
const HUB := Vector3(0, 1.07, 0.185)
const COPPER := Color("c9764a")

var _station: PropStation
var _crank: Node3D
var _gears: Array[Node3D] = []
var _ring: Node3D
var _coin: Node3D
var _design := 0
var _turned := -1.0 # Radians, or -1 while there is no coin in.
var _last_tooth := 0
var _pressed: Dictionary[String, bool] = {}
var _board: StandardMaterial3D


func _ready() -> void:
	remember()
	_board = ShopPrint.paper(0.3, 0.5)
	var board := ShopKit.sheet(Vector2(0.46, 0.2), _board)
	board.position = Vector3(0, 1.46, 0.0265)
	add_child(board)
	_print_board()
	var front := ShopPrint.paper(0.12, 0.6)
	var panel := ShopKit.sheet(Vector2(0.37, 0.43), front)
	panel.position = Vector3(0, 0.43, 0.2255)
	add_child(panel)
	ShopPrint.onto(front, ShopPrint.page(Vector2(592, 688), Color("17403a"), func(on: Control) -> void:
		var gold := Color("d9b46a")
		on.draw_rect(Rect2(14, 14, 564, 660), gold, false, 4.0)
		ShopPrint.write(on, "PRESS YOUR\nOWN PENNY", Vector2(296, 34), 84, gold, "deco", true, 560)
		SeaPictures.draw(on, "whale", Rect2(96, 200, 400, 200), Color("efe0b8"))
		ShopPrint.write(on, "1  Picture\n2  Penny\n3  Three turns", Vector2(120, 420), 62, Color("efe0b8"), "sign", false, 440)), self)
	_ring = pivot(_place(0))
	part(Shapes.lathe(PackedVector2Array([Vector2(0.052, 0), Vector2(0.056, 0.004), Vector2(0.052, 0.008), Vector2(0.048, 0.004), Vector2(0.052, 0)]), Blocks.material("#ffd98a r0.3 g0.8"), 28, Vector2(1.0, 0.62)), Vector3.ZERO, _ring).rotation.x = PI / 2.0
	_add_gear(Vector3(0, 1.07, 0.16), 0.1, 20, 1.0)
	_add_gear(Vector3(0.128, 1.18, 0.16), 0.054, 11, -20.0 / 11.0)
	_add_gear(Vector3(-0.128, 1.18, 0.16), 0.054, 11, -20.0 / 11.0)
	for y: float in [1.0, 1.145]: # Two rollers.
		var roller := pivot(Vector3(0, y, 0.025))
		var mesh := ShopMesh.new()
		mesh.turned([Vector2(0, -0.08), Vector2(0.06, -0.08), Vector2(0.066, -0.074), Vector2(0.066, 0.074), Vector2(0.06, 0.08), Vector2(0, 0.08)], Vector3.ZERO, Color("a9a598"), 24, Vector3(PI / 2.0, 0, 0))
		mesh.block(Vector3(0.012, 0.11, 0.164), Vector3.ZERO, Color("8a867a"))
		part(mesh.commit(ShopMesh.finish(0.3, 1.0)), Vector3.ZERO, roller)
		roller.set_meta(&"ratio", 1.0 if y < 1.1 else -1.0)
		_gears.append(roller)
	_crank = pivot(HUB)
	var arm := ShopMesh.new()
	arm.turned([Vector2(0, -0.012), Vector2(0.03, -0.012), Vector2(0.03, 0.01), Vector2(0.018, 0.02), Vector2(0, 0.022)], Vector3.ZERO, Color("c8924a"), 18, Vector3(PI / 2.0, 0, 0))
	arm.limb([Vector3(0, 0, 0.006), Vector3(0, -0.08, 0.008), Vector3(0, -0.16, 0.01)], [Vector2(0.015, 0.006), Vector2(0.011, 0.006), Vector2(0.015, 0.007)] as Array[Vector2], Color("c8924a"), 8, Vector3.RIGHT)
	part(arm.commit(ShopMesh.finish(0.28, 1.0)), Vector3.ZERO, _crank)
	var grip := ShopMesh.new()
	grip.turned([Vector2(0.008, 0), Vector2(0.016, 0.01), Vector2(0.019, 0.05), Vector2(0.015, 0.085), Vector2(0, 0.09)], Vector3(0, -0.16, 0.014), Color("4a2415"), 14, Vector3(PI / 2.0, 0, 0))
	part(grip.commit(ShopMesh.finish(0.35)), Vector3.ZERO, _crank)
	var dish := ShopMesh.new()
	for i: int in 9:
		dish.turned([Vector2(0, 0), Vector2(0.0095, 0), Vector2(0.0095, 0.0016), Vector2(0, 0.0016)], Vector3(0.13 + 0.045 * sin(i * 2.4), 0.833 + 0.0008 * i, 0.2 + 0.035 * cos(i * 2.4)), COPPER, 14, Vector3(0.06 * sin(i), 0, 0.06))
	part(dish.commit(ShopMesh.finish(0.35, 1.0)), Vector3.ZERO)
	_coin = pivot(Vector3(0, 1.32, 0.06))
	cylinder(0.0095, 0.0016, Vector3.ZERO, "#c9764a r0.35 m1", _coin).rotation.x = PI / 2.0
	_coin.hide()
	_station = station("Press a penny", "", Vector3(0.6, 0.8, 0.44), Vector3(0, 1.2, 0.06), Vector3(0, 1.33, 0.8), Vector3(0, 1.2, 0.0))
	_station.wants_mouse = false
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void: _coin.hide())
	_station.pressed.connect(_on_pressed)


static func _place(design: int) -> Vector3:
	return Vector3((design - 1.5) * 0.112, 1.45, 0.03)


func _add_gear(at: Vector3, radius: float, teeth: int, ratio: float) -> void:
	var outline := PackedVector2Array()
	for i: int in teeth:
		for step: Array in [[0.0, 0.92], [0.18, 1.06], [0.42, 1.06], [0.6, 0.92]]:
			outline.append(Vector2.from_angle(TAU * (i + float(step[0])) / teeth) * radius * float(step[1]))
	var mesh := ShopMesh.new()
	mesh.cut(outline, 0.016, Transform3D.IDENTITY, Color("b8823e"))
	mesh.turned([Vector2(radius * 0.72, 0.0082), Vector2(radius * 0.66, 0.012), Vector2(radius * 0.6, 0.0082)], Vector3.ZERO, Color("d9a45a"), 24, Vector3(PI / 2.0, 0, 0))
	for i: int in 5:
		mesh.ball(Vector3(radius * 0.26, radius * 0.26, 0.004), Vector3(cos(TAU * i / 5.0), sin(TAU * i / 5.0), 0) * radius * 0.42 + Vector3(0, 0, 0.0085), Color("3a2614"), Vector3.ZERO, 8)
	var gear := pivot(at)
	gear.set_meta(&"ratio", ratio)
	part(mesh.commit(ShopMesh.finish(0.32, 0.9)), Vector3.ZERO, gear)
	_gears.append(gear)


func _begin() -> void:
	_turned = -1.0
	_turn_parts(0.0)
	_explain()


func _explain() -> void:
	if _turned < 0.0:
		_station.say_hint("[A] [D]  Picture: %s      [Space]  Drop in a penny" % DESIGNS[_design][1])
	else:
		_station.say_hint("[D] or the mouse  Turn the crank      %d of 3" % floori(maxf(_turned, 0.0) / TAU))


func _on_pressed(event: InputEvent) -> void:
	if _turned >= 0.0:
		if event is InputEventMouseMotion:
			# Pushing along the way the handle is going moves it.
			var hand := Vector2(sin(_crank.rotation.z), -cos(_crank.rotation.z))
			var way := Vector2(hand.y, hand.x)
			var push := (event as InputEventMouseMotion).screen_relative
			_turn_by(clampf(Vector2(push.x, -push.y).dot(Vector2(way.x, -way.y)) * 0.006, -0.3, 0.3))
		return
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0:
		_design = posmod(_design + step, DESIGNS.size())
		sound("click", _place(_design), -14.0, 1.3)
		create_tween().tween_property(_ring, "position", _place(_design), 0.12)
		_explain()
	elif event.is_action_pressed(&"fire") and _station._armed:
		_insert()


func _insert() -> void:
	_turned = 0.0
	_last_tooth = 0
	_coin.position = Vector3(0, 1.32, 0.06)
	_coin.show()
	sound("aquarium_token", _coin.position, -10.0)
	var fall := create_tween()
	fall.tween_property(_coin, "position:y", 1.075, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_explain()


func _process(delta: float) -> void:
	if _station.in_use() and _turned >= 0.0:
		var push := _station.stick().x
		if push != 0.0:
			_turn_by(push * delta * 4.2)


func _turn_by(amount: float) -> void:
	var before := floori(maxf(_turned, 0.0) / TAU)
	_turned = clampf(_turned + amount, 0.0, TURNS)
	_turn_parts(_turned)
	var tooth := floori(_turned / (TAU / 10.0))
	if tooth != _last_tooth:
		_last_tooth = tooth
		sound("aquarium_crank", HUB, -9.0, 0.95 + 0.08 * sin(tooth))
	if _turned > TAU * 0.7:
		_coin.hide()
	if _turned >= TURNS:
		_finish_penny()
	elif floori(_turned / TAU) != before:
		_explain()


func _turn_parts(angle: float) -> void:
	_crank.rotation.z = -angle
	for gear: Node3D in _gears:
		gear.rotation.z = -angle * float(gear.get_meta(&"ratio"))


func _finish_penny() -> void:
	var design := _design
	_turned = -1.0
	_pressed[DESIGNS[design][0]] = true
	_print_board()
	fact("aquarium_penny")
	sound("aquarium_token", Vector3(-0.15, 0.87, 0.2), -4.0)
	var player := _station.player
	_station.leave()
	var penny := Held.new(&"pressed_penny", "Pressed penny, %s" % DESIGNS[design][1], Vector3(0.06, 0.004, 0.03))
	var paper := StandardMaterial3D.new()
	paper.metallic = 0.75
	paper.roughness = 0.34
	paper.albedo_color = Color("d9875a")
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mesh := MeshInstance3D.new()
	mesh.mesh = _oval(paper)
	mesh.position.y = 0.002
	penny.add_child(mesh)
	penny.pose = Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.05, -0.075, -0.17))
	penny.verb = "Turn over"
	penny.on_use = func(by: Player) -> void:
		Captions.say(penny, "The back still has a face on it, stretched." if DESIGNS[design][0] != "well" else "The back is smooth. It was a penny when it went in.")
		Sounds.play(by.camera, "click", Vector3(0, -0.1, -0.2), -18.0, 1.6)
	Hands.of(player).take(penny)
	ShopPrint.onto(paper, ShopPrint.page(Vector2(512, 256), Color("ffffff"), func(on: Control) -> void: _draw_penny(on, design, Rect2(0, 0, 512, 256), Color("ffffff"), Color("6a3520"))), penny)


## A long thin oval with its picture across it.
static func _oval(material: Material) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var places := PackedVector2Array()
	for side: float in [1.0, -1.0]:
		for i: int in 40:
			var corners: Array[Vector2] = [Vector2.ZERO, Vector2.from_angle(TAU * i / 40.0), Vector2.from_angle(TAU * (i + 1) / 40.0)]
			if side < 0.0:
				corners.reverse()
			for corner: Vector2 in corners:
				points.append(Vector3(corner.x * 0.029, side * 0.0006 * (1.0 - corner.length()), corner.y * 0.0145))
				normals.append(Vector3(corner.x * 0.25, side, corner.y * 0.25).normalized())
				places.append(corner * 0.5 + Vector2.ONE * 0.5)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = places
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


static func _draw_penny(on: Control, design: int, box_at: Rect2, metal: Color, ink: Color) -> void:
	var edge := PackedVector2Array()
	var beads := PackedVector2Array()
	for i: int in 48:
		var way := Vector2.from_angle(TAU * i / 48.0)
		edge.append(box_at.get_center() + way * box_at.size / 2.0)
		beads.append(box_at.get_center() + way * box_at.size / 2.0 * Vector2(0.92, 0.88))
	on.draw_colored_polygon(edge, metal)
	for bead: Vector2 in beads:
		on.draw_circle(bead, box_at.size.y * 0.018, ink)
	var tall := box_at.size.y
	SeaPictures.draw(on, DESIGNS[design][0], Rect2(box_at.get_center() - Vector2(tall * 0.42, tall * 0.44), Vector2.ONE * tall * 0.78), ink)
	for side: float in [-1.0, 1.0]:
		ShopPrint.write(on, ["FULL", "FATHOM"][int(side > 0)], box_at.get_center() + Vector2(side * box_at.size.x * 0.32, -tall * 0.09), roundi(tall * 0.12), ink, "bold", true)


func _print_board() -> void:
	ShopPrint.onto(_board, ShopPrint.page(Vector2(920, 400), Color("17403a"), func(on: Control) -> void:
		for i: int in DESIGNS.size():
			var has := _pressed.has(DESIGNS[i][0])
			var at := Rect2(460 + (i - 1.5) * 224.0 - 88, 160, 176, 112)
			var edge := PackedVector2Array()
			for j: int in 40:
				edge.append(at.get_center() + Vector2.from_angle(TAU * j / 40.0) * at.size / 2.0)
			on.draw_colored_polygon(edge, Color("d9875a") if has else Color("a8a692"))
			SeaPictures.draw(on, DESIGNS[i][0], Rect2(at.get_center() - Vector2(46, 48), Vector2(92, 92)), Color("4a2415") if has else Color("3a4540"))
			ShopPrint.write(on, String(DESIGNS[i][1]).to_upper(), Vector2(at.get_center().x, 292), 32, Color("efe0b8"), "sign", true)
		ShopPrint.write(on, "SOUVENIR PENNIES", Vector2(460, 36), 64, Color("d9b46a"), "deco", true)), self)


func capture() -> Variant:
	return _pressed.keys()


func restore(state: Variant) -> void:
	for id: String in state as Array:
		_pressed[id] = true
	_print_board()
