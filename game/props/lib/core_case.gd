class_name LibCase
extends Prop
## A bookcase. Its own real books, those whose `case` in the catalog is `case_id`,
## stand on the shelves in the order of their marks and can be taken down and put
## back. All the others are one MultiMesh, or a flat picture from afar.
##
## The boxes come from `case()` in tools/floors/lib_kit.py. The copy on the floor
## sets the same `bays`, `shelves`, `depth`, `base` and `sides`.

const SPINES := "res://art/textures/moby_library/spines.png"
const NEAR_SHADER := "res://game/props/moby/library_spines.gdshader"
const FAR_SHADER := "res://game/props/lib/core_shelf_books.gdshader"
const CLOTHS: Array[String] = ["5a2a1f", "6b3a25", "3a2a20", "7a5a3a", "8c7350", "2f3d36", "34453f", "22355c", "2b4270", "3c2f2a", "6e2a22", "a08a62", "54402c", "1f2c47"]
const BAY := 1.2
const FIRST := 0.16
const STEP := 0.36
const NEAR := 7.5 ## Beyond this from its nearest end, books are a flat picture.
const EYE_ROWS: Array[int] = [3, 2, 4, 1, 5] ## Rows real books are given first, counted from the floor.

@export var bays := 4
@export var shelves := 9
@export var depth := 0.34
@export var base := 0.0
@export var sides := 1
## The case's id in the catalog, or nothing for one with no real books.
@export var case_id := ""
@export var number := 1
## Every how many real books one stands on a high shelf, for the ladder. 0 for none.
@export var high_every := 0
## How full the shelves are, from 0 to 1.
@export var full := 1.0

static var _book: ArrayMesh

var _buffer: PackedFloat32Array = []
var _count := 0
var _real: Dictionary[String, Dictionary] = {} # Book id: {"at": Transform3D, "entry", "node", "handle"}
var _where: Dictionary[String, Array] = {} # Book id: [side, bay, row]


## Everything that needs no scene tree. FloorManager calls it on another thread.
func prepare() -> void:
	if _count > 0:
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 7717 + hash(case_id) % 10007
	var kept := _plan_real()
	var places: Array[Transform3D] = []
	for side: int in sides:
		var facing := Basis(Vector3.UP, PI * side)
		for bay: int in bays:
			for row: int in shelves:
				_fill(dice, places, facing, bay, row, kept.get([side, bay, row], []))
	_count = places.size()
	_buffer.resize(_count * 20)
	for i: int in _count:
		var t := places[i]
		var cloth := (Color(CLOTHS[dice.randi() % CLOTHS.size()]).darkened(dice.randf() * 0.3).lightened(dice.randf() * 0.08)).srgb_to_linear()
		var numbers: Array[float] = [t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y,
			t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z, cloth.r, cloth.g, cloth.b, 1.0, (dice.randi() % 32 + 0.5) / 32.0, dice.randf(), 0, 0]
		for k: int in 20:
			_buffer[i * 20 + k] = numbers[k]


## Deals the real books out over the bays, left to right in the order of their marks.
## Returns the widths to keep free: {[side, bay, row]: [[book id, thickness], ...]}.
func _plan_real() -> Dictionary:
	var kept: Dictionary = {}
	if case_id.is_empty():
		return kept
	var books := LibBooks.in_case(case_id)
	var spots := bays * sides
	for i: int in books.size():
		var spot := i * spots / books.size()
		var row := mini(EYE_ROWS[i % EYE_ROWS.size()], shelves - 1)
		if high_every > 0 and i % high_every == high_every - 1:
			row = mini(7, shelves - 1)
		var key := [spot / bays, spot % bays, row]
		_where[String(books[i].id)] = key
		(kept.get_or_add(key, []) as Array).append([String(books[i].id), LibBooks.size(books[i]).z, books[i]])
	return kept


func _fill(dice: RandomNumberGenerator, places: Array[Transform3D], facing: Basis, bay: int, row: int, real: Array) -> void:
	var wide := BAY - 0.06
	var middle := Vector3((bay - (bays - 1) / 2.0) * BAY, base + FIRST + row * STEP, depth * sides / 2.0 - 0.025)
	# The real books stand together near the middle, with a hand's width of air.
	var room := 0.0
	for one: Array in real:
		room += float(one[1]) + 0.012
	var from := -room / 2.0 + (dice.randf() - 0.5) * 0.3
	var x := from
	for one: Array in real:
		var thick := float(one[1])
		_real[one[0]] = {"at": Transform3D(facing, facing * (middle + Vector3(x + thick / 2.0 + 0.006, 0, 0.012))), "entry": one[2]}
		x += thick + 0.012
	var to := x
	x = -wide / 2.0
	var end := wide / 2.0 if dice.randf() < full else dice.randf_range(-0.2, 0.4)
	while x < end - 0.02:
		var many := dice.randi_range(3, 8) if dice.randf() < 0.6 else 1
		var thick := dice.randf_range(0.034, 0.068)
		var tall := dice.randf_range(0.2, 0.3)
		for i: int in many:
			if room > 0.0 and x + thick > from and x < to:
				x = to
				break
			if x + thick > end:
				return
			var lean := 0.0
			if i == many - 1 and room == 0.0 and dice.randf() < 0.12 and x + thick + tall * 0.14 < end:
				lean = dice.randf_range(0.05, 0.13)
			var step := thick + tall * sin(lean)
			var stand := Basis(Vector3.BACK, lean) * Basis.from_scale(Vector3(thick * 0.96, tall, minf(tall * 0.72, depth - 0.1)))
			places.append(Transform3D(facing * stand, facing * (middle + Vector3(x + step - thick / 2.0, 0, -dice.randf_range(0.0, 0.018)))))
			x += step
		if dice.randf() < 0.07:
			x += dice.randf_range(0.02, 0.08)


func _ready() -> void:
	prepare()
	var reach := bays * BAY / 2.0 + NEAR
	var books := MultiMesh.new()
	books.transform_format = MultiMesh.TRANSFORM_3D
	books.use_colors = true
	books.use_custom_data = true
	books.mesh = _mesh()
	books.instance_count = _count
	books.buffer = _buffer
	_buffer = []
	var near := MultiMeshInstance3D.new()
	near.name = "Books"
	near.multimesh = books
	near.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	near.visibility_range_end = reach
	near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(near)
	var far := part(_picture(), Vector3.ZERO)
	far.name = "BooksFar"
	far.visibility_range_begin = reach
	far.visibility_range_end = 0.0
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_to_group(&"lib_cases")
	for id: String in _real:
		_stand(id)
	var library := Lanthorn.of(self)
	if library != null:
		library.restored.connect(refresh)
	refresh()


## Adds one real book: its body, and what can be done with it or its empty place.
func _stand(id: String) -> void:
	var spot := _real[id]
	var entry: Dictionary = spot.entry
	var size := LibBooks.size(entry)
	var node := pivot(Vector3.ZERO)
	node.transform = spot.at
	var body := LibVolume.build(entry)
	# Upright, with its back to the reader: turned from lying face up.
	body.transform = LibVolume.on_shelf(size)
	node.add_child(body)
	for mesh: Node in body.find_children("*", "GeometryInstance3D", true, false):
		(mesh as GeometryInstance3D).visibility_range_end = 14.0
	var hold := handle("Take down %s" % entry.title, Vector3(maxf(size.z + 0.008, 0.045), size.y, 0.06), Vector3(0, size.y / 2.0, 0.0), _touch.bind(id), node)
	spot["body"] = body
	spot["handle"] = hold


func _touch(player: Player, id: String) -> void:
	var held := Hands.of(player).item as LibVolume
	if is_home(id):
		var volume := LibVolume.make(id, self)
		Sounds.play(self, "moby_library_shelve", _real[id].at.origin, -9.0, randf_range(0.92, 1.08))
		Hands.of(player).take(volume)
		refresh()
	elif held != null and held.book_id == id:
		Hands.of(player).discard()
		Sounds.play(self, "moby_library_shelve", _real[id].at.origin, -9.0, randf_range(0.8, 0.9))
		await get_tree().process_frame
		refresh()
		var library := Lanthorn.of(self)
		if library != null:
			library.tell(&"shelved", {"id": id, "case": case_id})
	else:
		Captions.say(self, "%s, %s. It is out." % [_real[id].entry.mark, _real[id].entry.title], 2.5)


## True if a book stands in its place: nobody holds it and it is not on loan.
func is_home(id: String) -> bool:
	return not LibVolume.is_out(id, self)


## Shows which of its books are here. Call it after taking one another way.
func refresh() -> void:
	var added := false
	if not case_id.is_empty():
		for book: Dictionary in LibBooks.in_case(case_id, self):
			if not _real.has(String(book.id)):
				_add_late(book)
				added = true
	for id: String in _real:
		var home := is_home(id)
		(_real[id].body as Node3D).visible = home
		var hold := _real[id].handle as Interactable
		hold.prompt = ("Take down %s" if home else "The place of %s") % _real[id].entry.title
	if added:
		Blocks.light_from_probes(self)


## A book the player bound stands at the end of the last bay, in front of the others.
func _add_late(book: Dictionary) -> void:
	var late := _real.values().filter(func(one: Dictionary) -> bool: return one.has("late")).size()
	var row := EYE_ROWS[0] if shelves > EYE_ROWS[0] else shelves - 1
	var at := Vector3(((bays - 1) / 2.0) * BAY + 0.45 - late * 0.06, base + FIRST + row * STEP, depth * sides / 2.0 + 0.0)
	_real[String(book.id)] = {"at": Transform3D(Basis.IDENTITY, at), "entry": book, "late": true}
	_stand(String(book.id))


## Where a book stands, for a hand, a lamp or a direction, or null.
func place_of(id: String) -> Variant:
	return to_global(_real[id].at.origin) if _real.has(id) else null


## Its interactable, for tests and ladders.
func handle_of(id: String) -> Interactable:
	return _real[id].handle as Interactable if _real.has(id) else null


## A flat strip for each row of books, a hair in front of the shelf's middle.
func _picture() -> ArrayMesh:
	var paint := ShaderMaterial.new()
	paint.shader = load(FAR_SHADER) as Shader
	var cloths: PackedVector3Array = []
	for cloth: String in CLOTHS:
		var color := Color(cloth).srgb_to_linear() # Nothing converts them on the way to the shader.
		cloths.append(Vector3(color.r, color.g, color.b))
	paint.set_shader_parameter(&"cloths", cloths)
	paint.set_shader_parameter(&"seed", float(number))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	var wide := bays * BAY
	for side: int in sides:
		var facing := Basis(Vector3.UP, PI * side)
		for row: int in shelves:
			var low := Vector3(-wide / 2.0, base + FIRST + row * STEP, depth * sides / 2.0 - 0.04)
			var corners: Array[Vector3] = [low + Vector3(0, STEP - 0.03, 0), low + Vector3(wide, STEP - 0.03, 0), low + Vector3(wide, 0, 0), low]
			var ups: Array[Vector2] = [Vector2(0, STEP - 0.03), Vector2(wide, STEP - 0.03), Vector2(wide, 0), Vector2(0, 0)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(facing * Vector3.BACK)
				tool.set_uv(ups[i] + Vector2(0, (row + side * shelves) * 4.0))
				tool.add_vertex(facing * corners[i])
	return tool.commit()


## One book a meter each way, standing with its back toward +Z.
static func _mesh() -> ArrayMesh:
	if _book != null:
		return _book
	var paint := ShaderMaterial.new()
	paint.shader = load(NEAR_SHADER) as Shader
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
