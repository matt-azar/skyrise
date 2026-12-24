class_name TrickSet
extends Prop
## A dusk street on a table, for making a film one frame at a time. It holds the
## puppets, the film and what the player last did with them. The camera, lamps
## and spare heads around the room find it through `TrickSet.of`.
##
## The street faces +Z, toward the film camera. The table comes from the prop's
## boxes.

signal head_changed(kind: int)

const GROUP := &"trick_set"
const TOP := 0.9 # Height of the street.
const FINDER := 8 # Render layer that only shows in the film camera's finder.
const LAMPS := 2
const FEWEST := 3 # Frames before it counts as a film somebody started.

var film := TrickFilm.new()
var puppets: Array[TrickPuppet] = []
## How the set stands now: eight numbers for each puppet, then two for each lamp.
var now := PackedFloat32Array()
var city_lit := true
## True once the frame nobody took has been added.
var looked := false

var _street: Node3D
var _ghosts: Array[TrickPuppet] = []
var _towers: ShaderMaterial
var _dusk: ShaderMaterial
var _bulbs: MeshInstance3D
var _glow: OmniLight3D


static func of(node: Node) -> TrickSet:
	return node.get_tree().get_first_node_in_group(GROUP) as TrickSet


func _init() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	film.stage = self
	_street = pivot(Vector3(0, TOP, 0))
	puppets = _troupe()
	for puppet: TrickPuppet in puppets:
		_street.add_child(puppet)
	now = first_places()
	_build_towers()
	_build_street()
	_build_dusk()
	_glow = lamp(Vector3(0, TOP + 0.3, -0.72), Color(1.0, 0.56, 0.26), 0.5, 1.3)
	_glow.light_specular = 0.0
	handle("Switch the street lights", Vector3(0.2, 0.18, 0.12), Vector3(1.3, TOP - 0.1, 1.12), func(_by: Player) -> void:
		city_lit = not city_lit
		sound("switch", Vector3(1.3, TOP - 0.1, 1.1), -6.0)
		_light_city())
	add_child(film)
	_light_city()
	show_now()
	Blocks.light_from_probes(self)


## The film is only a child once the set is ready, and some sets never are.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(film) and film.get_parent() == null:
		film.free()


## Where everything stands before anyone has touched it.
func first_places() -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for puppet: TrickPuppet in puppets:
		result.append_array(puppet.start)
	for i: int in LAMPS:
		result.append_array([1.0, 0.0])
	return result


func capture() -> Dictionary:
	return {"now": TrickFilm.to_line(now), "film": film.pack(), "lit": city_lit, "looked": looked}


func restore(state: Dictionary) -> void:
	var kept := TrickFilm.from_line(str(state.get("now", "")))
	if kept.size() == now.size():
		now = kept
	var lines: Variant = state.get("film", [])
	film.unpack(lines if lines is Array else [], now.size())
	city_lit = state.get("lit", true)
	looked = state.get("looked", false)
	_add_the_look()
	_light_city()
	show_now()
	head_changed.emit(int(now[TrickPuppet.HEAD]))


## Someone has been in. The film is a frame longer than it was, and in that frame
## the monster has turned to face the lens.
func _add_the_look() -> void:
	if looked or film.frames.size() < FEWEST or film.frames.size() >= TrickFilm.MOST:
		return
	looked = true
	var frame := film.frames[-1].duplicate()
	var lens := _street.global_transform.affine_inverse() * lens_place().origin
	frame[TrickPuppet.TURN] = atan2(lens.x - frame[TrickPuppet.X], lens.z - frame[TrickPuppet.Z])
	frame[TrickPuppet.POSE] = 0.0
	frame[TrickPuppet.POSE + 1] = 0.0
	frame[TrickPuppet.POSE + 2] = 0.0
	frame[TrickPuppet.POSE + 3] = 0.0
	film.add(frame)


## The film camera's lens, in the world.
func lens_place() -> Transform3D:
	var camera := get_tree().get_first_node_in_group(TrickCamera.GROUP) as TrickCamera if is_inside_tree() else null
	if camera != null:
		return camera.lens_place()
	return global_transform * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(3)), Vector3(0, 1.3, 2.5))


func is_working() -> bool:
	var camera := get_tree().get_first_node_in_group(TrickCamera.GROUP) as TrickCamera
	return camera != null and camera.in_use()


func values(puppet: int) -> PackedFloat32Array:
	return now.slice(puppet * TrickPuppet.COUNT, (puppet + 1) * TrickPuppet.COUNT)


func change(puppet: int, to: PackedFloat32Array) -> void:
	for i: int in TrickPuppet.COUNT:
		now[puppet * TrickPuppet.COUNT + i] = to[i]
	puppets[puppet].pose(to)


## Fits another head to the monster. Returns the one that was on it.
func fit_head(kind: int) -> int:
	var was := int(now[TrickPuppet.HEAD])
	now[TrickPuppet.HEAD] = kind
	show_now()
	head_changed.emit(kind)
	return was


## A lamp was switched or turned.
func note_lamp(number: int, on: bool, angle: float) -> void:
	now[puppets.size() * TrickPuppet.COUNT + number * 2] = 1.0 if on else 0.0
	now[puppets.size() * TrickPuppet.COUNT + number * 2 + 1] = angle


func show_now() -> void:
	show_frame(now)


## Poses everything as it was in a frame, without forgetting how it stands now.
func show_frame(frame: PackedFloat32Array) -> void:
	for i: int in puppets.size():
		puppets[i].pose(frame.slice(i * TrickPuppet.COUNT, (i + 1) * TrickPuppet.COUNT))
	for node: Node in get_tree().get_nodes_in_group(TrickLamp.GROUP):
		var studio := node as TrickLamp
		var at := puppets.size() * TrickPuppet.COUNT + studio.number * 2
		studio.show_as(frame[at] > 0.5, frame[at + 1])


## Shows in the finder where the puppets stood in the last frame, if they have
## moved since.
func show_ghosts(on: bool) -> void:
	if on and _ghosts.is_empty():
		_build_ghosts()
	for i: int in _ghosts.size():
		var last := film.frames[-1].slice(i * TrickPuppet.COUNT, (i + 1) * TrickPuppet.COUNT) if film.has_film() else values(i)
		var moved := false
		for j: int in TrickPuppet.COUNT:
			moved = moved or absf(last[j] - now[i * TrickPuppet.COUNT + j]) > 0.002
		_ghosts[i].visible = on and moved
		if on and moved:
			_ghosts[i].pose(last)


func _troupe() -> Array[TrickPuppet]:
	return [TrickMonster.new(), TrickPlane.new(), TrickStreetcar.new()]


func _build_ghosts() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/theater/trick_ghost.gdshader")
	_ghosts = _troupe()
	for ghost: TrickPuppet in _ghosts:
		_street.add_child(ghost)
		for node: Node in ghost.find_children("*", "MeshInstance3D", true, false):
			var shape := node as MeshInstance3D
			shape.material_override = paint
			shape.layers = 1 << (FINDER - 1)
			shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if shape.name in [&"Shadow", &"Wire"]:
				shape.layers = 0


func _light_city() -> void:
	_towers.set_shader_parameter(&"power", 1.0 if city_lit else 0.0)
	_dusk.set_shader_parameter(&"power", 1.0 if city_lit else 0.0)
	_bulbs.visible = city_lit
	_glow.visible = city_lit


## Each tower is a stack of boxes that steps in as it rises.
func _build_towers() -> void:
	const STONES: Array[String] = ["#8d7d68", "#6f5c50", "#9a8f7f", "#7a4c3c", "#5f6264", "#a08a63"]
	# Middle, width, depth, height, steps.
	const LOTS: Array[Array] = [
		[-1.38, -0.74, 0.3, 0.28, 0.82, 2], [-1.04, -0.78, 0.3, 0.26, 1.16, 4], [-0.71, -0.76, 0.27, 0.26, 0.72, 2],
		[-0.4, -0.79, 0.25, 0.25, 1.02, 3], [0.38, -0.79, 0.24, 0.25, 0.84, 3], [0.67, -0.77, 0.26, 0.26, 1.28, 5],
		[1.0, -0.76, 0.3, 0.26, 0.66, 1], [1.36, -0.74, 0.32, 0.28, 0.98, 3],
		[-0.215, -0.93, 0.09, 0.1, 0.42, 2], [0.215, -0.93, 0.09, 0.1, 0.36, 1], [-0.13, -0.985, 0.06, 0.05, 0.25, 1], [0.135, -0.985, 0.06, 0.05, 0.28, 1],
		[-1.02, -0.02, 0.26, 0.3, 0.56, 2], [-1.36, 0.0, 0.32, 0.3, 0.8, 3], [-1.12, 0.43, 0.3, 0.26, 0.36, 1], [-1.42, 0.42, 0.24, 0.3, 0.5, 2],
		[1.04, -0.02, 0.28, 0.3, 0.74, 3], [1.4, 0.0, 0.3, 0.3, 0.52, 1], [1.2, 0.46, 0.3, 0.26, 0.42, 2], [1.47, 0.42, 0.18, 0.3, 0.3, 1],
	]
	var places: Array[Transform3D] = []
	var stones: Array[Color] = []
	var kinds: Array[Color] = []
	var trim := TrickModel.new()
	var luck := RandomNumberGenerator.new()
	luck.seed = 1927
	for lot: Array in LOTS:
		var stone: String = STONES[luck.randi() % STONES.size()]
		var pale := Color(stone).lightened(0.18).to_html(false)
		var wide := Vector2(lot[2], lot[3])
		var steps: int = lot[5]
		var up := 0.01
		var tall: float = lot[4]
		for i: int in steps:
			var part := tall * (0.6 if i == 0 and steps > 1 else 1.0) if i == 0 else tall * 0.4 / (steps - 1)
			var size := Vector3(wide.x, part, wide.y)
			places.append(Transform3D(Basis.from_scale(size), Vector3(lot[0], up + part / 2.0, lot[1])))
			stones.append(Color(stone).srgb_to_linear())
			kinds.append(Color(luck.randf(), luck.randf_range(0.24, 0.5), 0, 0))
			up += part
			trim.box(Vector3(wide.x + 0.012, 0.011, wide.y + 0.012), Vector3(lot[0], up, lot[1]), "#" + pale)
			wide *= 0.76
		var crown := luck.randi() % 3
		if steps >= 4:
			trim.cone(wide.x * 1.1, 0.1, Vector3(lot[0], up, lot[1]), "#5d7a6c")
			trim.bar(Vector3(lot[0], up + 0.08, lot[1]), Vector3(lot[0], up + 0.2, lot[1]), 0.006, "#c9b27a", TrickModel.METAL)
		elif wide.x > 0.09 and crown > 0: # A water tank on legs.
			var at := Vector3(lot[0] - wide.x * 0.2, up, lot[1] + 0.02)
			for leg: int in 4:
				var foot := at + Vector3(0.018 if leg % 2 == 0 else -0.018, 0, 0.018 if leg < 2 else -0.018)
				trim.bar(foot, foot + Vector3.UP * 0.035, 0.005, "#2c2622")
			trim.rod(0.056, 0.055, at + Vector3.UP * 0.06, "#6a4c35")
			trim.cone(0.064, 0.026, at + Vector3.UP * 0.087, "#3d332c")
		else:
			trim.box(Vector3(wide.x * 0.6, 0.03, wide.y * 0.5), Vector3(lot[0], up + 0.018, lot[1]), "#4a433c")
	_towers = ShaderMaterial.new()
	_towers.shader = load("res://game/theater/trick_windows.gdshader")
	var block := BoxMesh.new()
	block.material = _towers
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = block
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_color(i, stones[i])
		many.set_instance_custom_data(i, kinds[i])
	var node := MultiMeshInstance3D.new()
	node.name = "Towers"
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_street.add_child(node)
	trim.put(_street)


func _build_street() -> void:
	const TAR := "#34332f"
	const CURB := "#8b8475"
	const IRON := "#3c4540"
	var model := TrickModel.new()
	model.box(Vector3(3.06, 0.006, 2.05), Vector3(0, 0.003, -0.05), TAR)
	model.box(Vector3(3.06, 0.01, 0.2), Vector3(0, 0.006, -0.42), CURB) # Under the railway.
	model.box(Vector3(3.06, 0.012, 0.13), Vector3(0, 0.006, 0.72), CURB)
	for side: float in [-1.0, 1.0]:
		model.box(Vector3(0.74, 0.012, 0.45), Vector3(side * 1.19, 0.006, -0.03), CURB)
		model.box(Vector3(0.66, 0.012, 0.36), Vector3(side * 1.24, 0.006, 0.45), CURB)
		model.box(Vector3(1.32, 0.012, 0.44), Vector3(side * 0.9, 0.006, -0.78), CURB)
	for z: float in [0.38, 0.46]: # Streetcar rails.
		model.box(Vector3(1.8, 0.0035, 0.006), Vector3(0, 0.0075, z), "#a9a69c", Vector3.ZERO, TrickModel.METAL)
	for i: int in 9: # Paint on the road.
		model.box(Vector3(0.07, 0.001, 0.008), Vector3(-0.72 + i * 0.18, 0.0066, 0.14), "#c8bb94")
	for side: float in [-1.0, 1.0]:
		for i: int in 6:
			model.box(Vector3(0.1, 0.001, 0.022), Vector3(side * 0.72, 0.0066, -0.13 + i * 0.045), "#bdb6a2")
	model.rod(0.05, 0.002, Vector3(0.2, 0.0065, 0.26), "#23211e")
	model.rod(0.05, 0.002, Vector3(-0.46, 0.0065, 0.02), "#23211e")
	# The railway, on two rows of posts.
	const DECK := 0.265
	for i: int in 11:
		var x := -1.5 + i * 0.3
		for z: float in [-0.49, -0.35]:
			model.box(Vector3(0.014, DECK, 0.014), Vector3(x, DECK / 2.0, z), IRON)
			model.box(Vector3(0.03, 0.02, 0.03), Vector3(x, 0.02, z), IRON)
			for way: float in [-1.0, 1.0]:
				if absf(x + way * 0.05) < 1.52:
					model.bar(Vector3(x, DECK - 0.055, z), Vector3(x + way * 0.05, DECK - 0.005, z), 0.007, IRON)
		model.bar(Vector3(x, DECK - 0.04, -0.49), Vector3(x, DECK - 0.04, -0.35), 0.008, IRON)
	for z: float in [-0.49, -0.35]:
		model.box(Vector3(3.06, 0.022, 0.01), Vector3(0, DECK, z), IRON)
		model.box(Vector3(3.06, 0.004, 0.004), Vector3(0, DECK + 0.045, z + signf(z + 0.42) * 0.012), IRON)
	model.box(Vector3(3.06, 0.008, 0.15), Vector3(0, DECK + 0.008, -0.42), "#54463a")
	for i: int in 52:
		model.box(Vector3(0.004, 0.034, 0.004), Vector3(-1.5 + i * 0.0588, DECK + 0.028, -0.338), IRON)
	for z: float in [-0.45, -0.39]:
		model.box(Vector3(3.06, 0.006, 0.005), Vector3(0, DECK + 0.015, z), "#a9a69c", Vector3.ZERO, TrickModel.METAL)
	# A train that has stopped between stations.
	for i: int in 3:
		var x := -1.1 + i * 0.33
		model.rounded(Vector3(0.315, 0.052, 0.088), 0.01, Vector3(x, DECK + 0.05, -0.42), "#4f5b3f")
		model.box(Vector3(0.31, 0.006, 0.084), Vector3(x, DECK + 0.113, -0.42), "#4f5b3f")
		model.rounded(Vector3(0.318, 0.014, 0.09), 0.006, Vector3(x, DECK + 0.122, -0.42), "#33332f")
		model.box(Vector3(0.25, 0.018, 0.06), Vector3(x, DECK + 0.025, -0.42), "#1f1d1b")
		for post: int in 8:
			model.box(Vector3(0.01, 0.036, 0.086), Vector3(x - 0.15 + post * 0.0428, DECK + 0.093, -0.42), "#4f5b3f")
	var bulbs := TrickModel.new()
	for i: int in 3:
		if i != 1: # The middle car is dark.
			bulbs.box(Vector3(0.3, 0.034, 0.078), Vector3(-1.1 + i * 0.33, DECK + 0.092, -0.42), "#ffd9a0", Vector3.ZERO, TrickModel.GLOW)
	# Street lights, a mailbox, a hydrant and a newsstand.
	for spot: Vector3 in [Vector3(-0.68, 0, -0.27), Vector3(-0.24, 0, -0.27), Vector3(0.24, 0, -0.27), Vector3(0.68, 0, -0.27),
			Vector3(-0.62, 0, 0.7), Vector3(0.62, 0, 0.7), Vector3(-0.17, 0, -0.62), Vector3(0.17, 0, -0.62)]:
		model.rod(0.022, 0.016, spot + Vector3.UP * 0.014, "#2b2e2b")
		model.bar(spot, spot + Vector3.UP * 0.19, 0.0075, "#2b2e2b")
		model.box(Vector3(0.05, 0.004, 0.004), spot + Vector3.UP * 0.186, "#2b2e2b")
		for side: float in [-1.0, 1.0]:
			bulbs.ball(Vector3(0.017, 0.02, 0.017), spot + Vector3(side * 0.024, 0.199, 0), "#ffe6bc", Vector3.ZERO, TrickModel.GLOW)
	model.rounded(Vector3(0.026, 0.045, 0.024), 0.007, Vector3(0.5, 0.036, 0.7), "#6b2723")
	model.rod(0.014, 0.034, Vector3(-0.44, 0.028, 0.69), "#a8462c")
	model.ball(Vector3(0.016, 0.014, 0.016), Vector3(-0.44, 0.046, 0.69), "#a8462c")
	model.box(Vector3(0.09, 0.075, 0.05), Vector3(0.86, 0.05, 0.16), "#3a5a4c")
	model.box(Vector3(0.104, 0.007, 0.075), Vector3(0.86, 0.09, 0.168), "#c9b27a")
	for i: int in 4:
		model.box(Vector3(0.018, 0.024, 0.002), Vector3(0.829 + i * 0.021, 0.05, 0.187), ["#d8cdb0", "#b0563a", "#cfc7b2", "#7d9296"][i])
	model.put(_street)
	_bulbs = bulbs.put(_street)
	# The rail the airplane hangs from, and what the last person left at the edge.
	var tools := TrickModel.new()
	tools.rod(0.052, 0.06, Vector3(-1.32, 0.03, 0.9), "#b9b1a0", Vector3.ZERO, TrickModel.METAL)
	tools.rod(0.044, 0.004, Vector3(-1.32, 0.059, 0.9), "#5d7a6c")
	tools.bar(Vector3(-1.315, 0.02, 0.9), Vector3(-1.25, 0.14, 0.87), 0.006, "#a9824f")
	tools.box(Vector3(0.3, 0.003, 0.024), Vector3(-0.98, 0.008, 0.98), "#c9a45c", Vector3(0, 0.2, 0))
	tools.rod(0.04, 0.045, Vector3(1.42, 0.023, 0.86), "#7a4030", Vector3.ZERO, TrickModel.METAL)
	for i: int in 5:
		tools.bar(Vector3(1.42 + i * 0.004 - 0.008, 0.03, 0.86), Vector3(1.4 + i * 0.012, 0.12, 0.84 + i % 2 * 0.03), 0.004, "#c4b189")
	tools.put(_street)


## A tall cloth, curving forward at both ends.
func _build_dusk() -> void:
	const HALF := 1.58
	const TALL := 1.78
	const STEPS := 24
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in STEPS + 1:
		var along := float(i) / STEPS
		var x := lerpf(-HALF, HALF, along)
		var bend := pow(absf(x) / HALF, 4.0)
		var normal := Vector3(-signf(x) * bend * 0.8, 0, 1).normalized()
		for y: float in [0.0, 1.0]:
			tool.set_normal(normal)
			tool.set_uv(Vector2(along, 1.0 - y))
			tool.add_vertex(Vector3(x, y * TALL, -1.06 + bend * 0.17))
	for i: int in STEPS:
		var a := i * 2
		for index: int in [a, a + 1, a + 2, a + 2, a + 1, a + 3]:
			tool.add_index(index)
	_dusk = ShaderMaterial.new()
	_dusk.shader = load("res://game/theater/trick_dusk.gdshader")
	tool.set_material(_dusk)
	part(tool.commit(), Vector3.ZERO, _street)
