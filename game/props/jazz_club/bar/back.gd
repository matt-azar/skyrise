class_name LullBarBack
extends Prop
## The back bar: three bays of glass shelves lit from below, over cupboards and drawers. When the warning comes the
## shelves tip, and every bottle goes down the chute behind the mirror. In the dark the whole of it becomes the back of
## a soda fountain, with syrups, sundae dishes and a shelf of improving books.

const BAYS: Array[float] = [-1.7, 0.0, 1.7]
const WIDE := 1.56
const SHELVES: Array[float] = [1.44, 1.80, 2.16]
const DEEP: Array[float] = [0.30, 0.25, 0.20]
const BACK := 0.05 # Where the mirror stands.
const SIGN := Vector3(0, 3.02, 0.2)
const TIP_SECONDS := 1.9
const COPPER := "#c77a55 r0.3 m0.9"
const NICKEL := "#c9c8c4 r0.25 m1"

var tipped := 0.0

var _club: Node3D
var _fountain: Node3D
var _board: Node3D
var _slabs: Array[Node3D] = []
var _mirrors: Array[Node3D] = []
var _bottles: Array[Dictionary] = [] # many, homes, shelves
var _leaves: Array[Dictionary] = []
var _tween: Tween


func _ready() -> void:
	remember()
	_club = pivot(Vector3.ZERO)
	_fountain = pivot(Vector3.ZERO)
	_build_shelves()
	await FloorManager.breathe(self)
	_stock()
	await FloorManager.breathe(self)
	_build_fountain()
	await FloorManager.breathe(self)
	_build_sign()
	_build_cupboards()
	Blocks.light_from_probes(self)
	_change(false)
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(_raid)
		club.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"raid_warning":
				tip())
		if club.hiding:
			_change(true)


# --- The bottles


func _build_shelves() -> void:
	for bay: int in 3:
		for row: int in 3:
			var slab := pivot(Vector3(BAYS[bay], SHELVES[row], BACK), _club)
			rounded(Vector3(WIDE - 0.02, 0.014, DEEP[row]), 0.003, Vector3(0, -0.007, DEEP[row] / 2.0), "#cfe6e2 r0.08 a0.45", slab)
			box(Vector3(WIDE - 0.06, 0.003, DEEP[row] - 0.03), Vector3(0, -0.017, DEEP[row] / 2.0), "#ffc890 g1.3", slab)
			box(Vector3(WIDE - 0.01, 0.022, 0.008), Vector3(0, -0.01, DEEP[row] + 0.002), COPPER, slab)
			_slabs.append(slab)
			var strip := pivot(Vector3(BAYS[bay], SHELVES[row] + 0.17, BACK - 0.012), _club)
			box(Vector3(WIDE, 0.355, 0.004), Vector3.ZERO, "#59606c r0.05 m0.95", strip)
			_mirrors.append(strip)
	for i: int in 3: # The dark behind, where the chute is.
		box(Vector3(WIDE, 1.1, 0.004), Vector3(BAYS[i], 1.98, BACK - 0.022), "#050506 r1", _club)


## Sixty-odd bottles, one draw for each shape.
func _stock() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 147
	var by_shape: Dictionary[String, Array] = {}
	var next := 0
	for bay: int in 3:
		for row: int in 3:
			var x := -WIDE / 2.0 + 0.07
			while x < WIDE / 2.0 - 0.05:
				if bay == 1 and row == 2 and absf(x) < 0.1: # Gus Lull's own bottle stands alone.
					x += 0.1
					continue
				var kind: Array = LullBarStock.BACK[next % LullBarStock.BACK.size()]
				next += 1
				for twin: int in (2 if random.randf() < 0.22 else 1):
					if x > WIDE / 2.0 - 0.05:
						break
					var at := Vector3(BAYS[bay] + x, SHELVES[row], BACK + DEEP[row] * random.randf_range(0.45, 0.62))
					by_shape.get_or_add(kind[0], []).append([at, bay * 3 + row, Color(String(kind[1])), Color(kind[2], random.randf_range(0.3, 0.95), 0.8, random.randf_range(-0.22, 0.22))])
					x += random.randf_range(0.098, 0.128)
	by_shape.get_or_add("decanter", []).append([Vector3(BAYS[1], SHELVES[2], BACK + 0.11), 5, Color("5a2410"), Color(35, 0.6, 1.0, 0.0)])
	for shape: String in by_shape:
		var spots: Array = by_shape[shape]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.use_custom_data = true
		many.mesh = LullBarStock.mesh(shape)
		many.instance_count = spots.size()
		var homes: Array[Vector3] = []
		var shelves: Array[int] = []
		for i: int in spots.size():
			homes.append(spots[i][0])
			shelves.append(spots[i][1])
			many.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i][0]))
			many.set_instance_color(i, (spots[i][2] as Color).srgb_to_linear())
			many.set_instance_custom_data(i, spots[i][3])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = LullBarStock.paint(shape, true)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		_club.add_child(node)
		_bottles.append({"many": many, "homes": homes, "shelves": shelves})
	_set_handle_on_reserve()


func _set_handle_on_reserve() -> void:
	var look := handle("Look at the private stock", Vector3(0.12, 0.28, 0.12), Vector3(BAYS[1], SHELVES[2] + 0.13, BACK + 0.12), func(_player: Player) -> void:
		sound("bowling_bar_clink", Vector3(0, 2.2, 0.2), -16.0, 0.7)
		Captions.say(self, "A pencil line marks the level. Below it, another. Then another."), _club)
	look.name = "Reserve"


func count_bottles() -> int:
	var sum := 0
	for shape: Dictionary in _bottles:
		sum += (shape.homes as Array).size()
	return sum


## The shelves go over one after another, and the bottles slide off them into the dark.
func tip() -> void:
	if _tween != null:
		_tween.kill()
	sound("jazz_bar_crash", Vector3(0, 1.8, 0.1), 0.0)
	_tween = create_tween()
	_tween.tween_method(_pose, 0.0, 1.0, TIP_SECONDS)


func _pose(amount: float) -> void:
	tipped = amount
	for i: int in _slabs.size():
		var part_done := _done(i, amount)
		_slabs[i].rotation.x = -1.05 * minf(part_done * 2.2, 1.0)
		_mirrors[i].visible = part_done <= 0.02
	for shape: Dictionary in _bottles:
		var many := shape.many as MultiMesh
		for i: int in many.instance_count:
			var shelf: int = shape.shelves[i]
			var part_done := _done(shelf, amount)
			var home: Vector3 = shape.homes[i]
			if part_done <= 0.0:
				many.set_instance_transform(i, Transform3D(Basis.IDENTITY, home))
				continue
			var edge := Vector3(home.x, SHELVES[shelf % 3], BACK)
			var turn := Basis(Vector3.RIGHT, -1.05 * minf(part_done * 2.2, 1.0))
			var slid := maxf(part_done - 0.18, 0.0)
			var at := edge + turn * (home - edge + Vector3(0, 0, -1.6 * slid * slid * 4.0))
			at.y -= maxf(part_done - 0.45, 0.0) * 3.0
			if at.z < BACK - 0.3 or part_done >= 1.0:
				at.y -= 50.0 # Gone down the chute.
			many.set_instance_transform(i, Transform3D(turn, at))


## How far along one shelf is, when all of them are `amount` of the way.
func _done(shelf: int, amount: float) -> float:
	return clampf((amount - shelf * 0.045) / 0.6, 0.0, 1.0)


func _raid(hiding: bool) -> void:
	if _tween != null:
		_tween.kill()
	_change(hiding)
	var club := Lull.of(self)
	if club != null and club._throwing:
		if not hiding:
			sound("jazz_bar_shelves_up", Vector3(0, 1.8, 0.1), -4.0)
		_board.rotation.x = PI * (0.86 if hiding else 0.14)
		_tween = create_tween()
		_tween.tween_interval(Lull.DARK + 0.1)
		_tween.tween_property(_board, "rotation:x", PI if hiding else 0.0, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _change(hiding: bool) -> void:
	_pose(1.0 if hiding else 0.0)
	_club.visible = not hiding
	_fountain.visible = hiding
	_board.rotation.x = PI if hiding else 0.0
	for each: Interactable in _club.find_children("*", "Interactable", true, false) as Array[Node]:
		each.collision_layer = 0 if hiding else Interactable.LAYER
	for each: Interactable in _fountain.find_children("*", "Interactable", true, false) as Array[Node]:
		each.collision_layer = Interactable.LAYER if hiding else 0


# --- The soda fountain


func _build_fountain() -> void:
	var still := pivot(Vector3.ZERO, _fountain)
	for bay: int in 3:
		var x := BAYS[bay]
		box(Vector3(WIDE, 1.12, 0.01), Vector3(x, 1.98, BACK - 0.008), "#efe4cc r0.35", still)
		for i: int in 9:
			box(Vector3(0.07, 1.12, 0.004), Vector3(x + (i - 4) * 0.17, 1.98, BACK), "#e9a08c r0.4", still)
		for y: float in [1.44, 1.92]:
			rounded(Vector3(WIDE - 0.02, 0.022, 0.27), 0.005, Vector3(x, y - 0.011, BACK + 0.135), "#f4efe2 r0.2", still)
			box(Vector3(WIDE - 0.01, 0.026, 0.008), Vector3(x, y - 0.012, BACK + 0.273), NICKEL, still)
			box(Vector3(WIDE - 0.1, 0.004, 0.03), Vector3(x, y - 0.025, BACK + 0.24), "#ffe2b8 g1.1", still)
	# A cake under glass, a teapot and its cups.
	lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.075, 0.006), Vector2(0.014, 0.02), Vector2(0.014, 0.07), Vector2(0.13, 0.082), Vector2(0.13, 0.09), Vector2(0, 0.09)], Vector3(0, 1.44, 0.2), "#f4efe2 r0.2", still)
	lathe([Vector2(0, 0), Vector2(0.095, 0), Vector2(0.097, 0.03), Vector2(0.094, 0.034), Vector2(0.097, 0.038), Vector2(0.095, 0.075), Vector2(0.085, 0.082), Vector2(0, 0.083)], Vector3(0, 1.532, 0.2), "#e9a7a4 r0.6", still)
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.075, 0.03), Vector2(0.08, 0.065), Vector2(0.06, 0.1), Vector2(0.03, 0.112), Vector2(0.012, 0.118), Vector2(0.014, 0.13), Vector2(0, 0.136)], Vector3(-0.42, 1.44, 0.18), "#dbe6ea r0.2", still)
	tube([Vector3(-0.35, 1.48, 0.18), Vector3(-0.31, 1.5, 0.18), Vector3(-0.285, 1.545, 0.18)], 0.011, "#dbe6ea r0.2", still)
	tube([Vector3(-0.49, 1.54, 0.18), Vector3(-0.54, 1.53, 0.18), Vector3(-0.54, 1.49, 0.18), Vector3(-0.49, 1.47, 0.18)], 0.007, "#dbe6ea r0.2", still)
	for i: int in 4:
		var at := Vector3(0.26 + (i % 2) * 0.13, 1.44, 0.13 + (i / 2) * 0.11)
		lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.052, 0.01), Vector2(0.05, 0.012), Vector2(0, 0.006)], at, "#dbe6ea r0.2", still)
		lathe([Vector2(0, 0.008), Vector2(0.018, 0.008), Vector2(0.034, 0.03), Vector2(0.036, 0.052), Vector2(0.034, 0.052), Vector2(0.03, 0.03), Vector2(0, 0.014)], at, "#dbe6ea r0.2", still)
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.048, 0.005), Vector2(0.048, 0.02), Vector2(0, 0.02)], Vector3(0.58, 1.44, 0.17), NICKEL, still)
	for i: int in 26: # Straws.
		cylinder(0.003, 0.21, Vector3(0.58 + cos(i * 2.4) * 0.034 * sqrt(i / 26.0), 1.565, 0.17 + sin(i * 2.4) * 0.034 * sqrt(i / 26.0)), "#f6f0e0 r0.8" if i % 3 else "#dd7a62 r0.8", still)
	BarMesh.merge(still)
	var dome := part(Shapes.lathe(PackedVector2Array([Vector2(0.118, 0), Vector2(0.12, 0.08), Vector2(0.1, 0.13), Vector2(0.05, 0.155), Vector2(0.012, 0.16), Vector2(0.018, 0.175), Vector2(0, 0.185)]), null, 28), Vector3(0, 1.53, 0.2), _fountain)
	dome.material_override = BarGlass.clear_glass()
	var straws := part(Shapes.lathe(PackedVector2Array([Vector2(0.046, 0.02), Vector2(0.046, 0.23), Vector2(0.044, 0.23), Vector2(0.044, 0.022)]), null, 20), Vector3(0.58, 1.44, 0.17), _fountain)
	straws.material_override = BarGlass.clear_glass()
	_row_of_glasses("fountain", -1.7, 1.44, 13)
	_row_of_glasses("dish", 1.7, 1.44, 11)
	_row_of_syrups(-1.7)
	_row_of_books(0.0, 0)
	_row_of_books(1.7, 1)
	handle("Choose a book", Vector3(WIDE - 0.1, 0.3, 0.24), Vector3(0, 2.07, 0.19), func(_player: Player) -> void: _open_book(), _fountain)
	handle("Choose a book", Vector3(WIDE - 0.1, 0.3, 0.24), Vector3(1.7, 2.07, 0.19), func(_player: Player) -> void: _open_book(), _fountain)
	handle("Look at the cake", Vector3(0.28, 0.28, 0.26), Vector3(0, 1.57, 0.2), func(_player: Player) -> void:
		sound("bowling_bar_clink", Vector3(0, 1.6, 0.2), -14.0, 1.2)
		Captions.say(self, "Plaster, painted pink. It has survived nine raids."), _fountain)


func _many(mesh: Mesh, spots: Array[Transform3D], colors: Array[Color], looks: Array[Color], paint: Material) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = not colors.is_empty()
	many.use_custom_data = not looks.is_empty()
	many.mesh = mesh
	many.instance_count = spots.size()
	for i: int in spots.size():
		many.set_instance_transform(i, spots[i])
		if many.use_colors:
			many.set_instance_color(i, colors[i])
		if many.use_custom_data:
			many.set_instance_custom_data(i, looks[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_fountain.add_child(node)


func _row_of_glasses(kind: String, x: float, y: float, count: int) -> void:
	var spots: Array[Transform3D] = []
	for i: int in count * 2:
		spots.append(Transform3D(Basis.IDENTITY, Vector3(x + (i % count - (count - 1) / 2.0) * (WIDE - 0.1) / count, y, 0.12 + (i / count) * 0.12)))
	_many(Shapes.lathe(BarGlass.outline(kind, false), BarGlass.clear_glass(), 18), spots, [], [], BarGlass.clear_glass())


func _row_of_syrups(x: float) -> void:
	var spots: Array[Transform3D] = []
	var colors: Array[Color] = []
	var looks: Array[Color] = []
	for i: int in 13:
		var kind: Array = [["#a01028", 16], ["#dcc648", 22], ["#c8964a", 18], ["#341a0e", 17], ["#3c1c0c", 19]][i % 5]
		spots.append(Transform3D(Basis.IDENTITY, Vector3(x + (i - 6) * 0.114, 1.92, 0.19)))
		colors.append(Color(String(kind[0])).srgb_to_linear())
		looks.append(Color(kind[1], 0.6 + 0.3 * sin(i * 2.0), 0.5, 0.0))
	_many(LullBarStock.mesh("pump"), spots, colors, looks, LullBarStock.paint("pump", true))


func _row_of_books(x: float, order: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 9 + order
	var spots: Array[Transform3D] = []
	var colors: Array[Color] = []
	var at := x - WIDE / 2.0 + 0.05
	while at < x + WIDE / 2.0 - 0.06:
		var size := Vector3(random.randf_range(0.02, 0.045), random.randf_range(0.18, 0.25), 0.15)
		var lean := random.randf_range(0.1, 0.16) if random.randf() < 0.08 else 0.0
		at += lean * 0.16
		spots.append(Transform3D(Basis(Vector3.BACK, lean) * Basis.from_scale(size), Vector3(at + size.x / 2.0, 1.92 + size.y / 2.0, 0.17)))
		colors.append(Color(["#7a2a24", "#1f3a5a", "#33502f", "#b07a3a", "#ded2b4", "#54304e", "#8f4a2c", "#28363c"][random.randi_range(0, 7)]).srgb_to_linear())
		at += size.x + 0.0015
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.7
	_many(_book_mesh(), spots, colors, [], paint)


## A book a meter high and wide, to be made any size, with raised bands on its spine.
func _book_mesh() -> Mesh:
	var made := Node3D.new()
	add_child(made)
	box(Vector3.ONE, Vector3.ZERO, "#ffffff", made)
	for y: float in [-0.36, -0.28, 0.24, 0.36]:
		box(Vector3(1.04, 0.02, 1.02), Vector3(0, y, 0.0), "#ffffff", made)
	var mesh := BarMesh.merge(made).mesh
	made.queue_free()
	return mesh


var _book := 0


func _open_book() -> void:
	sound("page", Vector3(0, 2.1, 0.2), -8.0)
	Captions.say(self, ["\"A Girl's Guide to Ferns.\" Hollow. It holds a corkscrew.", "\"Sermons for the Drowsy.\" The pages are uncut.", "\"Etiquette at Sea.\" Someone has underlined one word: dance.",
			"\"Household Accounts, 1928.\" Every column adds up to fun.", "\"The Quiet Hour, and Other Hours.\" A very long book."][_book % 5])
	_book += 1


# --- The sign


func _build_sign() -> void:
	_board = pivot(SIGN)
	var plain := pivot(Vector3.ZERO, _board)
	rounded(Vector3(3.6, 0.4, 0.02), 0.006, Vector3(0, 0, 0.011), "#101119 r0.18", plain)
	rounded(Vector3(3.6, 0.4, 0.02), 0.006, Vector3(0, 0, -0.011), "#f1e7cf r0.4", plain)
	for side: float in [1.0, -1.0]:
		for y: float in [-0.19, 0.19]:
			box(Vector3(3.6, 0.014, 0.012), Vector3(0, y, side * 0.022), COPPER if side > 0.0 else "#dd7a62 r0.4", plain)
	BarMesh.merge(plain)
	words("T H E   L U L L", 0.27, Vector3(0, 0, 0.0235), Color("e79a74"), "deco", _board)
	var lines := pivot(Vector3.ZERO, _board)
	lines.rotation.x = PI
	words("Lull's Ladies' Reading Room", 0.2, Vector3(0, 0.055, 0.0235), Color("9a3f30"), "script", lines)
	words("&  SODA  FOUNTAIN", 0.1, Vector3(0, -0.11, 0.0235), Color("18203f"), "deco", lines)


# --- Cupboards and drawers


func _build_cupboards() -> void:
	for middle: float in [BAYS[0], BAYS[2]]:
		for side: float in [-1.0, 1.0]:
			_make_door(middle, side)
	for i: int in 3:
		_make_drawer(0.75 - i * 0.255)
	var still := pivot(Vector3.ZERO)
	for i: int in 6: # Spare siphons, and towels.
		lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.049, 0.05), Vector2(0.046, 0.15), Vector2(0.02, 0.212), Vector2(0.02, 0.25), Vector2(0, 0.268)], Vector3(-2.3 + i * 0.2, 0.12, 0.2), ["#3f8f94 r0.1", "#8fb0c0 r0.1"][i % 2], still)
	for i: int in 10:
		rounded(Vector3(0.3, 0.02, 0.24), 0.008, Vector3(1.4 + (i / 5) * 0.4, 0.51 + (i % 5) * 0.021, 0.2), "#e8e0d0 r0.95", still)
	rounded(Vector3(0.5, 0.24, 0.28), 0.01, Vector3(2.1, 0.24, 0.2), "#a87c4c r0.8", still)
	lathe([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.12, 0.2), Vector2(0.115, 0.2), Vector2(0.09, 0.01), Vector2(0, 0.01)], Vector3(1.35, 0.12, 0.2), COPPER, still)
	BarMesh.merge(still)
	words("FRAGILE\n(AGAIN)", 0.045, Vector3(2.1, 0.24, 0.341), Color("2c1a10"), "typed")


func _make_door(middle: float, side: float) -> void:
	var hinge := pivot(Vector3(middle + side * 0.79, 0.49, 0.45))
	var center := Vector3(-side * 0.394, 0, 0)
	var still := pivot(Vector3.ZERO, hinge)
	rounded(Vector3(0.782, 0.76, 0.02), 0.004, center, "jazz_wood_loose", still)
	for inset: float in [0.05, 0.075]: # A stepped copper line round the edge.
		for y: float in [-1.0, 1.0]:
			box(Vector3(0.782 - inset * 2.0, 0.006, 0.004), center + Vector3(0, y * (0.38 - inset), 0.011), COPPER, still)
		for x: float in [-1.0, 1.0]:
			box(Vector3(0.006, 0.76 - inset * 2.0, 0.004), center + Vector3(x * (0.391 - inset), 0, 0.011), COPPER, still)
	tube([center + Vector3(-side * 0.33, -0.08, 0.01), center + Vector3(-side * 0.33, -0.07, 0.034), center + Vector3(-side * 0.33, 0.07, 0.034), center + Vector3(-side * 0.33, 0.08, 0.01)], 0.007, COPPER, still)
	BarMesh.merge(still)
	var leaf := {"node": hinge, "open": false, "title": "the cupboard", "path": "rotation:y", "far": side * 1.5, "near": 0.0}
	leaf["handle"] = handle("", Vector3(0.77, 0.75, 0.05), center + Vector3(0, 0, 0.012), func(_player: Player) -> void: _move(leaf, not leaf.open), hinge)
	_leaves.append(leaf)
	_move(leaf, false, true)


func _make_drawer(y: float) -> void:
	var tray := pivot(Vector3(0, y, 0.45))
	var still := pivot(Vector3.ZERO, tray)
	rounded(Vector3(1.56, 0.235, 0.02), 0.004, Vector3.ZERO, "jazz_wood_loose", still)
	for line: float in [-0.085, 0.085]:
		box(Vector3(1.46, 0.006, 0.004), Vector3(0, line, 0.011), COPPER, still)
	for x: float in [-0.45, 0.45]:
		rounded(Vector3(0.16, 0.014, 0.022), 0.005, Vector3(x, 0.0, 0.02), COPPER, still)
	box(Vector3(1.5, 0.01, 0.36), Vector3(0, -0.09, -0.19), "maple", still)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, 0.13, 0.36), Vector3(side * 0.745, -0.03, -0.19), "maple", still)
	box(Vector3(1.5, 0.13, 0.01), Vector3(0, -0.03, -0.365), "maple", still)
	var leaf := {"node": tray, "open": false, "title": "the drawer", "path": "position:z", "far": 0.45 + 0.3, "near": 0.45}
	leaf["handle"] = handle("", Vector3(1.54, 0.23, 0.05), Vector3(0, 0, 0.015), func(_player: Player) -> void: _move(leaf, not leaf.open), tray)
	match _leaves.size():
		4:
			_leave_paper(leaf, "jazz_bar/sal", Vector3(-0.3, -0.08, -0.17), 0.18)
			for i: int in 3: # A corkscrew, a bar knife and a church key.
				rounded(Vector3(0.018, 0.012, 0.13), 0.004, Vector3(0.1 + i * 0.07, -0.079, -0.17), [COPPER, "#5a3420 r0.5", NICKEL][i], still).rotation.y = 0.2 * i
		5:
			_leave_paper(leaf, "jazz_bar/breakage", Vector3(0.25, -0.08, -0.18), -0.12)
			for i: int in 5:
				cylinder(0.046, 0.004, Vector3(-0.3, -0.08 + i * 0.0045, -0.17), "#efe2c6 r0.8" if i % 2 == 0 else "#18203f r0.8", still)
		6:
			for i: int in 6: # Candle ends and corks, kept because Gus counts them.
				cylinder(0.011, 0.05 + 0.012 * (i % 3), Vector3(-0.4 + i * 0.05, -0.055, -0.15 - 0.03 * (i % 2)), "#e9dfc4 r0.6", still)
			for i: int in 24:
				var cork := cylinder(0.011, 0.036, Vector3(0.15 + (i % 8) * 0.045, -0.074, -0.1 - (i / 8) * 0.06), "#b98a58 r0.9", still)
				cork.rotation = Vector3(PI / 2.0, i * 1.3, 0)
	BarMesh.merge(still)
	_leaves.append(leaf)
	_move(leaf, false, true)


func _leave_paper(leaf: Dictionary, text: String, at: Vector3, turn: float) -> void:
	var note := Document.new()
	note.text = text
	note.position = at
	note.rotation.y = turn
	note.enabled = false
	(leaf.node as Node3D).add_child(note)
	leaf["inside"] = note


func _move(leaf: Dictionary, now: bool, instant := false) -> void:
	leaf.open = now
	(leaf.handle as Interactable).prompt = ("Close " if now else "Open ") + String(leaf.title)
	if leaf.has("inside"):
		(leaf.inside as Interactable).enabled = now
	var node := leaf.node as Node3D
	if instant:
		node.set_indexed(NodePath(String(leaf.path)), leaf.far if now else leaf.near)
		return
	sound("door_open" if now else "door_close", node.position, -16.0, 1.5)
	create_tween().tween_property(node, NodePath(String(leaf.path)), leaf.far if now else leaf.near, 0.4).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return {"open": _leaves.map(func(leaf: Dictionary) -> bool: return leaf.open)}


func restore(state: Variant) -> void:
	var kept: Array = (state as Dictionary).get("open", [])
	for i: int in mini(_leaves.size(), kept.size()):
		_move(_leaves[i], bool(kept[i]), true)
