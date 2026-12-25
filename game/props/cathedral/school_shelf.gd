class_name CathedralSchoolShelf
extends Prop
## Books on the shelves of the song school and the library, each prop's as one
## MultiMesh. Looking along a shelf slides one out to be read by its title. The
## library's chained books stand with their leaves to the front, as such books do.

const SHADER := "res://game/props/cathedral/school_books.gdshader"
const LEATHERS: Array[String] = ["4a2c1e", "5c3a22", "6b4a2c", "3a2a20", "7a5a38", "55301f", "8a6f48", "2f2620", "8f7c5a", "5b1f1f"]
const CLOTHS: Array[String] = ["1f3a7a", "26458c", "1a2f66", "2c4f94", "6b2a24", "3a5a48", "8a7a5a"]
const PULL := 0.12

@export var plan := "cases"
@export var number := 1

static var _shapes: Dictionary[bool, ArrayMesh] = {}

var _books: MultiMesh
var _level: Array[Array] = [] ## Books at each place that can be looked along.
var _out: Dictionary[int, Tween] = {}
var _next: Dictionary[int, int] = {}


func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 7919 + plan.hash()
	var places: Array[Transform3D] = []
	var chains: Array[Transform3D] = []
	match plan:
		"partbooks":
			for bay: int in 2:
				for shelf: int in 5:
					var from := places.size()
					_fill(dice, places, Transform3D(Basis.IDENTITY, Vector3((bay - 0.5) * 1.6, 0.128 + shelf * 0.4, 0.30)), 1.52, Vector2(0.2, 0.29), Vector2(0.012, 0.03), 0.24)
					if shelf == 3:
						_look_here(Vector3((bay - 0.5) * 1.6, 1.46, 0.33), Vector3(1.5, 0.7, 0.05), from, places.size())
		"press":
			for side: int in 2:
				var facing := Basis(Vector3.UP, PI * side)
				for bay: int in 2:
					var x := (bay - 0.5) * 1.45
					for shelf: Vector3 in [Vector3(0.12, 0.30, 0.33), Vector3(0.53, 0.26, 0.30), Vector3(1.31, 0.27, 0.36), Vector3(1.77, 0.29, 0.42)]:
						var from := places.size()
						_fill(dice, places, Transform3D(facing, facing * Vector3(x, shelf.x, 0.245)), 1.36, Vector2(shelf.y, shelf.z), Vector2(0.05, 0.1), 0.215)
						if shelf.x > 1.0:
							for i: int in range(from, places.size(), 2):
								var book := places[i]
								chains.append(Transform3D(facing, book.origin + Vector3(0, minf(book.basis.y.length() * 0.8, 0.3), 0) + facing * Vector3(0, 0, 0.005)))
						if shelf.x > 1.7:
							_look_here(facing * Vector3(x, 1.95, 0.27), Vector3(1.3, 0.42, 0.04) if side == 0 else Vector3(1.3, 0.42, 0.04), from, places.size())
		_:
			for bay: int in 11:
				var x := (bay - 5.0) * 1.2
				for shelf: int in 8:
					if bay == 7 and shelf < 6:
						continue
					var from := places.size()
					_fill(dice, places, Transform3D(Basis.IDENTITY, Vector3(x, 0.131 + shelf * 0.385, 0.475)), 1.12, Vector2(0.21, 0.32), Vector2(0.032, 0.075), 0.3)
					if shelf == 3 or shelf == 6:
						_look_here(Vector3(x, 1.44 if shelf == 3 else 2.62, 0.5), Vector3(1.08, 0.72, 0.04), from, places.size())
	_books = MultiMesh.new()
	_books.transform_format = MultiMesh.TRANSFORM_3D
	_books.use_colors = true
	_books.use_custom_data = true
	_books.mesh = _book(plan == "press")
	_books.instance_count = places.size()
	var cloths := CLOTHS if plan == "partbooks" else LEATHERS
	for i: int in places.size():
		_books.set_instance_transform(i, places[i])
		var cloth := cloths[dice.randi() % cloths.size()]
		if plan == "cases" and dice.randf() < 0.04:
			cloth = "24458c"
		_books.set_instance_color(i, Color(cloth).darkened(dice.randf() * 0.25).lightened(dice.randf() * 0.1).srgb_to_linear())
		_books.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), 0))
	_add(_books)
	if not chains.is_empty():
		var links := MultiMesh.new()
		links.transform_format = MultiMesh.TRANSFORM_3D
		var iron := Blocks.material("#25272a r0.55 m0.7")
		links.mesh = Ironwork.join([[Shapes.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.004, -0.10, 0.035), Vector3(0.012, -0.19, 0.04), Vector3(0.02, -0.12, 0.03), Vector3(0.026, -0.05, 0.026)]), 0.0035, iron, 4), Vector3.ZERO]], "cathedral_school_link")
		links.instance_count = chains.size()
		for i: int in chains.size():
			links.set_instance_transform(i, chains[i])
		_add(links)


func book_count() -> int:
	return _books.instance_count


func _add(books: MultiMesh) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = books
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _look_here(at: Vector3, size: Vector3, from: int, to: int) -> void:
	var which := _level.size()
	_level.append(range(from, to))
	handle("Look along the shelf", size, at, func(_player: Player) -> void: _look(which))


func _fill(dice: RandomNumberGenerator, places: Array[Transform3D], shelf: Transform3D, wide: float, tall: Vector2, thick: Vector2, deep: float) -> void:
	var x := -wide / 2.0
	while x < wide / 2.0 - thick.x:
		if dice.randf() < 0.05: # A gap where one is out.
			x += dice.randf_range(0.03, 0.12)
		var set_of := dice.randi_range(2, 6) if dice.randf() < 0.45 else 1
		var fat := dice.randf_range(thick.x, thick.y)
		var high := dice.randf_range(tall.x, tall.y)
		for i: int in set_of:
			if x + fat > wide / 2.0:
				return
			var lean := dice.randf_range(0.04, 0.1) if i == set_of - 1 and dice.randf() < 0.08 else 0.0
			var step := fat + high * sin(lean)
			if x + step > wide / 2.0:
				return
			places.append(shelf * Transform3D(Basis(Vector3.BACK, lean) * Basis.from_scale(Vector3(fat * 0.96, high, minf(high * 0.74, deep))), Vector3(x + step - fat / 2.0, 0, -dice.randf_range(0.0, 0.02))))
			x += step


func _look(which: int) -> void:
	var titles: Array = CathedralSchoolKit.words().shelves[plan]
	var told: int = _next.get(which, (which * 5 + number * 3) % titles.size())
	_next[which] = (told + 1) % titles.size()
	Captions.say(self, titles[told], 4.0)
	if _out.has(which) and _out[which].is_running() or _level[which].is_empty():
		return
	var i: int = _level[which][(told * 7 + 3) % _level[which].size()]
	var home := _books.get_instance_transform(i)
	var way := home.basis.z.normalized()
	sound("cathedral_school_cover", home.origin, -12.0, randf_range(1.1, 1.3))
	if plan == "press":
		sound("cathedral_school_chain", home.origin, -12.0, randf_range(0.9, 1.1))
	var slide := func(part_way: float) -> void: _books.set_instance_transform(i, Transform3D(home.basis, home.origin + way * PULL * part_way))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(slide, 0.0, 1.0, 0.35)
	tween.tween_interval(2.2)
	tween.tween_method(slide, 1.0, 0.0, 0.3)
	_out[which] = tween


## One book a meter each way, standing with its spine toward +Z, or its leaves.
static func _book(leaves_out: bool) -> ArrayMesh:
	if _shapes.has(leaves_out):
		return _shapes[leaves_out]
	var paint := ShaderMaterial.new()
	paint.shader = load(SHADER) as Shader
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	# [normal, four corners, the UV of the first and of the third]
	var faces: Array[Array] = [
		[Vector3.LEFT, Vector3(-0.5, 1, -1), Vector3(-0.5, 1, 0), Vector3(-0.5, 0, 0), Vector3(-0.5, 0, -1), Vector2(2, 1), Vector2(2, 0)],
		[Vector3.RIGHT, Vector3(0.5, 1, 0), Vector3(0.5, 1, -1), Vector3(0.5, 0, -1), Vector3(0.5, 0, 0), Vector2(2, 1), Vector2(2, 0)],
	]
	if leaves_out: # Two boards with the leaves set back between them.
		faces.append([Vector3.BACK, Vector3(-0.38, 0.97, -0.03), Vector3(0.38, 0.97, -0.03), Vector3(0.38, 0.02, -0.03), Vector3(-0.38, 0.02, -0.03), Vector2(3, 1), Vector2(4, 0)])
		faces.append([Vector3.UP, Vector3(-0.38, 0.97, -1), Vector3(0.38, 0.97, -1), Vector3(0.38, 0.97, -0.03), Vector3(-0.38, 0.97, -0.03), Vector2(3, 1), Vector2(4, 0)])
		for side: float in [-1.0, 1.0]:
			var a := minf(side * 0.5, side * 0.38)
			var b := maxf(side * 0.5, side * 0.38)
			faces.append([Vector3.BACK, Vector3(a, 1, 0), Vector3(b, 1, 0), Vector3(b, 0, 0), Vector3(a, 0, 0), Vector2(2, 1), Vector2(2, 0)])
			faces.append([Vector3.UP, Vector3(a, 1, -1), Vector3(b, 1, -1), Vector3(b, 1, 0), Vector3(a, 1, 0), Vector2(2, 1), Vector2(2, 0)])
	else:
		faces.append([Vector3.BACK, Vector3(-0.5, 1, 0), Vector3(0.5, 1, 0), Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0), Vector2(0, 1), Vector2(1, 0)])
		faces.append([Vector3.UP, Vector3(-0.5, 1, -1), Vector3(0.5, 1, -1), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0), Vector2(3, 1), Vector2(4, 0)])
	for face: Array in faces:
		var first: Vector2 = face[5]
		var third: Vector2 = face[6]
		var spots: Array[Vector2] = [first, Vector2(third.x, first.y), third, Vector2(first.x, third.y)]
		for corner: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal(face[0])
			tool.set_uv(spots[corner])
			tool.add_vertex(face[corner + 1])
	_shapes[leaves_out] = tool.commit()
	return _shapes[leaves_out]
