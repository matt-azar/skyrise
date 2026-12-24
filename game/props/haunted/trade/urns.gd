extends HauntedProp
## Five urns whose lids lift, and a cupboard of the smaller sizes below.

const SHAPES: Array[Array] = [
	[[0.05, 0], [0.055, 0.015], [0.03, 0.04], [0.09, 0.14], [0.095, 0.2], [0.06, 0.27], [0.065, 0.285]],
	[[0.07, 0], [0.075, 0.02], [0.1, 0.1], [0.1, 0.18], [0.05, 0.24], [0.06, 0.26]],
	[[0.085, 0], [0.09, 0.01], [0.09, 0.2], [0.085, 0.21]],
	[[0.045, 0], [0.05, 0.02], [0.02, 0.06], [0.08, 0.16], [0.085, 0.26], [0.055, 0.3], [0.06, 0.315]],
	[[0.06, 0], [0.065, 0.02], [0.04, 0.05], [0.1, 0.12], [0.1, 0.2], [0.07, 0.25], [0.075, 0.262]]]
const PAINTS: Array[String] = ["haunted_silver", "#20344a r0.15", "#c9bd9c r0.35", "haunted_brass", "#3a1c2a r0.12"]
const PLACES: Array[Vector3] = [Vector3(-0.45, 1.39, -0.02), Vector3(0.08, 1.39, -0.02), Vector3(0.5, 1.39, -0.02), Vector3(-0.28, 1.87, -0.02), Vector3(0.32, 1.87, -0.02)]

var _doors: Array[Node3D] = []
var _open: Array[bool] = [false, false]
var _biscuits := 5


func _ready() -> void:
	remember()
	var facts: Array = HauntedService.data().urns
	for i: int in SHAPES.size():
		var outline: Array[Vector2] = [Vector2(0, 0)]
		for point: Array in SHAPES[i]:
			outline.append(Vector2(point[0], point[1]))
		var top := outline[-1]
		outline.append(Vector2(top.x - 0.012, top.y))
		outline.append(Vector2(0, top.y - 0.05))
		lathe(outline, PLACES[i], PAINTS[i])
		var lid := pivot(PLACES[i] + Vector3(0, top.y, 0))
		lathe([Vector2(top.x + 0.004, 0), Vector2(top.x + 0.004, 0.008), Vector2(top.x * 0.6, 0.03), Vector2(0.01, 0.04), Vector2(0.008, 0.05), Vector2(0.018, 0.062), Vector2(0.012, 0.08), Vector2(0, 0.084)], Vector3.ZERO, PAINTS[i], lid)
		box(Vector3(0.14, 0.032, 0.003), PLACES[i] + Vector3(0, -0.018, 0.126), "haunted_brass")
		words(facts[i][0], 0.02, PLACES[i] + Vector3(0, -0.018, 0.129), Color("1c1408"), "serif")
		handle("Lift the lid", Vector3(0.22, top.y + 0.1, 0.2), PLACES[i] + Vector3(0, top.y / 2.0 + 0.04, 0.02), func(by: Player) -> void: _lift(i, lid, by))
	for side: int in 2:
		var way := -1.0 if side == 0 else 1.0
		var door := pivot(Vector3(way * 0.71, 0.45, 0.2))
		rounded(Vector3(0.7, 0.66, 0.024), 0.006, Vector3(-way * 0.355, 0, 0), "haunted_wood", door)
		rounded(Vector3(0.52, 0.48, 0.03), 0.01, Vector3(-way * 0.355, 0, 0.004), "haunted_wood", door)
		ball(0.017, Vector3(-way * 0.66, 0, 0.032), "haunted_brass", door)
		HauntedJoin.merge(door)
		handle("Open the cupboard", Vector3(0.7, 0.66, 0.06), Vector3(-way * 0.355, 0, 0), func(_by: Player) -> void: _swing(side, not _open[side]), door)
		_doors.append(door)
		for k: int in 3: # The smaller sizes, for pets.
			var at := Vector3(way * (0.16 + k * 0.2), 0.12, 0.02)
			lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.03, 0.02), Vector2(0.06, 0.07), Vector2(0.04, 0.12), Vector2(0.045, 0.13), Vector2(0.01, 0.15), Vector2(0.012, 0.165), Vector2(0, 0.17)], at, PAINTS[(k + side * 2) % 5])
	words("CATS AND DOGS", 0.034, Vector3(-0.36, 0.42, -0.16), Color("c9a45c"), "deco")
	words("CANARIES", 0.034, Vector3(0.36, 0.42, -0.16), Color("c9a45c"), "deco")


func _lift(i: int, lid: Node3D, by: Player) -> void:
	var text: String = HauntedService.data().urns[i][1]
	if i == 2:
		if _biscuits > 0 and Hands.of(by).item == null:
			_biscuits -= 1
			Hands.of(by).take(_biscuit())
		elif _biscuits <= 0:
			text = "Crumbs."
	sound("hotel_china", PLACES[i], -14.0, 0.8)
	Captions.say(self, text)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	var home := PLACES[i].y + float((SHAPES[i][-1] as Array)[1])
	tween.tween_property(lid, ^"position:y", home + 0.09, 0.4)
	tween.parallel().tween_property(lid, ^"rotation:x", 0.35, 0.4)
	tween.tween_interval(1.8)
	tween.tween_property(lid, ^"position:y", home, 0.4)
	tween.parallel().tween_property(lid, ^"rotation:x", 0.0, 0.4)


func _biscuit() -> Held:
	var held := Held.new(&"biscuit", "Biscuit", Vector3(0.07, 0.015, 0.07))
	Blocks.add_mesh(held, "Biscuit", HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.035, 0.006), Vector2(0.03, 0.012), Vector2(0, 0.013)]), Blocks.material("#b98a4e r0.95")), Vector3.ZERO)
	held.verb = "Eat"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0, 0)), Vector3(0.18, -0.24, -0.45))
	held.on_use = func(player: Player) -> void:
		Sounds.play(player, "crunch", Vector3(0, 1.5, 0), -10.0)
		Captions.say(player, "A ginger biscuit, very stale.")
		Hands.of(player).discard()
	return held


func _swing(side: int, now: bool, heard := true) -> void:
	_open[side] = now
	var turn := (-1.0 if side == 0 else 1.0) * (1.8 if now else 0.0)
	if not heard:
		_doors[side].rotation.y = turn
		return
	sound("cupboard_open" if now else "cupboard_close", Vector3(0, 0.45, 0.2), -10.0)
	create_tween().tween_property(_doors[side], ^"rotation:y", turn, 0.5).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return [_open[0], _open[1], _biscuits]


func restore(state: Variant) -> void:
	_swing(0, state[0], false)
	_swing(1, state[1], false)
	_biscuits = int(state[2])
