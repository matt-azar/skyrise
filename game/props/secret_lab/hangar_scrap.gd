class_name LabHangarScrap
extends Prop
## A sheet of the Article's own metal in a clamp, with shears, a torch and a press to
## use on it. What is cut stays cut only as long as somebody looks at it.

const TOP := 0.92 # The bench
const HANG := 0.13 # The sheet over the bench
const SIZE := Vector2(0.56, 0.35)
const GRID := Vector2i(128, 80)
const TOOLS: Array[String] = ["Shears", "Torch", "Press"]
const PIECES := 4

var cuts := 0
var tool_now := 0
var is_hurt := false

var _station: PropStation
var _sheet: MeshInstance3D
var _paint: ShaderMaterial
var _picture: Image
var _texture: ImageTexture
var _pieces: Array[MeshInstance3D] = []
var _used := 0
var _at := Vector2(0.5, 0.5)
var _hands: Array[Node3D] = []
var _flame: MeshInstance3D
var _roar: AudioStreamPlayer3D
var _next := 0.0
var _acted := false
var _row := 0
var _hot := 0.0
var _mended := 0.0
var _counter: Array[MeshInstance3D] = []
var _foil: Held
var _foil_home: Node3D
var _foil_handle: Interactable


func _ready() -> void:
	remember()
	_picture = Image.create_empty(GRID.x, GRID.y, false, Image.FORMAT_RGBAF)
	_picture.fill(Color(1, 0, 0, 0.5))
	_texture = ImageTexture.create_from_image(_picture)
	_sheet = _make_sheet(_texture)
	_sheet.position = Vector3(0, TOP + HANG, 0.02)
	_paint = _sheet.mesh.surface_get_material(0) as ShaderMaterial
	await FloorManager.breathe(self)
	_make_tools()
	_make_counter()
	_make_foil()
	_roar = loop("loop_lab_hangar_torch", Vector3(0, TOP + 0.2, 0), -10.0, 14.0)
	_station = station("Work on the scrap", _hint(), Vector3(0.7, 0.3, 0.45), Vector3(0, TOP + 0.13, 0.05), Vector3(0, 1.58, 0.42), Vector3(0, TOP + HANG, 0.0))
	_station.field_of_view = 56.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: _hands[tool_now].show())
	_station.finished.connect(_on_finished)
	_place_tool()


func capture() -> Variant:
	return {"cuts": cuts}


func restore(state: Variant) -> void:
	cuts = int(state.get("cuts", 0))
	_count()


func _hint() -> String:
	return "[1] Shears  [2] Torch  [3] Press      [W] [A] [S] [D]  or mouse  Move      [Space]  Hold to use      [Esc]  Step back"


## How much of the sheet is gone, from 0 to 1.
func missing() -> float:
	var gone := 0
	for y: int in range(0, GRID.y, 2):
		for x: int in range(0, GRID.x, 2):
			if _picture.get_pixel(x, y).r < 0.5:
				gone += 1
	return gone * 4.0 / (GRID.x * GRID.y)


func pick(which: int) -> void:
	_let_go()
	_hands[tool_now].hide()
	tool_now = which
	_hands[tool_now].visible = _station.in_use()
	sound("plant_tick", Vector3(0, TOP, 0.1), -10.0)
	_place_tool()


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode >= KEY_1 and key.physical_keycode <= KEY_3:
		pick(key.physical_keycode - KEY_1)
	elif event is InputEventMouseMotion:
		move((event as InputEventMouseMotion).screen_relative * 0.0011 * Settings.mouse_sensitivity)


func move(by: Vector2) -> void:
	_at = (_at + by / SIZE).clamp(Vector2(0.02, 0.0), Vector2(1.0, 1.0))
	_place_tool()


func _on_finished() -> void:
	_let_go()
	_hands[tool_now].hide()
	if is_hurt:
		var lab := SecretLab.of(self)
		if lab != null:
			lab.when_unseen(self, Vector3(0, TOP + HANG, 0), mend)


## Whole again, as if nobody had ever touched it.
func mend() -> void:
	if not is_hurt or _station.in_use():
		return
	is_hurt = false
	_picture.fill(Color(1, 0, 0, 0.5))
	_texture.update(_picture)
	for piece: MeshInstance3D in _pieces:
		piece.hide()
	_used = 0
	_hot = 0.0
	_mended = 1.0
	_paint.set_shader_parameter(&"mended", 0.5)


func _process(delta: float) -> void:
	if not _station.in_use():
		if _mended > 0.0 and LabHangarKit.is_near(self, 5.0):
			var lab := SecretLab.of(self)
			if lab == null or lab.is_watched(to_global(Vector3(0, TOP + HANG, 0))):
				_mended = maxf(_mended - delta * 0.5, 0.0)
				_paint.set_shader_parameter(&"mended", _mended * _mended * 0.5)
		if _hot > 0.0:
			_cool(delta)
		return
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		move(stick * delta * 0.16)
	if _station.is_held():
		work(delta)
	elif _acted:
		_let_go()
	_cool(delta)


## Uses the tool in hand on the spot under it.
func work(delta: float) -> void:
	_acted = true
	is_hurt = true
	_next -= delta
	match tool_now:
		0:
			_stamp_round(0.0075, func(old: Color, near: float) -> Color:
				old.r = minf(old.r, 0.0 if near > 0.25 else 0.6)
				return old)
			if _next <= 0.0:
				_next = 0.34
				sound("lab_hangar_shear", Vector3(0, TOP, 0.1), -8.0, randf_range(0.92, 1.06))
			_hands[0].get_child(0).rotation.y = sin(_next * 18.0) * 0.25
		1:
			_stamp_round(0.036, func(old: Color, near: float) -> Color:
				old.g = minf(old.g + near * delta * 2.4, 1.0)
				old.b = maxf(old.b, minf(near * 1.6, 1.0) * old.g)
				if old.g > 0.92 and near > 0.72:
					old.r = maxf(old.r - delta * 6.0, 0.0)
				return old)
			_hot = 3.0
			_flame.show()
			_flame.scale = Vector3(1, randf_range(0.85, 1.15), 1)
			if not _roar.playing:
				_roar.play()
		2:
			_stamp_round(0.07, func(old: Color, near: float) -> Color:
				old.a = maxf(old.a - near * near * delta * 0.75, 0.04)
				return old)
			if _next <= 0.0:
				_next = 0.8
				sound("lab_hangar_bend", Vector3(0, TOP, 0.1), -9.0, randf_range(0.85, 1.05))
	_texture.update(_picture)
	_place_tool()


## Changes every spot within a distance of the tool. `change` gets the old color and
## how near it is, from 0 to 1.
func _stamp_round(reach: float, change: Callable) -> void:
	var middle := _at * Vector2(GRID)
	var wide := reach / SIZE.x * GRID.x
	var high := reach / SIZE.y * GRID.y
	for y: int in range(maxi(floori(middle.y - high), 0), mini(ceili(middle.y + high) + 1, GRID.y)):
		for x: int in range(maxi(floori(middle.x - wide), 0), mini(ceili(middle.x + wide) + 1, GRID.x)):
			var near := 1.0 - Vector2((x + 0.5 - middle.x) / wide, (y + 0.5 - middle.y) / high).length()
			if near > 0.0:
				_picture.set_pixel(x, y, change.call(_picture.get_pixel(x, y), near))


## Heat fades a few rows at a time.
func _cool(delta: float) -> void:
	if _hot <= 0.0:
		return
	_hot -= 0.0 if _acted and tool_now == 1 else delta
	for i: int in 10:
		_row = (_row + 1) % GRID.y
		for x: int in GRID.x:
			var here := _picture.get_pixel(x, _row)
			if here.g > 0.0:
				here.g = maxf(here.g * 0.9 - 0.004, 0.0)
				_picture.set_pixel(x, _row, here)
	_texture.update(_picture)


func _let_go() -> void:
	if not _acted:
		return
	_acted = false
	_roar.stop()
	_flame.hide()
	cuts += 1
	_count()
	if tool_now < 2:
		_drop_loose()


## Whatever no longer hangs on the clamp falls to the bench.
func _drop_loose() -> void:
	var held := PackedByteArray()
	held.resize(GRID.x * GRID.y)
	var solid := PackedByteArray()
	solid.resize(GRID.x * GRID.y)
	for y: int in GRID.y:
		for x: int in GRID.x:
			solid[y * GRID.x + x] = 1 if _picture.get_pixel(x, y).r >= 0.5 else 0
	var edge := PackedInt32Array()
	for y: int in GRID.y: # The clamp has the left end.
		if solid[y * GRID.x] == 1:
			held[y * GRID.x] = 1
			edge.append(y * GRID.x)
	while not edge.is_empty():
		var i := edge[-1]
		edge.remove_at(edge.size() - 1)
		var x := i % GRID.x
		for next: int in [i - 1 if x > 0 else -1, i + 1 if x < GRID.x - 1 else -1, i - GRID.x, i + GRID.x]:
			if next >= 0 and next < held.size() and held[next] == 0 and solid[next] == 1:
				held[next] = 1
				edge.append(next)
	var loose := 0
	for i: int in held.size():
		loose += 1 if solid[i] == 1 and held[i] == 0 else 0
	if loose < 40:
		return
	var off := Image.create_empty(GRID.x, GRID.y, false, Image.FORMAT_RGBAF)
	for y: int in GRID.y:
		for x: int in GRID.x:
			var i := y * GRID.x + x
			var here := _picture.get_pixel(x, y)
			if solid[i] == 1 and held[i] == 0:
				off.set_pixel(x, y, here)
				here.r = 0.0
				_picture.set_pixel(x, y, here)
			else:
				off.set_pixel(x, y, Color(0, 0, 0, here.a))
	_texture.update(_picture)
	var piece := _pieces[_used % PIECES] if _pieces.size() >= PIECES else null
	if piece == null:
		piece = _make_sheet(ImageTexture.create_from_image(off))
		_pieces.append(piece)
	else:
		((piece.mesh.surface_get_material(0) as ShaderMaterial).get_shader_parameter(&"state") as ImageTexture).update(off)
	_used += 1
	piece.show()
	piece.transform = _sheet.transform
	var fall := create_tween().set_parallel()
	fall.tween_property(piece, "position", Vector3(0.05 + 0.02 * _used, TOP + 0.012 + 0.004 * _used + _lowest(off), 0.08), 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_property(piece, "rotation:y", 0.1 * (1 if _used % 2 == 0 else -1), 0.24)
	fall.chain().tween_callback(func() -> void: sound("lab_hangar_clank_1", Vector3(0.1, TOP, 0.1), -6.0, 1.2))


## How far a bent piece reaches under its own middle, so it lies on the bench.
func _lowest(of: Image) -> float:
	var least := 0.5
	for y: int in range(0, GRID.y, 4):
		for x: int in range(0, GRID.x, 4):
			var here := of.get_pixel(x, y)
			if here.r >= 0.5:
				least = minf(least, here.a)
	return (0.5 - least) * 0.14


func _place_tool() -> void:
	if _hands.is_empty():
		return
	var height := (_picture.get_pixelv(Vector2i(_at * Vector2(GRID)).clamp(Vector2i.ZERO, GRID - Vector2i.ONE)).a - 0.5) * 0.14
	_hands[tool_now].position = _sheet.position + Vector3((_at.x - 0.5) * SIZE.x, height, (_at.y - 0.5) * SIZE.y)


func _make_sheet(state: ImageTexture) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = SIZE
	plane.subdivide_width = 39
	plane.subdivide_depth = 24
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/secret_lab/hangar_scrap.gdshader") as Shader
	paint.set_shader_parameter(&"state", state)
	paint.set_shader_parameter(&"size", SIZE)
	plane.material = paint
	return part(plane, Vector3.ZERO)


func _make_tools() -> void:
	for i: int in 3:
		_hands.append(pivot(Vector3.ZERO))
		_hands[i].hide()
	var blade := BowlingAssembly.new()
	blade.box(Vector3(0.018, 0.012, 0.09), Vector3(-0.004, 0.012, 0.045), LabHangarKit.STEEL)
	blade.box(Vector3(0.018, 0.012, 0.09), Vector3(0.004, -0.012, 0.045), LabHangarKit.STEEL)
	blade.cylinder(0.014, 0.034, Vector3(0, 0, 0.09), LabHangarKit.DARK, Vector3.ZERO, 12)
	blade.tube([Vector3(0, 0.01, 0.09), Vector3(0.03, 0.02, 0.17), Vector3(0.026, 0.03, 0.3)], 0.009, "#7a2b22 r0.5", 8)
	blade.tube([Vector3(0, 0.01, 0.09), Vector3(-0.03, 0.02, 0.17), Vector3(-0.026, 0.03, 0.3)], 0.009, "#7a2b22 r0.5", 8)
	part(blade.build(), Vector3.ZERO, _hands[0])
	var torch := BowlingAssembly.new()
	torch.tube([Vector3(0, 0.055, 0.02), Vector3(0, 0.09, 0.05), Vector3(0.01, 0.12, 0.11), Vector3(0.03, 0.13, 0.27)], 0.009, "#a9712e r0.35 m0.8", 10)
	torch.cylinder(0.02, 0.14, Vector3(0.034, 0.132, 0.31), LabHangarKit.DARK, Vector3(94, 0, 0), 14)
	for x: float in [0.02, 0.05]:
		torch.tube([Vector3(x, 0.13, 0.38), Vector3(x + 0.05, 0.02, 0.44), Vector3(x + 0.2, -0.1, 0.42)], 0.006, "#7a2b22 r0.8" if x < 0.03 else "#3c5a44 r0.8", 6)
	part(torch.build(), Vector3.ZERO, _hands[1])
	_flame = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.004, 0.012), Vector2(0.0075, 0.045), Vector2(0.005, 0.058), Vector2(0, 0.06)]), Blocks.material("#9fd0ff g5"), 10), Vector3(0, 0.0, 0), _hands[1])
	_flame.rotation.x = 0.35
	_flame.hide()
	var ram := BowlingAssembly.new()
	ram.lathe([Vector2(0, 0), Vector2(0.018, 0.004), Vector2(0.024, 0.016), Vector2(0.024, 0.05), Vector2(0.014, 0.055), Vector2(0.014, 0.16), Vector2(0, 0.16)], Vector3(0, 0.004, 0), LabHangarKit.STEEL, Vector3.ZERO, 16)
	ram.tube([Vector3(-0.09, 0.15, 0), Vector3(0.09, 0.15, 0)], 0.01, LabHangarKit.BAKELITE, 8)
	part(ram.build(), Vector3.ZERO, _hands[2])


## A mechanical counter on the back of the bench: how often it was cut, and how many
## of the cuts are still there.
func _make_counter() -> void:
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.5, 0.2, 0.05), 0.012, Vector3(0, 1.5, -0.335), LabHangarKit.SAND)
	for row: int in 2:
		made.box(Vector3(0.2, 0.06, 0.006), Vector3(0.12, 1.54 - row * 0.08, -0.309), LabHangarKit.DARK)
		made.text(["DAMAGE DONE", "DAMAGE KEPT"][row], 0.03, Vector3(-0.115, 1.54 - row * 0.08, -0.308), "#1c1a17 r0.9", "sign")
	part(made.build(), Vector3.ZERO)
	for i: int in 8:
		_counter.append(part(LabHangarKit.digit(0, Vector2(0.036, 0.05)), Vector3(0.055 + i % 4 * 0.043, 1.54 - i / 4 * 0.08, -0.3045)))
	_count()


func _count() -> void:
	for i: int in mini(4, _counter.size()):
		_counter[i].mesh = LabHangarKit.digit(cuts / int(pow(10, 3 - i)) % 10, Vector2(0.036, 0.05))


# --- The foil

func _make_foil() -> void:
	_foil_home = pivot(Vector3(0.72, TOP + 0.004, 0.12))
	_foil = Held.new(&"lab_foil", "Piece of foil", Vector3(0.18, 0.02, 0.14))
	_foil.verb = "Crumple"
	_foil.pose = Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.12, -0.16, -0.42))
	var sheet := MeshInstance3D.new()
	sheet.name = "Sheet"
	sheet.mesh = _foil_mesh()
	_foil.add_child(sheet)
	_foil.on_use = func(_player: Player) -> void: crumple()
	_foil_home.add_child(_foil)
	_foil_handle = handle("Take the foil", Vector3(0.24, 0.08, 0.2), Vector3(0.72, TOP + 0.03, 0.12), func(player: Player) -> void:
		if Hands.has(self, "lab_foil"):
			_foil = Hands.of(player).give()
			_foil_home.add_child(_foil)
			_foil.transform = Transform3D.IDENTITY
			_foil_handle.prompt = "Take the foil"
		elif _foil.get_parent() == _foil_home:
			Hands.of(player).take(_foil)
			_foil_handle.prompt = "Put back the foil"
		sound("office80_crumple", Vector3(0.7, TOP, 0.1), -22.0, 1.5))


## Crushes the foil, which then opens out again without a mark.
func crumple() -> void:
	var sheet := _foil.get_node(^"Sheet") as MeshInstance3D
	Sounds.play(_foil, "office80_crumple", Vector3.ZERO, -8.0, 1.3)
	_foil.verb = ""
	Hands.of(get_tree().get_first_node_in_group(&"player") as Player).describe()
	var change := _foil.create_tween()
	change.tween_property(sheet, "blend_shapes/crumpled", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	change.tween_interval(0.9)
	change.tween_property(sheet, "blend_shapes/crumpled", 0.0, 1.8).set_trans(Tween.TRANS_SINE)
	change.tween_callback(func() -> void:
		_foil.verb = "Crumple"
		if Hands.has(self, "lab_foil"):
			Hands.of(get_tree().get_first_node_in_group(&"player") as Player).describe())


func _foil_mesh() -> ArrayMesh:
	const N := 11
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	var flat := PackedVector3Array()
	var ball_points := PackedVector3Array()
	for y: int in N:
		for x: int in N:
			var u := Vector2(x, y) / (N - 1.0) - Vector2(0.5, 0.5)
			flat.append(Vector3(u.x * 0.18, 0.004 + 0.002 * sin(x * 1.3) * cos(y * 0.9), u.y * 0.14))
			var way := Vector3(u.x * 2.0, dice.randf_range(-0.7, 0.7), u.y * 2.0).normalized()
			ball_points.append(way * dice.randf_range(0.022, 0.034) + Vector3(0, 0.03, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var crushed := []
	crushed.resize(Mesh.ARRAY_MAX)
	var crushed_points := PackedVector3Array()
	var crushed_normals := PackedVector3Array()
	for y: int in N - 1:
		for x: int in N - 1:
			for three: Array in [[0, 1, N + 1], [0, N + 1, N]]:
				var a := y * N + x + int(three[0])
				var b := y * N + x + int(three[1])
				var c := y * N + x + int(three[2])
				for i: int in [a, b, c]:
					points.append(flat[i])
					normals.append((flat[c] - flat[a]).cross(flat[b] - flat[a]).normalized())
					crushed_points.append(ball_points[i])
					crushed_normals.append((ball_points[c] - ball_points[a]).cross(ball_points[b] - ball_points[a]).normalized())
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	crushed[0] = crushed_points
	crushed[1] = crushed_normals
	var made := ArrayMesh.new()
	made.add_blend_shape(&"crumpled")
	made.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [crushed])
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.72, 0.73, 0.76)
	paint.metallic = 0.9
	paint.roughness = 0.22
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	made.surface_set_material(0, paint)
	return made
