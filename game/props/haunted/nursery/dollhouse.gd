class_name HauntedMiniature
extends HauntedNursery
## The Merrow House as a dollhouse, one inch to two feet. Its floors lift apart.
## Everything in it is where it is in the house, and so are you, in a red coat.
## Seven small lights stand where the family are.
##
## It is built from the floor's own data the first time somebody comes near.
## The prop is not turned, so north is north.

const SCALE := 1.0 / 24.0
const STOREY := 0.168
const BASE := 0.62
const LIFT := 0.5
const NAMES: Array[String] = ["The cellar", "The ground floor", "Upstairs", "The attic"]
## Where each spirit is: storey, and x and z in meters.
const HAUNTS := {"josiah": [1, 0.0, -13.0], "adelaide": [2, -8.0, 12.5], "ambrose": [0, -16.0, 8.0], "tansy": [1, 16.0, 0.0], "pip": [2, -15.0, 10.0], "odile": [1, -16.0, 10.0], "finch": [3, -16.0, 9.0]}
const PAINTS := {"green": "39473a", "plum": "4a2c40", "ochre": "8a6a36", "blue": "35485e", "red": "6a2a28", "siding": "8a8778", "brick": "6a3c30", "stone": "6e6a60", "plaster": "a89e88", "boards": "6a5440",
	"concrete": "77746c", "tile": "b8bab0", "floor": "5a3c26", "flags": "5c5a54", "cobbles": "4a4a4a", "earth": "4a3a2a", "iron": "2a3030", "slates": "3a3e48"}

var is_built := false
var chosen := 2

var _trays: Array[Node3D] = []
var _roof: Node3D
var _figure: Node3D
var _other: Node3D
var _glow: MeshInstance3D
var _lights: Dictionary[String, HauntedFlame] = {}
var _station: PropStation
var _rooms: Array = []
var _watched_for := 0.0
var _hiding := ""
var _tween: Tween


func _ready() -> void:
	_station = station("Look into the dollhouse", "W and S: lift the floors apart", Vector3(1.76, 1.1, 1.36), Vector3(0, BASE + 0.5, 0), Vector3(0, 2.05, -1.22), Vector3(0, BASE + 0.32, -0.06))
	_station.field_of_view = 62.0
	_station.began.connect(func() -> void:
		_watched_for = 0.0
		choose(2))
	_station.finished.connect(func() -> void:
		_other.hide()
		_close())
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"forward"):
			choose(chosen + 1)
		elif event.is_action_pressed(&"back"):
			choose(chosen - 1))
	for i: int in 4:
		_trays.append(pivot(Vector3(0, BASE + i * STOREY, 0)))
	_roof = pivot(Vector3(0, BASE + 4 * STOREY, 0))
	_figure = _person("#a02020 r0.6")
	_other = _person("#0c0b0e r0.9")
	_other.scale *= 1.2
	_other.hide()
	_glow = part(Blocks.box_mesh(Vector3.ONE, "#ffb050 g0.5 a0.35"), Vector3.ZERO)
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp(Vector3(0, 0.14, 0), Color("ffc078"), 0.35, 0.5, _figure)
	for id: String in HAUNTS:
		_lights[id] = HauntedFlame.add_to(self, Vector3.ZERO, 0.8)
		_lights[id].cold = true
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var there := house()
	if there == null:
		return
	there.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"pip_hides":
			_hiding = about.spot
		elif what == &"pip_found":
			_hiding = "")


func _process(delta: float) -> void:
	var far := away()
	if not is_built:
		if far < 11.0:
			is_built = true
			build()
		return
	if far > 11.0:
		return
	_place_people()
	if _station.in_use():
		_watched_for += delta
		_creep()


## Shows one floor from above by lifting those over it.
func choose(storey: int) -> void:
	chosen = clampi(storey, 0, 3)
	sound(N + "block", Vector3(0, BASE + chosen * STOREY, 0), -14.0, 0.5)
	_spread(chosen)
	_station.say_hint("%s     W and S: lift the floors apart" % NAMES[chosen])


func _close() -> void:
	_spread(4)


func _spread(open_at: int) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i: int in 4:
		_tween.tween_property(_trays[i], ^"position:y", BASE + i * STOREY + (LIFT + 0.9 if i > open_at else 0.0), 0.8)
	_tween.tween_property(_roof, ^"position:y", BASE + 4 * STOREY + (LIFT + 0.9 if open_at < 4 else 0.0), 0.8)


func _place_people() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var root := _floor_root()
	if player == null or root == null:
		return
	var at := root.to_local(player.global_position)
	var storey := clampi(roundi(at.y / 4.0), 0, 3)
	_figure.position = _trays[storey].position + _small(at.x, at.z, at.y - storey * 4.0)
	_figure.rotation.y = player.yaw + PI
	var there := house()
	var place := there.player_place() if there != null else ""
	_glow.visible = false
	for one: Dictionary in _rooms:
		if one.id == place:
			var rect: Array = one.rect
			_glow.visible = true
			_glow.position = _trays[storey].position + _small((rect[0] + rect[2]) / 2.0, (rect[1] + rect[3]) / 2.0, 0.12)
			_glow.scale = Vector3((rect[2] - rect[0]) * SCALE - 0.01, 0.001, (rect[3] - rect[1]) * SCALE - 0.01)
	for id: String in _lights:
		var spot: Array = HAUNTS[id]
		var rested := there != null and there.is_rested(id)
		if id == "pip" and not _hiding.is_empty():
			for node: Node in get_tree().get_nodes_in_group(HauntedHideaway.GROUP):
				if (node as HauntedHideaway).spot == _hiding:
					var found := root.to_local((node as Node3D).global_position)
					spot = [roundi(found.y / 4.0), found.x, found.z]
		if _lights[id].cold == rested:
			_lights[id].cold = not rested
		_lights[id].position = _trays[int(spot[0])].position + _small(spot[1], spot[2], 1.0)


## Look for long enough and somebody in black is on the stairs. Then in the
## passage. Then rather nearer.
func _creep() -> void:
	var there := house()
	if there == null or not there.is_restless() or _watched_for < 9.0 or chosen != 2:
		_other.visible = false
		return
	var steps: Array[Vector2] = [Vector2(2.0, 8.6), Vector2(6.0, 9.2), Vector2(10.6, 13.0), Vector2(13.0, 12.8), Vector2(15.4, 12.6)]
	var i := mini(int((_watched_for - 9.0) / 4.5), steps.size() - 1)
	var to := _trays[2].position + _small(steps[i].x, steps[i].y, 0.0)
	if _other.visible and not _other.position.is_equal_approx(to):
		sound(N + "block", to, -26.0, 1.9)
	_other.position = to
	_other.look_at(global_transform * (_figure.position), Vector3.UP, true)
	_other.visible = true


func _small(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x * SCALE, up * SCALE + 0.004, z * SCALE)


func _floor_root() -> Node3D:
	var there := house()
	return there.get_parent() as Node3D if there != null else null


func _person(paint: String) -> Node3D:
	var made := pivot(Vector3.ZERO)
	part(loft([Vector3(0, 0, 0), Vector3(0, 0.03, 0), Vector3(0, 0.055, 0), Vector3(0, 0.06, 0)], [Vector2(0.013, 0.012), Vector2(0.009, 0.008), Vector2(0.01, 0.007), Vector2(0.003, 0.003)], Blocks.material(paint), 12), Vector3.ZERO, made)
	ball(0.0075, Vector3(0, 0.067, 0), "#d8b89a r0.6", made)
	part(HauntedShapes.sphere(Vector3(0.017, 0.014, 0.017), Blocks.material("#2a1a12 r0.8"), 10), Vector3(0, 0.071, -0.002), made)
	return made


# --- Building it


func build() -> void:
	var data := Building.read_json("res://data/floors/haunted_house.json")
	_rooms = data.rooms
	for storey: int in 4:
		var tools: Dictionary[String, SurfaceTool] = {}
		for one: Dictionary in _rooms:
			if int(one.get("storey", 0)) == storey:
				var rect: Array = one.rect
				_brick(tools, _paint(one.floor), _small((rect[0] + rect[2]) / 2.0, (rect[1] + rect[3]) / 2.0) - Vector3(0, 0.004, 0), Vector3((rect[2] - rect[0]) * SCALE, 0.004, (rect[3] - rect[1]) * SCALE), 0.0)
		for one: Dictionary in data.walls:
			if int(one.get("storey", 0)) == storey:
				_wall(tools, one, 3.1)
		if storey == 3: # The attic is only over the front of the house. Behind it is a lead roof.
			_brick(tools, "343842", _small(0.0, -7.0) - Vector3(0, 0.007, 0), Vector3(40.8, 0.0, 16.6) * SCALE + Vector3(0, 0.005, 0), 0.0)
		_commit(tools, _trays[storey])
		if not await pause(0.05):
			return
	_make_roof()
	await _furnish()


func _wall(tools: Dictionary[String, SurfaceTool], one: Dictionary, high: float) -> void:
	var from := Vector2(one.from[0], one.from[1])
	var to := Vector2(one.to[0], one.to[1])
	var way := (to - from).normalized()
	var long := from.distance_to(to)
	var thick: float = maxf(one.get("thickness", 0.15), 0.1)
	var paint := _paint(one.material)
	var holes: Array = one.get("openings", [])
	holes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	var outside := String(one.id).contains("facade")
	var out := Vector2(way.y, -way.x)
	if out.dot(from + to) < 0.0:
		out = -out
	var put := func(a: float, b: float, low: float, top: float, color: String, slim: float) -> void:
		if b - a < 0.02 or top - low < 0.02:
			return
		var middle := from + way * (a + b) / 2.0
		if outside and slim == 1.0: # Clapboard over whatever paper is inside.
			var skin := middle + out * thick * 0.6
			_brick(tools, PAINTS.siding, _small(skin.x, skin.y, low), Vector3((b - a) * SCALE, (top - low) * SCALE, thick * 0.5 * SCALE), -way.angle())
		_brick(tools, color, _small(middle.x, middle.y, low), Vector3((b - a) * SCALE, (top - low) * SCALE, thick * slim * SCALE), -way.angle())
	var at := 0.0
	for hole: Dictionary in holes:
		var left := float(hole.at) - float(hole.width) / 2.0
		var right := float(hole.at) + float(hole.width) / 2.0
		put.call(at, left, 0.0, high, paint, 1.0)
		var sill: float = hole.get("sill", 0.0)
		put.call(left, right, 0.0, sill, paint, 1.0)
		put.call(left, right, minf(sill + float(hole.height), high), high, paint, 1.0)
		if hole.kind == "window":
			put.call(left, right, sill, minf(sill + float(hole.height), high), "8a7448 g0.35", 0.4)
		at = right
	put.call(at, long, 0.0, high, paint, 1.0)
	if outside: # A string course hides the join between the trays.
		var middle := (from + to) / 2.0 + out * thick * 0.75
		_brick(tools, "4a4c48", _small(middle.x, middle.y, high - 0.1), Vector3((long + 0.6) * SCALE, 0.96 * SCALE, 0.4 * SCALE), -way.angle())


func _paint(material: String) -> String:
	for id: String in PAINTS:
		if material.ends_with(id):
			return PAINTS[id]
	return "6a6258"


func _brick(tools: Dictionary[String, SurfaceTool], paint: String, at: Vector3, size: Vector3, turn: float) -> void:
	if not tools.has(paint):
		tools[paint] = SurfaceTool.new()
		tools[paint].begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[paint].set_material(Blocks.material("#%s r0.8" % paint.get_slice(" ", 0) + (" " + paint.get_slice(" ", 1) if " " in paint else "")))
	var mesh := BoxMesh.new()
	mesh.size = size
	tools[paint].append_from(mesh, 0, Transform3D(Basis(Vector3.UP, turn), at + Vector3(0, size.y / 2.0, 0)))


func _commit(tools: Dictionary[String, SurfaceTool], parent: Node3D) -> void:
	var mesh := ArrayMesh.new()
	for paint: String in tools:
		tools[paint].commit(mesh)
	part(mesh, Vector3.ZERO, parent)


func _make_roof() -> void:
	var root := pivot(Vector3.ZERO, _roof)
	var half := 20.4 * SCALE
	# A mansard over the attic, with a flat lead roof behind it.
	var slope := PackedVector2Array([Vector2(1.0, -0.04), Vector2(1.3, 3.0), Vector2(3.0, 3.6), Vector2(13.3, 3.6), Vector2(15.0, 3.0), Vector2(15.4, -0.04)])
	var outline := PackedVector2Array()
	for point: Vector2 in slope:
		outline.append(Vector2(-point.x, point.y) * SCALE)
	part(HauntedShapes.prism(outline, half * 2.0, Blocks.material("#343842 r0.8")), Vector3.ZERO, root).rotation.y = PI / 2.0
	rounded(Vector3(half * 2.0, 0.012, 0.03), 0.004, Vector3(0, 3.6 * SCALE, 8.2 * SCALE), "haunted_iron", root)
	for x: float in [-14.0, -5.0, 5.0, 14.0]:
		rounded(Vector3(0.05, 0.12, 0.04), 0.003, Vector3(x * SCALE, 0.2, 11.5 * SCALE), "#6a3c30 r0.9", root)
		for z: float in [1.2, 15.2]:
			rounded(Vector3(0.07, 0.07, 0.05), 0.004, Vector3((x + 2.0) * SCALE, 0.06, z * SCALE), "#8a8778 r0.8", root)
			box(Vector3(0.036, 0.044, 0.052), Vector3((x + 2.0) * SCALE, 0.056, z * SCALE), "#8a7448 r0.4 g0.35", root)
	fuse(root)


## A block for everything standing in the house, in about its own color.
func _furnish() -> void:
	var root := _floor_root()
	var props := root.get_node_or_null(^"Generated/Props") if root != null else null
	if props == null:
		return
	var found: Array[Array] = [[], [], [], []]
	var done := 0
	for node: Node in props.get_children():
		if not node is Node3D or String(node.name).begins_with("Trim") or node == self:
			continue
		done += 1
		if done % 12 == 0:
			await get_tree().process_frame
			if not is_inside_tree():
				return
		if not is_instance_valid(node):
			continue
		var whole := AABB()
		var tint := Color("5a4030")
		var first := true
		var into := root.global_transform.affine_inverse()
		for child: Node in node.find_children("*", "MeshInstance3D", true, false).slice(0, 40):
			var mesh := child as MeshInstance3D
			if mesh.mesh == null or not mesh.is_visible_in_tree() or mesh.top_level:
				continue
			var bounds := (into * mesh.global_transform) * mesh.mesh.get_aabb()
			whole = bounds if first else whole.merge(bounds)
			if first and mesh.mesh.get_surface_count() > 0:
				var paint := mesh.mesh.surface_get_material(0) as StandardMaterial3D
				if paint != null and paint.albedo_texture == null:
					tint = paint.albedo_color
			first = false
		var wide := maxf(whole.size.x, whole.size.z)
		if first or wide < 0.3 or wide > 3.6 or whole.size.y < 0.12 or whole.size.y > 2.6:
			continue
		var storey := clampi(floori((whole.position.y + 0.3) / 4.0), 0, 3)
		found[storey].append([whole, tint])
	for storey: int in 4:
		if found[storey].is_empty():
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		var cube := BoxMesh.new()
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.roughness = 0.7
		cube.material = paint
		many.mesh = cube
		many.instance_count = found[storey].size()
		for i: int in many.instance_count:
			var whole: AABB = found[storey][i][0]
			var middle := whole.get_center()
			many.set_instance_transform(i, Transform3D(Basis.from_scale(whole.size * SCALE * 0.94), _small(middle.x, middle.z, middle.y - storey * 4.0)))
			many.set_instance_color(i, (found[storey][i][1] as Color).lightened(0.12))
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = many
		shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		_trays[storey].add_child(shown)
