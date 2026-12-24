class_name MobyLibraryShelf
extends Prop
## Rows of books behind a bar that holds them when the ship rolls. All the books
## of a prop are one MultiMesh. Looking along a shelf slides one out to be read by
## its title.
##
## The boxes are in tools/floors/moby_library.py, which uses the same numbers.

const SPINES := "res://art/textures/moby_library/spines.png"
const SHADER := "res://game/props/moby/library_spines.gdshader"
const CLOTHS: Array[String] = ["5a2a1f", "6b3a25", "3a2a20", "4a3a2a", "7a5a3a", "8c7350", "2f3d36", "34453f", "26323c", "3c2f2a", "6e2a22", "a08a62", "54402c", "2c2620"]
const PULL := 0.13
## [bays, bay width, first shelf, step, shelves, from the middle to the backs of the books, sides]
const KINDS: Dictionary[String, Array] = {
	"wall": [7, 1.2, 0.13, 0.38, 8, 0.145, 1],
	"row": [5, 1.28, 0.13, 0.38, 6, 0.315, 2],
}
## The bay and shelf that rows leave a space in, and how wide it is.
const SPACE := Vector2i(1, 3)
const SPACE_WIDTH := 0.3

## "wall" or "row".
@export var sort := "row"
## The first list of titles in data/moby_dick/library.json that belongs here.
@export var titles := 0
@export var number := 1

static var _book: ArrayMesh

var _books: MultiMesh
var _middles: Array[Array] = [] # For each side and bay, the books at eye level.
var _out: Dictionary[int, Tween] = {}
var _next: Dictionary[int, int] = {}


func _ready() -> void:
	var plan := KINDS[sort]
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 7717 + 5
	var places: Array[Transform3D] = []
	for side: int in int(plan[6]):
		var facing := Basis(Vector3.UP, PI * side)
		for bay: int in int(plan[0]):
			var level: Array[int] = []
			for shelf: int in int(plan[4]):
				var first := places.size()
				_fill(dice, places, facing, Vector3((bay - (int(plan[0]) - 1) / 2.0) * float(plan[1]), float(plan[2]) + shelf * float(plan[3]), plan[5]), float(plan[1]) - 0.05,
						sort == "row" and Vector2i(bay, shelf) == SPACE)
				if shelf == 3:
					level.assign(range(first, places.size()))
			_middles.append(level)
			var at := facing * Vector3((bay - (int(plan[0]) - 1) / 2.0) * float(plan[1]), 1.42, float(plan[5]) + 0.02)
			var which := _middles.size() - 1
			var size := Vector3(float(plan[1]) * 0.9, 0.62, 0.05)
			handle("Look along the shelf", size, at, func(_player: Player) -> void: _look(which))
	_books = MultiMesh.new()
	_books.transform_format = MultiMesh.TRANSFORM_3D
	_books.use_colors = true
	_books.use_custom_data = true
	_books.mesh = _mesh()
	_books.instance_count = places.size()
	for i: int in places.size():
		_books.set_instance_transform(i, places[i])
		var cloth := Color(CLOTHS[dice.randi() % CLOTHS.size()]).darkened(dice.randf() * 0.3).lightened(dice.randf() * 0.08)
		_books.set_instance_color(i, cloth.srgb_to_linear())
		_books.set_instance_custom_data(i, Color((dice.randi() % 32 + 0.5) / 32.0, dice.randf(), 0, 0))
	var node := MultiMeshInstance3D.new()
	node.name = "Books"
	node.multimesh = _books
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)


func book_count() -> int:
	return _books.instance_count


## Where a row's empty space is on one side, on the shelf.
static func space(side: int) -> Vector3:
	var plan := KINDS.row
	return Basis(Vector3.UP, PI * side) * Vector3((SPACE.x - (int(plan[0]) - 1) / 2.0) * float(plan[1]), float(plan[2]) + SPACE.y * float(plan[3]), float(plan[5]))


func _fill(dice: RandomNumberGenerator, places: Array[Transform3D], facing: Basis, middle: Vector3, wide: float, with_space: bool) -> void:
	var x := -wide / 2.0
	while x < wide / 2.0 - 0.02:
		if with_space and x > -SPACE_WIDTH / 2.0 - 0.03 and x < SPACE_WIDTH / 2.0:
			x = SPACE_WIDTH / 2.0
		var many := dice.randi_range(3, 8) if dice.randf() < 0.6 else 1
		var thick := dice.randf_range(0.034, 0.068)
		var tall := dice.randf_range(0.21, 0.31)
		for i: int in many:
			if x + thick > wide / 2.0 or (with_space and x + thick > -SPACE_WIDTH / 2.0 and x < SPACE_WIDTH / 2.0):
				if x + thick > wide / 2.0:
					return
				break
			var lean := 0.0
			if i == many - 1 and dice.randf() < 0.12 and x + thick + tall * 0.14 < wide / 2.0 and not with_space:
				lean = dice.randf_range(0.05, 0.13)
			var step := thick + tall * sin(lean)
			var stand := Basis(Vector3.BACK, lean) * Basis.from_scale(Vector3(thick * 0.96, tall, minf(tall * 0.72, 0.2)))
			places.append(Transform3D(facing * stand, facing * (middle + Vector3(x + step - thick / 2.0, 0, -dice.randf_range(0.0, 0.018)))))
			x += step
		if dice.randf() < 0.07:
			x += dice.randf_range(0.02, 0.08)


func _look(which: int) -> void:
	var lists: Array = MobyLibraryShapes.words().shelves
	var list: Array = lists[(titles + which / (2 if sort == "wall" else 5)) % lists.size()]
	var told: int = _next.get(which, which % list.size())
	_next[which] = (told + 1) % list.size()
	Captions.say(self, list[told], 4.0)
	if _out.has(which) and _out[which].is_running():
		return
	var level := _middles[which]
	var i: int = level[(told * 7 + 3) % level.size()]
	var home := _books.get_instance_transform(i)
	var way := home.basis.z.normalized()
	sound("moby_library_shelve", home.origin, -10.0, randf_range(0.92, 1.08))
	var slide := func(part: float) -> void: _books.set_instance_transform(i, Transform3D(home.basis, home.origin + way * PULL * part))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(slide, 0.0, 1.0, 0.35)
	tween.tween_interval(2.2)
	tween.tween_method(slide, 1.0, 0.0, 0.3)
	_out[which] = tween


## One book a meter each way, standing with its back toward +Z.
static func _mesh() -> ArrayMesh:
	if _book != null:
		return _book
	var paint := ShaderMaterial.new()
	paint.shader = load(SHADER) as Shader
	paint.set_shader_parameter(&"spines", load(SPINES))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	for face: Array in [
		[Vector3.BACK, Vector3(-0.5, 1, 0), Vector3(0.5, 1, 0), Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0), 0.0],
		[Vector3.UP, Vector3(-0.5, 1, -1), Vector3(0.5, 1, -1), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0), 3.0],
		[Vector3.LEFT, Vector3(-0.5, 1, -1), Vector3(-0.5, 1, 0), Vector3(-0.5, 0, 0), Vector3(-0.5, 0, -1), 2.0],
		[Vector3.RIGHT, Vector3(0.5, 1, 0), Vector3(0.5, 1, -1), Vector3(0.5, 0, -1), Vector3(0.5, 0, 0), 2.0],
	]:
		for corner: int in [1, 2, 3, 1, 3, 4]:
			var at: Vector3 = face[corner]
			tool.set_normal(face[0])
			tool.set_uv(Vector2(at.x + 0.5 if face[5] == 0.0 else face[5], at.y if face[5] != 3.0 else at.x))
			tool.add_vertex(at)
	_book = tool.commit()
	return _book
