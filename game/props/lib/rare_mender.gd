extends LibRareBench
## The mender's bench: a letter torn in twelve. Slide and turn the pieces home,
## brush paste along the tears, lay tissue over it, and read it.

enum Step { FIT, PASTE, TISSUE, DONE }

const PLACE := Vector3(0, 0.79, 0.04)
const TURN := 1.9 ## How fast a piece turns, in radians a second.
const NEAR := 0.0095
const HINTS: Array[String] = ["[Mouse]  Hold to slide a piece     [A] [D]  Turn it", "[Mouse]  Hold to brush paste along the tears", "[E]  Lay the tissue over it", "[Esc]  Leave it to dry"]
const SAID: Array[String] = ["A letter in twelve pieces, found behind a drawer. Somebody tore it twice, and kept it.", "All of it. Now paste, thin, along every tear.", "Tissue next, lighter than breath. The words read through it.", "Whole again."]

var step := Step.FIT
var places: PackedVector2Array = []
var turns: PackedFloat32Array = []
var home: Array[bool] = []
var pasted: Array[bool] = []

var _outlines: Array[PackedVector2Array] = []
var _pieces: Array[MeshInstance3D] = []
var _order: Array[int] = []
var _held := -1
var _grab := Vector2.ZERO
var _seams: PackedVector2Array = []
var _paste: MultiMesh
var _tissue: MeshInstance3D
var _brush: Node3D
var _document: Document
var _layer := 0


func _ready() -> void:
	remember()
	surface = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8)), PLACE)
	reach = Vector2(0.4, 0.2)
	set_up("Mend the torn letter", HINTS[0], Vector3(0.9, 0.16, 0.5), Vector3(0, 0.84, 0), over(Vector2(0, 0.08), 0.62), over(Vector2(0, 0)), 42.0)
	work_light(over(Vector2(-0.3, -0.12), 0.32), 0.5)
	var about: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/grand_library/rare_letter.json"))
	var size := Vector2(about.size[0], about.size[1])
	var ink := StandardMaterial3D.new()
	ink.albedo_texture = load("res://art/grand_library/rare/letter.webp")
	ink.roughness = 0.95
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var dice := RandomNumberGenerator.new()
	dice.seed = 1929
	for i: int in (about.pieces as Array).size():
		var outline := PackedVector2Array()
		var middle := Vector2.ZERO
		for point: Array in about.pieces[i]:
			outline.append(Vector2(point[0], point[1]))
			middle += outline[-1]
		middle /= outline.size()
		var node := part(_cut(outline, middle, size, ink), Vector3.ZERO)
		node.visibility_range_end = 9.0
		_pieces.append(node)
		var from := PackedVector2Array()
		for point: Vector2 in outline:
			from.append(point - middle)
		_outlines.append(from)
		node.set_meta(&"middle", middle)
		_order.append(i)
		home.append(false)
		# Six on either side of the frame
		var side := -1.0 if i % 2 == 0 else 1.0
		places.append(Vector2(side * (0.19 + (i / 2) % 2 * 0.105), -0.12 + (i / 4) * 0.12) + Vector2(dice.randf_range(-0.012, 0.012), dice.randf_range(-0.01, 0.01)))
		turns.append(dice.randf_range(-2.4, 2.4))
		for k: int in outline.size(): # Seams: the edges that are inside the sheet
			var a := outline[k]
			if absf(a.x) < size.x / 2.0 - 0.001 and absf(a.y) < size.y / 2.0 - 0.001 and (_seams.is_empty() or _far(a) > 0.0085):
				_seams.append(a)
	for i: int in _seams.size():
		pasted.append(false)
	# A frame on the blotter, to show where the letter goes
	var marks: Array[Array] = []
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			marks.append([Ironwork.box(Vector3(0.03, 0.0008, 0.003), 0.0, "#b08c46 r0.5"), surface.translated_local(Vector3(x * (size.x / 2.0 - 0.011), 0.0006, y * (size.y / 2.0 + 0.004)))])
			marks.append([Ironwork.box(Vector3(0.003, 0.0008, 0.03), 0.0, "#b08c46 r0.5"), surface.translated_local(Vector3(x * (size.x / 2.0 + 0.004), 0.0006, y * (size.y / 2.0 - 0.011)))])
	# A pot of paste, a bone folder and a weight
	marks.append([Ironwork.spun([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.038, 0.012), Vector2(0.036, 0.04), Vector2(0.032, 0.04), Vector2(0.03, 0.03), Vector2(0, 0.03)], "#d9d2bd r0.35"), over(Vector2(0.44, -0.13), 0.0)])
	marks.append([Ironwork.box(Vector3(0.018, 0.004, 0.14), 0.002, "#e4dcc4 r0.4"), Transform3D(Basis(Vector3.UP, 0.4), over(Vector2(0.45, 0.06), 0.003))])
	marks.append([Ironwork.spun([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.028, 0.02), Vector2(0.01, 0.028), Vector2(0.013, 0.045), Vector2(0, 0.05)], "lib_brass_loose"), over(Vector2(-0.45, -0.13), 0.0)])
	part(Ironwork.join(marks), Vector3.ZERO).visibility_range_end = 9.0
	var blob := PlaneMesh.new()
	blob.size = Vector2.ONE * 0.0095
	blob.material = Blocks.material("#fbf6e4 r0.15 a0.55")
	_paste = MultiMesh.new()
	_paste.transform_format = MultiMesh.TRANSFORM_3D
	_paste.mesh = blob
	_paste.instance_count = _seams.size()
	var wet := MultiMeshInstance3D.new()
	wet.multimesh = _paste
	wet.visibility_range_end = 4.0
	add_child(wet)
	var sheet := PlaneMesh.new()
	sheet.size = size + Vector2.ONE * 0.012
	sheet.material = Blocks.material("#f4eee0 r0.9 a0.22")
	_tissue = part(sheet, Vector3.ZERO)
	_brush = pivot(Vector3.ZERO)
	part(Ironwork.join([[Ironwork.rod(Vector3(0, 0.03, 0), Vector3(0, 0.19, 0), 0.005, "#6b4327 r0.5"), Vector3.ZERO], [Ironwork.spun([Vector2(0, 0), Vector2(0.006, 0.002), Vector2(0.008, 0.02), Vector2(0.006, 0.034), Vector2(0, 0.034)], "#3a2a1c r0.9", 12), Vector3.ZERO]]), Vector3.ZERO, _brush)
	_document = Document.new() # The letter as it reads when it is whole
	_document.text = "lib_rare/clara"
	_document.transform = surface.translated_local(Vector3(0, 0.0035, 0))
	add_child(_document)
	_layer = _document.collision_layer
	_show()


func _far(point: Vector2) -> float:
	var best := INF
	for other: Vector2 in _seams:
		best = minf(best, point.distance_to(other))
	return best


func _cut(outline: PackedVector2Array, middle: Vector2, size: Vector2, ink: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var order := Geometry2D.triangulate_polygon(outline)
	for i: int in order:
		tool.set_normal(Vector3.UP)
		tool.set_uv(outline[i] / size + Vector2.ONE * 0.5)
		tool.add_vertex(Vector3(outline[i].x - middle.x, 0, outline[i].y - middle.y))
	tool.set_material(ink)
	return tool.commit()


func capture() -> Dictionary:
	var spots: Array = []
	for i: int in _pieces.size():
		spots.append([places[i].x, places[i].y, turns[i], home[i]])
	return {"step": step, "pieces": spots}


func restore(state: Dictionary) -> void:
	step = clampi(int(state.get("step", 0)), 0, 3) as Step
	var spots: Array = state.get("pieces", [])
	for i: int in mini(spots.size(), _pieces.size()):
		places[i] = Vector2(float(spots[i][0]), float(spots[i][1]))
		turns[i] = float(spots[i][2])
		home[i] = bool(spots[i][3])
	if step > Step.FIT:
		for i: int in _pieces.size():
			_seat(i)
	if step > Step.PASTE:
		pasted.fill(true)
	_show()


func _seat(i: int) -> void:
	home[i] = true
	places[i] = _pieces[i].get_meta(&"middle")
	turns[i] = 0.0


func _show() -> void:
	for level: int in _order.size():
		var i := _order[level]
		_pieces[i].transform = surface * Transform3D(Basis(Vector3.UP, turns[i]), Vector3(places[i].x, 0.0008 if home[i] else 0.0014 + level * 0.0004, places[i].y))
		_pieces[i].visible = step != Step.DONE
	for i: int in _seams.size():
		_paste.set_instance_transform(i, surface * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (1.0 if pasted[i] and step < Step.DONE else 0.0001)), Vector3(_seams[i].x, 0.0014, _seams[i].y)))
	_tissue.visible = step == Step.DONE
	_tissue.transform = surface.translated_local(Vector3(0, 0.0065, 0))
	_document.visible = step == Step.DONE
	_document.collision_layer = _layer if step == Step.DONE else 0
	station_.collision_layer = 0 if step == Step.DONE else _layer
	_brush.transform = surface * Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0)), Vector3(0.38, 0.009, -0.05))



func _next(new_step: Step) -> void:
	step = new_step
	station_.say_hint(HINTS[step])
	Captions.say(self, SAID[step], 5.0)
	_show()


func fitted() -> int:
	return home.count(true)


func _under(at: Vector2) -> int:
	for level: int in range(_order.size() - 1, -1, -1):
		var i := _order[level]
		if not home[i] and Geometry2D.is_point_in_polygon((at - places[i]).rotated(turns[i]), _outlines[i]):
			return i
	return -1


## Lets a piece slip home if it is near enough. True if it did.
func settle(i: int) -> bool:
	if places[i].distance_to(_pieces[i].get_meta(&"middle")) > NEAR or absf(wrapf(turns[i], -PI, PI)) > 0.17:
		return false
	_seat(i)
	_order.erase(i)
	_order.push_front(i)
	sound("lib_rare_click", PLACE, -10.0, 1.4)
	if fitted() == _pieces.size():
		_next(Step.PASTE)
	return true


func paste_at(at: Vector2) -> void:
	var more := false
	for i: int in _seams.size():
		if not pasted[i] and _seams[i].distance_to(at) < 0.016:
			pasted[i] = true
			more = true
	if more:
		sound("lib_rare_paste", PLACE, -18.0, randf_range(0.9, 1.1))
		_show()
		if pasted.count(false) <= _seams.size() / 40:
			_next(Step.TISSUE)


func lay_tissue() -> void:
	sound("lib_rare_leaf", PLACE, -6.0, 0.8)
	_next(Step.DONE)
	var library := Lanthorn.of(self)
	if library != null:
		library.memory["rare_letter"] = true
		library.tell(&"rare_letter")


func _started() -> void:
	station_.say_hint(HINTS[step])
	Captions.say(self, SAID[step], 5.0)


func _stopped() -> void:
	_held = -1
	_show()


func _grip() -> void:
	match step:
		Step.FIT:
			_held = _under(hand)
			if _held >= 0:
				_grab = places[_held] - hand
				_order.erase(_held)
				_order.append(_held)
				sound("lib_rare_parchment", PLACE, -20.0, 1.7)
		Step.TISSUE:
			lay_tissue()


func _let_go() -> void:
	_held = -1


func _work(delta: float, held: bool) -> void:
	if step == Step.FIT:
		var i := _held if _held >= 0 else _under(hand)
		var way := station_.stick().x
		if i >= 0 and (way != 0.0 or _held >= 0):
			turns[i] = wrapf(turns[i] - way * TURN * delta, -PI, PI)
			_grab = _grab.rotated(way * TURN * delta) if _held >= 0 else _grab
			if _held >= 0:
				places[i] = hand + _grab
			if settle(i):
				_held = -1
			else:
				_show()
	elif step == Step.PASTE:
		_brush.transform = surface * Transform3D(Basis.from_euler(Vector3(deg_to_rad(35), deg_to_rad(-40), 0)), Vector3(hand.x, 0.002 if held else 0.02, hand.y))
		if held:
			paste_at(hand)
			_brush.transform = surface * Transform3D(Basis.from_euler(Vector3(deg_to_rad(35), deg_to_rad(-40), 0)), Vector3(hand.x, 0.002, hand.y))
