class_name LibStacksLong
extends Prop
## A range that is longer than the room. It repeats every two bays, so whoever
## passes the line facing its far end is set back two bays without seeing it,
## and the marks on the shelves go on. The way out is always as near as it was.
## Walk backward and nothing is moved: the real end is there.
##
## The origin is on the floor at the mouth, and the range runs toward -Z. All of
## it has its own light, from stacks_long.gdshaderinc, and a timer like the others.

const BAY := 1.2
const ROUND := 2.4
const BAYS := 11
const LONG := 13.8
const LINE := 6.6
const INNER := 0.555 ## From the middle to the shelves' front.
const DEPTH := 0.31
const SHELVES := 7
const TIMER := Vector3(0.71, 1.17, 0.032)
const FAR_BAY := 29 ## Where the book lies, counted from 1.
const HOLE := Vector3(1, 1, 3) ## Side, bay of the round and row that have a gap for it.
const CANDIDATES: Array[String] = ["how_to_live", "sailing_alone", "popular_delusions", "pleasures_of_the_telescope", "first_summer_sierra", "enemies_of_books"]

var rounds := 0
var found := 0 ## How many times the player has taken the book.

var _paint: ShaderMaterial
var _books: ShaderMaterial
var _labels: Array[Label3D] = []
var _buffer: PackedFloat32Array = []
var _count := 0
var _was := 0.0
var _book: LibVolume
var _rest: Node3D
var _hold: Interactable
var _left := 0.0 ## Seconds the timer has to run.
var _lit := 0.0
var _knob: Node3D
var _tick: AudioStreamPlayer3D


## Everything that needs no scene tree.
func prepare() -> void:
	if _count > 0:
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = 2929
	var pattern: Array[Array] = [] # Two bays of both sides
	for side: int in 2:
		for bay: int in 2:
			for row: int in SHELVES:
				_fill(dice, pattern, side, bay, row)
	var numbers: PackedFloat32Array = []
	for turn: int in range(0, (BAYS + 1) / 2):
		for one: Array in pattern:
			var t := one[0] as Transform3D
			t.origin.z -= turn * ROUND
			if t.origin.z < -BAYS * BAY - 0.25:
				continue
			var cloth := one[1] as Color
			numbers.append_array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y,
				t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z, cloth.r, cloth.g, cloth.b, 1.0, one[2], one[3], 0, 0])
	_buffer = numbers
	_count = numbers.size() / 20


func _fill(dice: RandomNumberGenerator, pattern: Array[Array], side: int, bay: int, row: int) -> void:
	# The books' backs face the aisle: the west side's look east.
	var facing := Basis(Vector3.UP, PI / 2.0 if side == 0 else -PI / 2.0)
	var x := -INNER - 0.02 if side == 0 else INNER + 0.02
	var along := 0.03
	var hole := side == int(HOLE.x) and bay == int(HOLE.y) and row == int(HOLE.z)
	while along < BAY - 0.05:
		var many := dice.randi_range(3, 8) if dice.randf() < 0.6 else 1
		var thick := dice.randf_range(0.034, 0.068)
		var tall := dice.randf_range(0.2, 0.3)
		var cloth := Color(LibCase.CLOTHS[dice.randi() % LibCase.CLOTHS.size()]).darkened(dice.randf() * 0.3).srgb_to_linear()
		var back := (dice.randi() % 32 + 0.5) / 32.0
		for i: int in many:
			if along + thick > BAY - 0.03:
				return
			if hole and along + thick > 0.42 and along < 0.78:
				along = 0.78
				break
			var stand := facing * Basis.from_scale(Vector3(thick * 0.96, tall, minf(tall * 0.72, 0.21)))
			pattern.append([Transform3D(stand, Vector3(x + signf(x) * dice.randf_range(0, 0.018), LibCase.FIRST + row * LibCase.STEP, -0.15 - bay * BAY - along - thick / 2.0)), cloth, back, dice.randf()])
			along += thick
		if dice.randf() < 0.07:
			along += dice.randf_range(0.02, 0.08)


func _ready() -> void:
	prepare()
	remember()
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/lib/stacks_long.gdshader") as Shader
	_books = ShaderMaterial.new()
	_books.shader = load("res://game/props/lib/stacks_long_books.gdshader") as Shader
	_books.set_shader_parameter(&"spines", load(LibCase.SPINES))
	for look: ShaderMaterial in [_paint, _books]:
		look.set_shader_parameter(&"mouth", global_position)
	var iron := part(_ironwork(), Vector3.ZERO)
	iron.name = "Iron"
	iron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = _volume()
	many.instance_count = _count
	many.buffer = _buffer
	_buffer = []
	var books := MultiMeshInstance3D.new()
	books.name = "Books"
	books.multimesh = many
	books.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	books.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(books)
	for bay: int in BAYS:
		for side: int in 2:
			var label := words("", 0.055, Vector3((-1.0 if side == 0 else 1.0) * (INNER - 0.006), 2.735, -0.15 - (bay + 0.5) * BAY), Color("2a2622"), "serif_bold")
			label.rotation.y = PI / 2.0 if side == 0 else -PI / 2.0
			label.visibility_range_end = 5.5
			_labels.append(label)
	var over := words("J 3 –", 0.075, Vector3(0, 2.78, 0.066), Color("2a2622"), "serif_bold")
	over.visibility_range_end = 14.0
	# From outside, whatever is behind it is hidden.
	var sheet := QuadOccluder3D.new()
	sheet.size = Vector2(LONG, 2.8)
	var hidden := OccluderInstance3D.new()
	hidden.occluder = sheet
	hidden.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.88, 1.42, -LONG / 2.0))
	add_child(hidden)
	_rest = pivot(Vector3.ZERO)
	_hold = handle("", Vector3(0.3, 0.2, 0.34), Vector3(0, 0.07, 0), _take, _rest)
	_hold.collision_layer = 0
	part(LibStacksLights.timer_mesh(), TIMER)
	_knob = part(LibStacksLights.knob_mesh(), TIMER)
	handle("Wind the timer", Vector3(0.16, 0.2, 0.16), TIMER + Vector3(0, 0, 0.02), wind)
	_tick = loop("loop_lib_stacks_tick", TIMER, -13.0, 9.0)
	_number()


## Its shelves, floor, roof and bulbs as one mesh, its colors in the corners.
func _ironwork() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_paint)
	var iron := Color(0.23, 0.36, 0.31)
	var dark := Color(0.11, 0.17, 0.15)
	var long := BAYS * BAY
	var mid := -0.15 - long / 2.0
	_slab(tool, Vector3(INNER * 2.0 + 0.7, 0.008, LONG - 0.02), Vector3(0, 0.004, -LONG / 2.0), Color(0.42, 0.56, 0.56, 0.5))
	_slab(tool, Vector3(INNER * 2.0 + 0.7, 0.02, LONG - 0.02), Vector3(0, 2.79, -LONG / 2.0), dark)
	_slab(tool, Vector3(INNER * 2.0 + 0.6, 2.8, 0.02), Vector3(0, 1.4, -LONG + 0.03), dark)
	for side: float in [-1.0, 1.0]:
		_slab(tool, Vector3(0.012, 2.8, LONG - 0.03), Vector3(side * (INNER + DEPTH), 1.4, -LONG / 2.0), dark)
		_slab(tool, Vector3(0.02, 0.13, long), Vector3(side * INNER, 0.065, mid), iron)
		_slab(tool, Vector3(0.016, 0.15, long), Vector3(side * INNER, 2.735, mid), iron)
		_slab(tool, Vector3(DEPTH, 2.8, 0.14), Vector3(side * (INNER + DEPTH / 2.0), 1.4, -0.07), iron)
		_slab(tool, Vector3(DEPTH, 2.8, 0.42), Vector3(side * (INNER + DEPTH / 2.0), 1.4, -LONG + 0.22), iron)
		for row: int in SHELVES:
			_slab(tool, Vector3(DEPTH, 0.014, long), Vector3(side * (INNER + DEPTH / 2.0), LibCase.FIRST - 0.008 + row * LibCase.STEP, mid), iron)
			_slab(tool, Vector3(0.012, 0.032, long), Vector3(side * INNER, LibCase.FIRST - 0.017 + row * LibCase.STEP, mid), iron)
		for bay: int in BAYS + 1:
			_slab(tool, Vector3(DEPTH, 2.66, 0.03), Vector3(side * (INNER + DEPTH / 2.0 - 0.006), 1.33, -0.15 - bay * BAY), iron)
		for bay: int in BAYS:
			_slab(tool, Vector3(0.006, 0.09, 0.3), Vector3(side * (INNER - 0.009), 2.735, -0.15 - (bay + 0.5) * BAY), Color(0.72, 0.64, 0.46))
	var bulb := Shapes.arrays_of(Shapes.lathe(PackedVector2Array([Vector2(0, -0.045), Vector2(0.03, -0.03), Vector2(0.038, 0), Vector2(0.018, 0.045)]), _paint, 10))
	for i: int in 6:
		var at := Vector3(0, 2.46, -1.2 - ROUND * i)
		_slab(tool, Vector3(0.006, 0.28, 0.006), at + Vector3(0, 0.19, 0), dark)
		_slab(tool, Vector3(0.036, 0.05, 0.036), at + Vector3(0, 0.065, 0), Color(0.4, 0.3, 0.12))
		var points: PackedVector3Array = bulb[Mesh.ARRAY_VERTEX]
		var order: Variant = bulb[Mesh.ARRAY_INDEX]
		for k: int in ((order as PackedInt32Array).size() if order != null else points.size()):
			var which: int = (order as PackedInt32Array)[k] if order != null else k
			tool.set_color(Color(1, 1, 1, 0.1))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(points[which] + at)
	return tool.commit()


func _slab(tool: SurfaceTool, size: Vector3, at: Vector3, color: Color) -> void:
	for axis: int in 3:
		for way: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = way
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = size[(axis + 1) % 3] / 2.0
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = size[(axis + 2) % 3] / 2.0
			var middle := at + normal * size[axis] / 2.0
			var corners: Array[Vector3] = [middle - u - v, middle + u - v, middle + u + v, middle - u + v]
			for i: int in ([0, 2, 1, 0, 3, 2] if way > 0.0 else [0, 1, 2, 0, 2, 3]):
				tool.set_color(color)
				tool.set_normal(normal)
				tool.add_vertex(corners[i])


## The body of a book, like LibCase's, with this place's light on it.
func _volume() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_books)
	for face: Array in [
		[Vector3.BACK, Vector3(-0.5, 1, 0), Vector3(0.5, 1, 0), Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0), 0.0],
		[Vector3.UP, Vector3(-0.5, 1, -1), Vector3(0.5, 1, -1), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0), 3.0],
		[Vector3.LEFT, Vector3(-0.5, 1, -1), Vector3(-0.5, 1, 0), Vector3(-0.5, 0, 0), Vector3(-0.5, 0, -1), 2.0],
		[Vector3.RIGHT, Vector3(0.5, 1, 0), Vector3(0.5, 1, -1), Vector3(0.5, 0, -1), Vector3(0.5, 0, 0), 2.0],
	]:
		for corner: int in [1, 2, 3, 1, 3, 4]:
			var at: Vector3 = face[corner]
			tool.set_normal(face[0])
			tool.set_uv(Vector2(at.x + 0.5 if face[5] == 0.0 else float(face[5]), at.y))
			tool.add_vertex(at)
	return tool.commit()


func capture() -> Variant:
	return {"found": found}


func restore(state: Variant) -> void:
	found = int((state as Dictionary).get("found", 0))


## The mark over a bay, counted from the mouth as if nothing repeated. They start
## at J and don't stop at Z.
static func mark(bay: int, side: int) -> String:
	var number := bay * 2 + side + 9
	var letters := ""
	while true:
		letters = char(65 + number % 26) + letters
		number = number / 26 - 1
		if number < 0:
			break
	return "%s %d" % [letters, 3 + (bay * 37 + side * 11) % 53]


func _number() -> void:
	for i: int in _labels.size():
		_labels[i].text = mark(i / 2 + rounds * 2, i % 2)


## How far in the player is, really and by the marks.
func depth(player: Player) -> float:
	return -to_local(player.global_position).z


## Lights the bulbs, as the other aisles' timers do.
func wind(_player: Player = null) -> void:
	sound("lib_stacks_wind", TIMER, -8.0, randf_range(0.95, 1.05))
	sound("lib_stacks_bulb_on", Vector3(0, 2.4, -1.2), -14.0)
	_left = LibStacksLights.BURNS
	_tick.play()


func lit() -> float:
	return _lit


func _run_down(delta: float) -> void:
	if _left > 0.0:
		_left = maxf(_left - delta, 0.0)
		_knob.transform = Transform3D(Basis.IDENTITY, TIMER + Vector3(0, 0.01, 0)) * Transform3D(Basis(Vector3.BACK, -TAU * 0.8 * _left / LibStacksLights.BURNS), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, -0.01, 0))
		if _left == 0.0:
			_tick.stop()
			sound("lib_stacks_ding", TIMER, -12.0)
			sound("lib_stacks_bulb_off", Vector3(0, 2.4, -1.2), -14.0)
	var goal := 1.0 if _left > 0.0 else 0.0
	if _lit != goal:
		_lit = move_toward(_lit, goal, delta * 6.0)
		_paint.set_shader_parameter(&"lit", _lit)
		_books.set_shader_parameter(&"lit", _lit)


func _process(delta: float) -> void:
	_run_down(delta)
	var eye := get_viewport().get_camera_3d()
	if eye != null: # The bulbs burn around whoever is looking.
		var from := to_local(eye.global_position)
		if absf(from.y) < 3.0 and from.z < 8.0 and from.z > -LONG:
			_shine(maxf(-from.z, -0.4) if absf(from.x) < 2.5 else -20.0)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var at := to_local(player.global_position)
	var deep := -at.z
	var near := absf(at.y) < 1.0 and absf(at.x) < 5.0 and at.z < 6.0
	var inside := near and absf(at.x) < INNER + 0.1 and deep > 0.0 and deep < LONG
	if not inside:
		_was = deep
		if rounds > 0 and (not near or deep < -1.2 or absf(at.x) > INNER + 0.3):
			rounds = 0
			_number()
			_show_book()
		return
	var ahead := (global_basis.inverse() * -player.camera.global_basis.z).z < 0.35
	if ahead and deep > LINE and _was <= LINE and _was > 0.0:
		_carry(player)
		deep -= ROUND
	_was = deep
	_shine(deep)


func _shine(deep: float) -> void:
	_paint.set_shader_parameter(&"deep", deep)
	_books.set_shader_parameter(&"deep", deep)


func _carry(player: Player) -> void:
	rounds += 1
	var by := global_basis * Vector3(0, 0, ROUND)
	player.carry(by)
	# What was put down in here comes along, as far as the mouth.
	var floors := FloorManager.containing(self)
	if floors != null:
		for child: Node in floors.floor_root.get_children():
			var thing := child as Hands.Dropped
			if thing == null:
				continue
			var at := to_local(thing.global_position)
			if absf(at.x) < INNER + DEPTH and at.z < 0.0 and at.z > -LONG and absf(at.y) < 2.8:
				at.z = minf(at.z + ROUND, -0.5)
				thing.global_position = to_global(at)
	_number()
	_show_book()


## Where the far bay is now, in bays from the mouth.
func _far() -> int:
	return FAR_BAY - 1 - rounds * 2 + (1 - (FAR_BAY - 1) % 2)


## The book lies in its gap once that bay is among the ones that are here.
func _show_book() -> void:
	var bay := _far()
	if bay >= BAYS or bay < 0 or rounds == 0:
		if _book != null and _book.get_parent() == _rest:
			_book.queue_free()
		_book = null
		_hold.collision_layer = 0
		return
	_rest.position = Vector3(INNER + 0.12, LibCase.FIRST + HOLE.z * LibCase.STEP, -0.15 - bay * BAY - 0.6)
	if _book != null:
		return
	for i: int in CANDIDATES.size():
		var id := CANDIDATES[(found + i) % CANDIDATES.size()]
		if not LibBooks.entry(id).is_empty() and not LibVolume.is_out(id, self):
			_book = LibVolume.make(id, self)
			break
	if _book == null:
		return
	_rest.add_child(_book)
	_book.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0 + 0.14), Vector3.ZERO)
	for mesh: Node in _book.find_children("*", "MeshInstance3D", true, false):
		var one := mesh as MeshInstance3D
		one.material_overlay = null
		one.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_hold.prompt = "Take %s" % _book.title
	_hold.collision_layer = Interactable.LAYER
	get_tree().call_group(&"lib_cases", &"refresh")


func hold() -> Interactable:
	return _hold


func _take(player: Player) -> void:
	if _book == null:
		return
	var book := _book
	_book = null
	_hold.collision_layer = 0
	found += 1
	Hands.of(player).take(book)
	sound("moby_library_shelve", _rest.position, -9.0, 1.05)
