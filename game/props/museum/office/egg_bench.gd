class_name MuseumEggBench
extends Prop
## A restoration bench with an elephant bird's egg in pieces. Each piece has to
## be turned to fit before it is glued.

const PIECES := 7
const CENTER := Vector3(0, 1.16, 0.02)
const SIZE := Vector3(0.105, 0.145, 0.105) # Half its real width and height.
const HINT := "[A] [D]  Turn the piece     [E]  Glue it"
const FIT := 0.16

var glued := 0
var angle := 0.0

var _station: PropStation
var _pieces: Array[MeshInstance3D] = []
var _ways: Array[Vector3] = []
var _egg: Node3D


func _ready() -> void:
	remember()
	_egg = pivot(CENTER)
	var random := RandomNumberGenerator.new()
	random.seed = 12
	# Eight wide and four tall, with ragged corners shared by neighbors.
	var corners: Array[Array] = []
	for row: int in 5:
		var line: Array[Vector2] = []
		for column: int in 8:
			var jitter := Vector2(random.randf_range(-0.2, 0.2), random.randf_range(-0.14, 0.14)) if row in [1, 2, 3] else Vector2.ZERO
			line.append(Vector2(TAU * column / 8.0, PI * row / 4.0 - PI / 2.0) + jitter)
		corners.append(line)
	var missing: Array[Vector2i] = [Vector2i(0, 2), Vector2i(1, 2), Vector2i(7, 2), Vector2i(0, 1), Vector2i(1, 1), Vector2i(7, 1), Vector2i(1, 3)]
	var whole := SurfaceTool.new()
	whole.begin(Mesh.PRIMITIVE_TRIANGLES)
	whole.set_material(_shell())
	for row: int in 4:
		for column: int in 8:
			var a: Vector2 = corners[row][column]
			var b: Vector2 = corners[row][(column + 1) % 8]
			var c: Vector2 = corners[row + 1][(column + 1) % 8]
			var d: Vector2 = corners[row + 1][column]
			if column == 7:
				b.x += TAU
				c.x += TAU
			if Vector2i(column, row) not in missing:
				_patch(whole, a, b, c, d, Vector3.ZERO, Basis.IDENTITY)
	whole.generate_normals()
	part(whole.commit(), Vector3.ZERO, _egg)
	for spot: Vector2i in missing:
		var a: Vector2 = corners[spot.y][spot.x]
		var b: Vector2 = corners[spot.y][(spot.x + 1) % 8]
		var c: Vector2 = corners[spot.y + 1][(spot.x + 1) % 8]
		var d: Vector2 = corners[spot.y + 1][spot.x]
		if spot.x == 7:
			b.x += TAU
			c.x += TAU
		var middle := _on_egg((a + b + c + d) / 4.0)
		var out := (middle / (SIZE * SIZE)).normalized()
		var facing := Basis.looking_at(-out, Vector3.UP)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(_shell())
		_patch(tool, a, b, c, d, middle, facing.inverse())
		tool.generate_normals()
		var piece := part(tool.commit(), middle, _egg)
		piece.basis = facing
		piece.set_meta(&"home", piece.transform)
		_pieces.append(piece)
		_ways.append(out)
	_station = station("Mend the egg", HINT, Vector3(0.4, 0.45, 0.4), CENTER, CENTER + Vector3(0.1, 0.16, 0.5), CENTER)
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: _begin_piece())
	_station.finished.connect(_lay_out)
	_lay_out()


func _process(delta: float) -> void:
	if not _station.in_use() or glued >= PIECES:
		return
	angle = wrapf(angle - _station.stick().x * delta * 1.5, -PI, PI)
	_hold()


func capture() -> int:
	return glued


func restore(state: Variant) -> void:
	glued = clampi(int(state), 0, PIECES)
	_lay_out()


## Glues the piece if it is turned the right way. Returns whether it took.
func glue() -> bool:
	if glued >= PIECES:
		return false
	if absf(angle) > FIT:
		sound("museum_off_shell", CENTER, -12.0, 0.8)
		Captions.say(self, "The edges don't meet.", 1.5)
		return false
	var piece := _pieces[glued]
	glued += 1
	var home: Transform3D = piece.get_meta(&"home")
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(piece, "transform", home, 0.25)
	sound("museum_off_shell", CENTER, -8.0, 1.1)
	if glued == PIECES:
		Captions.say(self, "Whole again, after about eight hundred years. It weighs almost nothing.")
		sound("right", CENTER, -14.0)
		_station.say_hint("The egg is mended")
	else:
		_begin_piece()
	return true


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and _station._armed:
		glue()


func _begin_piece() -> void:
	if glued >= PIECES:
		return
	angle = [1.4, -1.9, 2.4, -1.1, 1.8, -2.6, 0.9][glued]
	_hold()


## The piece in hand floats just off its place.
func _hold() -> void:
	var home: Transform3D = _pieces[glued].get_meta(&"home")
	_pieces[glued].transform = Transform3D(Basis(_ways[glued], angle) * home.basis, home.origin + _ways[glued] * 0.045)


## Loose pieces lie on the cloth.
func _lay_out() -> void:
	for i: int in PIECES:
		if i < glued:
			_pieces[i].transform = _pieces[i].get_meta(&"home")
		else:
			_pieces[i].transform = Transform3D(Basis.from_euler(Vector3(-PI / 2.0, i * 1.7, 0), EULER_ORDER_YXZ),
					Vector3(-0.32 - (i % 3) * 0.13, -0.205, -0.06 + floorf(i / 3.0) * 0.12))


func _shell() -> StandardMaterial3D:
	var material := Blocks.paint("#d8c5a0 r0.55").duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _on_egg(at: Vector2) -> Vector3:
	var up := clampf(at.y, -PI / 2.0, PI / 2.0)
	return Vector3(sin(at.x) * cos(up) * SIZE.x, sin(up) * SIZE.y, cos(at.x) * cos(up) * SIZE.z)


func _patch(tool: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, d: Vector2, middle: Vector3, turn: Basis) -> void:
	const STEPS := 6
	for i: int in STEPS:
		for j: int in STEPS:
			var points: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var u := float(i + step.x) / STEPS
				var v := float(j + step.y) / STEPS
				points.append(turn * (_on_egg(a.lerp(b, u).lerp(d.lerp(c, u), v)) - middle))
			for point: Vector3 in points:
				tool.set_smooth_group(0)
				tool.add_vertex(point)
