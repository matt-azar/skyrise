extends Prop
## Twenty-one small steel drawers of microfilm. One opens at a time, as in the
## real thing, so that it cannot fall on anybody. Eight reels are worth taking.

const COLUMNS := 3
const ROWS := 7
const STEP := Vector2(0.2, 0.17)
const FIRST := Vector3(-0.2, 1.215, 0.232) # Middle of the front of the first drawer.
const PULLED := 0.33

var opened := -1

var _drawers: Array = []
var _fronts: MultiMesh
var _out := PackedFloat32Array()
var _labels: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _inside: Array[Node3D] = []
var _gone: Array[String] = []
var _spots: Dictionary[String, Interactable] = {}


func _ready() -> void:
	_drawers = Office80NewsPage.data().get("drawers", [])
	_out.resize(_drawers.size())
	_fronts = MultiMesh.new()
	_fronts.transform_format = MultiMesh.TRANSFORM_3D
	_fronts.mesh = _drawer_mesh()
	_fronts.instance_count = _drawers.size()
	var many := MultiMeshInstance3D.new()
	many.multimesh = _fronts
	many.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	many.custom_aabb = AABB(Vector3(-0.35, 0, -0.3), Vector3(0.7, 1.4, 1.0))
	add_child(many)
	words("MICROFILM", 0.019, Vector3(0, 1.329, 0.2345), Color("2a2622"), "typed").visibility_range_end = 7.0
	for i: int in _drawers.size():
		var at := _place(i)
		_fronts.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		var label := words(_drawers[i].label, 0.0155, at + Vector3(0, 0.034, 0.0125), Color("2a2622"), "typed")
		label.visibility_range_end = 6.0
		_labels.append(label)
		_inside.append(null)
		_handles.append(handle("", Vector3(0.19, 0.155, 0.05), at + Vector3(0, 0, 0.01), func(_p: Player) -> void: pull(i)))
		_name_handle(i)
	set_process(false)


static func _place(i: int) -> Vector3:
	return FIRST + Vector3((i / ROWS) * STEP.x, -(i % ROWS) * STEP.y, 0)


## One drawer, a surface for each paint, its origin in the middle of the front.
static func _drawer_mesh() -> ArrayMesh:
	var parts: Array[Array] = [
		["#7b8674 r0.42", Blocks.rounded_mesh(Vector3(0.19, 0.158, 0.02), 0.005, "steel"), Vector3.ZERO],
		["#6f7a66 r0.45", Blocks.box_mesh(Vector3(0.176, 0.003, 0.36), "steel"), Vector3(0, -0.07, -0.18)],
		["#6f7a66 r0.45", Blocks.box_mesh(Vector3(0.003, 0.07, 0.36), "steel"), Vector3(-0.087, -0.035, -0.18)],
		["#6f7a66 r0.45", Blocks.box_mesh(Vector3(0.003, 0.07, 0.36), "steel"), Vector3(0.087, -0.035, -0.18)],
		["#6f7a66 r0.45", Blocks.box_mesh(Vector3(0.176, 0.07, 0.003), "steel"), Vector3(0, -0.035, -0.36)],
		["chrome", Blocks.rounded_mesh(Vector3(0.13, 0.04, 0.004), 0.0015, "steel"), Vector3(0, 0.034, 0.0095)],
		["#ece6d4 r0.9", Blocks.box_mesh(Vector3(0.12, 0.03, 0.001), "steel"), Vector3(0, 0.034, 0.0117)],
		["chrome", Shapes.prism(PackedVector2Array([Vector2(-0.035, -0.012), Vector2(0.035, -0.012), Vector2(0.04, 0.012), Vector2(-0.04, 0.012)]), 0.004, null), Vector3(0, -0.03, 0.026)],
		["chrome", Blocks.rounded_mesh(Vector3(0.08, 0.005, 0.02), 0.002, "steel"), Vector3(0, -0.018, 0.018)],
	]
	var tools: Dictionary[String, SurfaceTool] = {}
	for item: Array in parts:
		if not tools.has(item[0]):
			tools[item[0]] = SurfaceTool.new()
			tools[item[0]].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[item[0]].set_material(Blocks.material(item[0]))
		var arrays := (item[1] as Mesh).surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[item[0]].append_from(plain, 0, Transform3D(Basis.IDENTITY, item[2]))
	var made := ArrayMesh.new()
	for paint: String in tools:
		tools[paint].commit(made)
	return made


func _name_handle(i: int) -> void:
	_handles[i].prompt = ("Close " if opened == i else "Open ") + String(_drawers[i].label).strip_edges().trim_suffix(" -")


## Opens a drawer, or closes it if it is the open one.
func pull(i: int) -> void:
	var before := opened
	opened = -1 if before == i else i
	if before >= 0:
		_slide(before, 0.0)
		sound("office80_film_drawer_shut", _place(before), -8.0, randf_range(0.95, 1.05))
	if opened < 0:
		set_process(false)
		return
	_fill(i)
	_slide(i, PULLED)
	sound("office80_film_drawer_open", _place(i), -8.0, randf_range(0.95, 1.05))
	set_process(true)
	if _drawers[i].has("text"):
		Captions.say(self, _drawers[i].text)


func _slide(i: int, to: float) -> void:
	_name_handle(i)
	var move := func(out: float) -> void:
		_out[i] = out
		var at := _place(i) + Vector3(0, 0, out)
		_fronts.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		_labels[i].position = at + Vector3(0, 0.034, 0.0125)
		_handles[i].position = at + Vector3(0, 0, 0.01)
		if _inside[i] != null:
			_inside[i].position = at
	var tween := create_tween()
	tween.tween_method(move, _out[i], to, 0.45 if to > 0.0 else 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if to > 0.0 else Tween.EASE_IN)
	if to == 0.0:
		tween.tween_callback(func() -> void:
			if opened != i and _inside[i] != null:
				_inside[i].queue_free()
				_inside[i] = null)


## Reel boxes standing in the drawer. They are made when it opens.
func _fill(i: int) -> void:
	if _inside[i] != null:
		_inside[i].queue_free()
	var row := pivot(_place(i) + Vector3(0, 0, _out[i]))
	_inside[i] = row
	_spots.clear()
	var here := Office80NewsPage.reels().keys().filter(func(id: String) -> bool:
		return String(Office80NewsPage.reels()[id].drawer) == String(_drawers[i].label))
	var name_of: String = _drawers[i].label
	if name_of == "Do Not File":
		box(Vector3(0.09, 0.0008, 0.055), Vector3(0.01, -0.067, -0.12), "#ece6d4 r0.9", row).rotation.y = 0.2
		cylinder(0.008, 0.003, Vector3(-0.05, -0.066, -0.09), "#6a6a6c r0.5", row)
	if name_of in ["On Loan", "Do Not File"]:
		return
	for n: int in 7:
		var z := -0.045 - n * 0.0455
		if n == 2 and not here.is_empty():
			var spot := pivot(Vector3(0, -0.068, z), row)
			var id: String = here[0]
			var carton := Office80Microfilm.box(id)
			carton.name = "Reel"
			# Stood on edge, its long label to the front and its big one up.
			carton.position = Vector3(0, 0.001, -0.021)
			carton.rotation.x = PI / 2
			carton.position = Vector3(0, 0.05, -0.021)
			spot.add_child(carton)
			carton.visible = not _is_out(id)
			_spots[id] = handle("Take the reel", Vector3(0.11, 0.12, 0.05), Vector3(0, 0.055, 0), func(player: Player) -> void: _use_spot(id, player), spot)
			continue
		var tint: String = ["#8f7a58 r0.85", "#85704f r0.85", "#99845f r0.85"][(n * 5 + i) % 3]
		var plain := rounded(Vector3(0.098, 0.098, 0.04), 0.003, Vector3(0.002 * (n % 3 - 1), -0.018, z), tint, row)
		plain.rotation.x = 0.03 * ((n * 3 + i) % 4)
		box(Vector3(0.07, 0.0006, 0.026), Vector3(0, 0.0315, z), "#ded6c0 r0.9", row)


func _is_out(id: String) -> bool:
	if id in _gone:
		return true
	for machine: Node in get_tree().get_nodes_in_group(&"office80_microfilm_reader"):
		if machine.get(&"reel") == id or id in machine.get(&"pile"):
			return true
	return false


func _use_spot(id: String, player: Player) -> void:
	var hands := Hands.of(player)
	var there := not _is_out(id)
	if there:
		_gone.append(id)
		hands.take(Office80Microfilm.make(id))
	elif Office80Microfilm.reel_of(hands.item) == id:
		_gone.erase(id)
		hands.discard()
	else:
		return
	sound("office80_film_box", _place(opened) + Vector3(0, 0, 0.2), -8.0)
	_spots[id].get_parent().get_node(^"Reel").set(&"visible", not _is_out(id))


## Only runs while a drawer is open, to keep the words over the reel right.
func _process(_delta: float) -> void:
	for id: String in _spots:
		var there := not _is_out(id)
		_spots[id].enabled = there or Hands.has(self, "%s:%s" % [Office80Microfilm.ID, id])
		_spots[id].prompt = ("Take the reel: " if there else "Put back the reel: ") + Office80Microfilm.title(id)
