class_name MoonLabRocks
extends Prop
## The fourteen special rocks: where each lies, who has it, whether it is cut, and what it looks like.
## The bench, the case and the machines all ask here. The rocks are listed in tools/floors/moon_lab.py.
##
## Whatever was found and left lying about is on the sorting table the next time the floor is entered.

## Where a rock is, or what is known about it, has changed.
signal changed
## What the player has in hand or in the bag has changed.
signal hands_changed

const GROUP := &"moon_lab_rocks"
const DATA := "res://data/moon/moon_lab.json"
const BAG := &"moon_sample_bag"
const BAG_HOLDS := 6
const SIZE := 0.24 # How big a rock is across.
const SAWN := 0.045 # Where the saw goes through.
const OUT := "out"
const HAND := "hand" # In the hands, in the bag, or lying where it was dropped.
const TABLE := "table"
const CASE := "case"

var ids: Array[String] = []
var kinds: Dictionary[String, Dictionary] = {}
var where: Dictionary[String, String] = {}
var is_cut: Dictionary[String, bool] = {}
## In the order they were cut, for the box of slides.
var slides: Array[String] = []

var _lying: Dictionary[String, Node3D] = {}
var _meshes: Dictionary[String, Mesh] = {}
var _looks: Dictionary[String, ShaderMaterial] = {}
var _wait := 0.0
var _carried := ""


static func of(node: Node) -> MoonLabRocks:
	return node.get_tree().get_first_node_in_group(GROUP) as MoonLabRocks if node.is_inside_tree() else null


## Works out the shapes on the reading thread.
func prepare() -> void:
	for rock: Dictionary in Building.read_json(DATA).rocks:
		ids.append(rock.id)
		kinds[rock.id] = rock
		where[rock.id] = OUT
		is_cut[rock.id] = bool((rock.look as Dictionary).get("cut", false))
		for sawn: bool in [false, true]:
			_meshes["%s/%s" % [rock.id, sawn]] = _shape(rock.id, sawn)


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	if ids.is_empty():
		prepare()
	remember()
	for id: String in ids:
		_lay_out(id)
	MoonBase.outdoors(self)
	FloorManager.when_complete(_tidy)


## What was left about in the building goes on the table. What is still in hand stays there.
func _tidy() -> void:
	if not is_inside_tree():
		return
	var has := carried()
	for id: String in ids:
		if id in has:
			where[id] = HAND
		elif where[id] not in [OUT, CASE, TABLE] and get_tree().get_nodes_in_group(&"moon_lab_rock:" + id).is_empty():
			where[id] = TABLE
	_show()


func capture() -> Variant:
	return {"where": where, "cut": is_cut, "slides": slides}


func restore(state: Variant) -> void:
	for id: String in ids:
		where[id] = String((state.get("where", {}) as Dictionary).get(id, OUT))
		is_cut[id] = bool((state.get("cut", {}) as Dictionary).get(id, is_cut[id]))
	slides.assign(state.get("slides", []))
	_tidy()


func found() -> int:
	return ids.filter(func(id: String) -> bool: return where[id] != OUT).size()


func in_case() -> int:
	return ids.filter(func(id: String) -> bool: return where[id] == CASE).size()


## What the visitor would call it: how it looks, until it is in the case.
func title(id: String) -> String:
	return String(kinds[id].name if where[id] == CASE and id != "print" else kinds[id].title)


func put(id: String, place: String) -> void:
	where[id] = place
	_show()


func cut(id: String) -> void:
	is_cut[id] = true
	if id not in slides:
		slides.append(id)
	changed.emit()


## A rock to look at, with its origin at the middle of its underside.
func model(id: String) -> Node3D:
	var holder := Node3D.new()
	if (kinds[id].look as Dictionary).shape == "jar":
		_part(holder, Blocks.cylinder_mesh(Vector3(0.1, 0.075, 0.1), "#c8651e r1"), 0.045).material_override = _look(id)
		_part(holder, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.056, 0), Vector2(0.058, 0.004), Vector2(0.058, 0.13), Vector2(0.05, 0.142)]), Blocks.material("#dfeae6 r0.05 a0.2")), 0.0)
		_part(holder, Blocks.cylinder_mesh(Vector3(0.108, 0.026, 0.108), "#d2571e r0.5"), 0.152)
		return holder
	var mesh := _meshes["%s/%s" % [id, is_cut[id]]]
	var made := _part(holder, mesh, -mesh.get_aabb().position.y)
	made.material_override = _look(id)
	return holder


func held(id: String) -> Held:
	var item := Held.new(StringName("moon_rock:" + id), String(kinds[id].title), Vector3(0.2, 0.16, 0.18))
	item.data["rock"] = id
	item.mass = float(kinds[id].kg)
	var look := model(id)
	look.rotation_degrees = Vector3(8, -40, 0)
	item.add_child(look)
	item.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.34, -0.55))
	item.add_to_group(StringName("moon_lab_rock:" + id))
	return item


## Every rock the player has with them, in hand or in the bag.
func carried() -> Array[String]:
	var all: Array[String] = []
	var item := Hands.carried(self)
	if item != null and item.id == BAG:
		all.assign(item.data.get("rocks", []))
	elif item != null and item.data.has("rock"):
		all.append(String(item.data["rock"]))
	return all


## Takes a rock from the player to put somewhere. The caller says where with put().
func take_from(player: Player, id: String) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == BAG:
		(hands.item.data["rocks"] as Array).erase(id)
		fill_bag(hands.item)
		hands.describe()
	else:
		hands.discard()


## Gives the player a rock: into the bag if they carry one, else in their hands.
func give(player: Player, id: String) -> bool:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == BAG:
		var inside: Array = hands.item.data["rocks"]
		if inside.size() >= BAG_HOLDS:
			Captions.say(self, "The bag is full. Six rocks is plenty.")
			return false
		inside.append(id)
		fill_bag(hands.item)
		hands.describe()
	else:
		hands.take(held(id))
	put(id, HAND)
	return true


## An empty sample bag, with the tongs that go with it.
func new_bag() -> Held:
	var item := Held.new(BAG, "Sample bag and tongs", Vector3(0.3, 0.3, 0.16))
	item.data["rocks"] = []
	var bag := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.12, 0.02), Vector2(0.125, 0.16), Vector2(0.115, 0.25), Vector2(0.105, 0.25), Vector2(0.1, 0.12)]), Blocks.material("#d8dad4 r0.85"), 20, Vector2(1.0, 0.62))
	_part(item, bag, 0.0)
	_part(item, Shapes.lathe(PackedVector2Array([Vector2(0.118, 0), Vector2(0.124, 0.005), Vector2(0.124, 0.025), Vector2(0.118, 0.03)]), Blocks.material("#d2571e r0.5"), 20, Vector2(1.0, 0.62)), 0.222)
	for side: float in [-1.0, 1.0]:
		_part(item, Shapes.tube(PackedVector3Array([Vector3(0.17, 0.44, 0), Vector3(0.17 + side * 0.012, 0.2, -0.04), Vector3(0.17 + side * 0.028, -0.02, -0.1), Vector3(0.17 + side * 0.006, -0.1, -0.13)]), 0.005, Blocks.material("#b4b9bb r0.38 m0.75"), 6), 0.0)
	var inside := Node3D.new()
	inside.name = "Inside"
	item.add_child(inside)
	item.pose = Transform3D(Basis.from_euler(Vector3(0.25, -0.25, 0)), Vector3(0.2, -0.4, -0.55))
	fill_bag(item)
	return item


func fill_bag(item: Held) -> void:
	var inside := item.get_node(^"Inside") as Node3D
	for old: Node in inside.get_children():
		old.free()
	var rocks: Array = item.data["rocks"]
	for i: int in rocks.size():
		var look := model(String(rocks[i]))
		look.scale = Vector3.ONE * 0.42
		look.position = Vector3(-0.05 + 0.05 * (i % 3), 0.1 + 0.055 * (i / 3) + 0.01 * (i % 2), 0.02 * (i % 2) - 0.01)
		look.rotation.y = i * 1.7
		inside.add_child(look)
	Blocks.light_from_probes(inside)
	item.title = "Sample bag, empty" if rocks.is_empty() else "Sample bag, %d of %d" % [rocks.size(), BAG_HOLDS]


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.2
	var now := ",".join(carried()) + ("+" if Hands.has(self, String(BAG)) else "")
	if now != _carried:
		_carried = now
		hands_changed.emit()


func _show() -> void:
	for id: String in ids:
		var is_out := where[id] == OUT
		var lying := _lying[id]
		lying.visible = is_out
		(lying.get_node(^"Handle") as Interactable).enabled = is_out
		(lying.get_node(^"Handle") as Interactable).collision_layer = Interactable.LAYER if is_out else 0
	changed.emit()


func _lay_out(id: String) -> void:
	var rock := kinds[id]
	var at := MoonBase.middle + Vector3(rock.at[0], 0, rock.at[1])
	at.y = MoonGround.height(at)
	var up := MoonGround.normal(at)
	var lying := pivot(to_local(at))
	lying.basis = Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, deg_to_rad(float(rock.turn)))
	lying.name = id.to_pascal_case()
	_lying[id] = lying
	var is_jar: bool = (rock.look as Dictionary).shape == "jar"
	if is_jar: # A patch of colored ground.
		_lay_soil(lying, at)
	else:
		var look := _part(lying, _meshes["%s/%s" % [id, is_cut[id]]], 0.055)
		look.scale = Vector3.ONE * 1.5 * float((rock.look as Dictionary).get("big", 1.0)) # Easier to see out there.
		var dusted := _look(id).duplicate() as ShaderMaterial
		dusted.set_shader_parameter(&"dusty", 0.4 if id not in ["print", "anorthosite"] else 0.12)
		look.material_override = dusted
	var sparkle := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var glint := ShaderMaterial.new()
	glint.shader = preload("lab_glint.gdshader")
	quad.material = glint
	sparkle.mesh = quad
	sparkle.position.y = 0.2
	sparkle.custom_aabb = AABB(Vector3.ONE * -1.5, Vector3.ONE * 3.0)
	if not rock.has("dark"):
		lying.add_child(sparkle)
	var pick := handle("Pick up the " + String(rock.title).to_lower() if not is_jar else "Scoop up some orange dust", Vector3(0.5, 0.4, 0.5) if not is_jar else Vector3(1.4, 0.3, 1.2), Vector3(0, 0.15, 0), func(player: Player) -> void: _pick_up(player, id), lying)
	pick.name = "Handle"
	if rock.has("dark"): # The sun would find it at the bottom of a hole that has never seen the sun.
		(func() -> void:
			for node: Node in lying.find_children("*", "GeometryInstance3D", true, false):
				(node as GeometryInstance3D).layers = 1).call_deferred()


## Lies on the ground's own triangles, so it follows every bump.
func _lay_soil(lying: Node3D, at: Vector3) -> void:
	const REACH := 5
	const SIDE := REACH * 2 + 1
	var cell := MoonGround.CELL
	var corner := ((at - MoonBase.middle) / cell).round() * cell + MoonBase.middle
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var order := PackedInt32Array()
	for z: int in SIDE:
		for x: int in SIDE:
			var point := corner + Vector3(x - REACH, 0, z - REACH) * cell
			point.y = MoonGround.height(point)
			points.append(point - at)
			normals.append(Vector3.UP)
			if x < SIDE - 1 and z < SIDE - 1:
				var i := z * SIDE + x
				order.append_array([i, i + 1, i + SIDE, i + 1, i + SIDE + 1, i + SIDE])
	var surface: Array = []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	var look := ShaderMaterial.new()
	look.shader = preload("lab_soil.gdshader")
	look.set_shader_parameter(&"near_map", load(MoonGround.ART + "near.png"))
	look.set_shader_parameter(&"detail", load(MoonGround.ART + "detail.png"))
	look.set_shader_parameter(&"middle", MoonBase.middle)
	look.set_shader_parameter(&"patch_at", Vector2(at.x - MoonBase.middle.x, at.z - MoonBase.middle.z))
	mesh.surface_set_material(0, look)
	var soil := MeshInstance3D.new()
	soil.mesh = mesh
	soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	soil.layers = City.OUTDOORS
	lying.add_child(soil)
	soil.global_transform = Transform3D(Basis.IDENTITY, at)


func _pick_up(player: Player, id: String) -> void:
	var is_first := found() == 0
	if not give(player, id):
		return
	sound("moon_lab_tongs" if Hands.has(self, String(BAG)) else "clink", _lying[id].position, -6.0, 0.8)
	if is_first:
		Captions.say(self, "A good one. The laboratory will want to see it.")
	elif id == "print":
		Captions.say(self, "It is a size nobody here wears.", 4.0)
	elif id == "cut":
		Captions.say(self, "One side is flat, and polished.", 4.0)


func _look(id: String) -> ShaderMaterial:
	if not _looks.has(id):
		var look: Dictionary = kinds[id].look
		var made := ShaderMaterial.new()
		made.shader = preload("lab_rock.gdshader")
		made.set_shader_parameter(&"base", Color(String(look.base)))
		made.set_shader_parameter(&"second", Color(String(look.second)))
		for key: String in ["clasts", "size", "holes", "gloss", "metal", "iron", "mark"]:
			made.set_shader_parameter(key, float(look.get(key, 0.0)))
		made.set_shader_parameter(&"sawn", SAWN)
		_looks[id] = made
	return _looks[id]


func _part(parent: Node3D, mesh: Mesh, y: float) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.position.y = y
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(made)
	return made


## A stone with corners knocked off, or with a slice sawn off at +X.
func _shape(id: String, sawn: bool) -> Mesh:
	var look: Dictionary = kinds[id].look
	var shape: String = look.shape
	if shape == "jar":
		return null
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(id)
	var rough := FastNoiseLite.new()
	rough.seed = dice.randi() % 1000
	rough.frequency = 1.6
	rough.fractal_octaves = 4
	var squash := Vector3(1.0, 0.72, 0.84)
	var cuts: Array[Plane] = []
	match shape:
		"slab":
			squash = Vector3(1.05, 0.4, 0.9)
			cuts.append(Plane(Vector3.UP, 0.62))
		"drop":
			squash = Vector3(0.62, 0.62, 0.62)
	if shape != "drop":
		for i: int in 9:
			cuts.append(Plane(Vector3(dice.randfn(), dice.randfn() * 0.6, dice.randfn()).normalized(), dice.randf_range(0.6, 0.92)))
	const ROWS := 18
	const SIDES := 30
	var points: Array[PackedVector3Array] = []
	for r: int in ROWS + 1:
		var ring := PackedVector3Array()
		var up := PI * r / ROWS
		for s: int in SIDES:
			var way := Vector3(sin(up) * cos(TAU * s / SIDES), cos(up), sin(up) * sin(TAU * s / SIDES))
			var q := way
			if shape == "drop":
				q = Vector3(way.x * (1.0 - 0.75 * smoothstep(-0.2, 1.0, way.y)), way.y * (1.0 + 0.9 * maxf(way.y, 0.0)), way.z * (1.0 - 0.75 * smoothstep(-0.2, 1.0, way.y)))
				q = Vector3(q.y, q.x, q.z) # Lying down.
			else:
				q *= 1.0 + 0.32 * rough.get_noise_3dv(way) + 0.12 * rough.get_noise_3dv(way * 3.5)
				for plane: Plane in cuts:
					var over := plane.distance_to(q)
					if over > 0.0:
						q -= plane.normal * over * 0.92
			q = q * squash * SIZE / 2.0
			if sawn:
				q.x = minf(q.x, SAWN)
			ring.append(q)
		points.append(ring)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0 if shape == "drop" and not sawn else -1)
	for r: int in ROWS:
		for s: int in SIDES:
			var a := points[r][s]
			var b := points[r][(s + 1) % SIDES]
			var c := points[r + 1][s]
			var d := points[r + 1][(s + 1) % SIDES]
			for corner: Vector3 in [a, c, b, b, c, d]:
				tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()
