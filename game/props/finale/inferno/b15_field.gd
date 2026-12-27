class_name B15Field
extends Prop
## The cemetery of Dis: hundreds of open tombs with fire in them, the people who rise from them, the
## Furies on their tower, and the air over it all. tools/finale/land/b15.py says where everything stands,
## and tools/finale/b15_things.py carves it.
##
## `fires` goes from 1 to 0 as they die away. Whatever stands here takes its material from `stone()`.

const FIRE := preload("res://game/props/finale/inferno/b15_flame.gdshader")
const STONE := preload("res://game/props/finale/inferno/b15_stone.gdshader")
const HAZE := preload("res://game/props/finale/inferno/b15_haze.gdshader")
const HAZE_LOW := preload("res://game/props/finale/inferno/b15_haze_low.gdshader")
const SPARKS := preload("res://game/props/finale/inferno/b15_sparks.gdshader")
const THINGS := "res://art/models/finale_rock/b15_things.glb"
const PLACES := "res://data/finale/b15.json"
const GLOW := "res://art/textures/finale_b15/glow.png"
const NOISE := "res://art/textures/finale_b15/noise.png"
const ROCK := "res://art/textures/rome_earth/%s.jpg"
const TALL := 0.95 # Of a tomb, before its size.
const SECTOR := 20.0
const TOWER := Vector3(-17.5, 12.5, 11.5) # As in the land.
const FURIES: Array[Array] = [["megaera", Vector3(-3.1, 0.7, 1.5), -0.45], ["tisiphone", Vector3(0.2, 1.2, 2.5), 0.0], ["alecto", Vector3(3.4, 0.7, 1.2), 0.5]]
const FURY := 3.6 # Larger than life, since they are seen from far below.
const EMBER := Color("#a3968a")

static var _things: Dictionary[String, ArrayMesh] = {}

var fires := 1.0:
	set(value):
		fires = value
		for material: ShaderMaterial in _lit:
			material.set_shader_parameter(&"fires", value)
var places: Dictionary = {}

var _lit: Array[ShaderMaterial] = []
var _lumps: ImageTexture3D
var _haze: ShaderMaterial
var _furies: Array[Node3D] = []
var _fine: Array[GeometryInstance3D] = []
var _time := 0.0


static func of(node: Node) -> B15Field:
	return node.get_tree().get_first_node_in_group(&"b15_field") as B15Field


## A mesh from tools/finale/b15_things.py.
static func thing(name: String) -> ArrayMesh:
	if _things.is_empty():
		var scene := (load(THINGS) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_things[String(node.name)] = (node as MeshInstance3D).mesh as ArrayMesh
		scene.free()
	return _things[name]


func _ready() -> void:
	add_to_group(&"b15_field")
	places = Building.read_json(PLACES)
	_lumps = _read_noise()
	var ground := FinaleGround.of(self)
	for model: String in ["b15", "b15_walls", "b15_vault"]:
		light(ground.material_of(model))
		ground.material_of(model).set_shader_parameter(&"iron", 0.0 if model == "b15" else 1.0)
		ground.material_of(model).set_shader_parameter(&"keyed", {"b15": 0.12, "b15_vault": 0.7}.get(model, 1.0))
	_add_tombs()
	await FloorManager.breathe(self)
	_add_fires()
	_add_furies()
	_add_air()
	_add_pieces()
	Settings.graphics_changed.connect(_set_detail)
	_set_detail()


## Low draws half as many triangles of what takes most of them.
func _set_detail() -> void:
	var low := float(Settings.in_use().finale_detail) == 0.0
	for shape: GeometryInstance3D in _fine:
		shape.lod_bias = 1.0 if low else 2.0
	var haze := HAZE_LOW if low else HAZE
	if _haze.shader != haze:
		_haze.shader = haze
	var ground := FinaleGround.of(self)
	var far: Array[Material] = [ground.material_of("b15_walls"), ground.material_of("b15_vault")]
	for shape: MeshInstance3D in ground.find_children("*", "MeshInstance3D", true, false):
		if shape.material_override in far:
			shape.lod_bias = 0.5 if low else 1.0


func _process(delta: float) -> void:
	# They sway as iron does in a wind.
	_time += delta
	for i: int in _furies.size():
		var fury := _furies[i]
		fury.rotation = Vector3(0.035 * sin(_time * 0.7 + i * 2.1), float(FURIES[i][2]) + deg_to_rad(35.0) + 0.09 * sin(_time * 0.43 + i * 1.4), 0.03 * sin(_time * 0.9 + i))


## Gives a material the light of the fires, and lets it follow them.
func light(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"glow", load(GLOW))
	material.set_shader_parameter(&"origin", global_position)
	material.set_shader_parameter(&"fires", fires)
	_lit.append(material)


func stone(color: Color, meters := 0.9, seen := Vector2(0.2, 0.0)) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = STONE
	material.set_shader_parameter(&"rock_color", load(ROCK % "color"))
	material.set_shader_parameter(&"rock_normal", load(ROCK % "normal"))
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"meters", meters)
	material.set_shader_parameter(&"seen", seen)
	light(material)
	return material


## For people: cracked by the heat, black in the hollows, and with ash on whatever is level.
func flesh(color: Color, meters := 0.9, seen := Vector2(0.2, 0.0)) -> ShaderMaterial:
	var material := stone(color, meters, seen)
	FinaleFigures.carve(material, {&"carved": 1.0, &"marks": 0.6, &"pits": 0.9, &"wear": 0.7, &"grime": 0.95, &"dust": Color(0.09, 0.075, 0.07, 0.7)})
	return material


## What a thing near a fire is told about it: where it is, how hot the stone and how strong the fire.
static func own(at: Vector3, heat: float, fire: float) -> Color:
	return Color(at.x, at.y, at.z, roundf(clampf(heat, 0.0, 1.0) * 20.0) + minf(fire * 0.5, 0.95))


## A box of one meter that stands on the ground, for a flame.
static func unit_box() -> ArrayMesh:
	var block := BoxMesh.new()
	block.size = Vector3.ONE
	var arrays := block.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in points.size():
		points[i].y += 0.5
	arrays[Mesh.ARRAY_VERTEX] = points
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


func flame_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FIRE
	material.set_shader_parameter(&"lumps", _lumps)
	material.set_shader_parameter(&"fires", fires)
	_lit.append(material)
	return material


## The tomb with this number stands so. A lid's place is counted from it.
static func tomb_at(tomb: Dictionary) -> Transform3D:
	var lean: Array = tomb.lean
	var turned := Basis(Vector3.UP, deg_to_rad(tomb.yaw)) * Basis.from_euler(Vector3(deg_to_rad(lean[0]), 0, deg_to_rad(lean[1])))
	return Transform3D(turned.scaled(Vector3.ONE * float(tomb.size)), Vector3(tomb.x, tomb.y, tomb.z))


static func lid_at(tomb: Dictionary) -> Transform3D:
	var open := deg_to_rad(tomb.open)
	match String(tomb.lies):
		"open": # Stood up on its long edge, like the lid of a chest.
			return Transform3D(Basis(Vector3.BACK, open), Vector3(-0.60, TALL, 0)) * Transform3D(Basis.IDENTITY, Vector3(0.61, 0, 0))
		"against":
			return Transform3D(Basis(Vector3.BACK, deg_to_rad(-58.0)), Vector3(0.90, 0.56, 0.1))
		"askew":
			return Transform3D(Basis(Vector3.UP, deg_to_rad(27.0)), Vector3(0.24, TALL + 0.005, 0.12))
		"end":
			return Transform3D(Basis(Vector3.RIGHT, -open * 0.6), Vector3(0, TALL, -1.2)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.22))
		"toward": # Slid off its head, down to the ground.
			return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(35.0)), Vector3(0.05, TALL + 0.02, 1.2)) * Transform3D(Basis(Vector3.UP, 0.05), Vector3(0, 0, 0.36))
	return Transform3D(Basis(Vector3.UP, 0.22) * Basis(Vector3.BACK, -0.10), Vector3(1.45, float(tomb.sunk) + 0.02, 0.25))


func _add_tombs() -> void:
	var tombs := stone(EMBER)
	var lids := stone(EMBER)
	var people := flesh(Color("#b09d8c"), 0.6)
	people.set_shader_parameter(&"rim", 2.6)
	people.set_shader_parameter(&"soot", 0.35)
	people.set_shader_parameter(&"depth", 0.25)
	for material: ShaderMaterial in [tombs, lids, people]:
		material.set_shader_parameter(&"many", true)
	var kinds: Dictionary[String, Array] = {}
	var list: Array = places.tombs
	for i: int in list.size():
		var tomb: Dictionary = list[i]
		var at := tomb_at(tomb)
		var fire := own(at * Vector3(0, TALL + 0.22, 0), tomb.heat, tomb.fire)
		_group(kinds, "tomb_%d" % int(tomb.design), at, fire)
		_block(at, Vector3(0, 0.3, 0), Vector3(1.24, 1.3, 2.48))
		if String(tomb.lies) != "none":
			var lid := at * lid_at(tomb)
			_group(kinds, "lid_%d" % int(tomb.lid), lid, fire)
			if int(tomb.lid) == 2:
				_group(kinds, "effigy", lid, fire)
			if String(tomb.lies) != "askew":
				_block(lid, Vector3(0, 0.13, 0), Vector3(1.26, 0.26, 2.5))
		if String(tomb.who) != "":
			var faces := -PI / 2.0 if String(tomb.lies) == "against" else PI / 2.0
			var stands := Transform3D(Basis(Vector3.UP, faces), Vector3(0.08 * signf(faces), 0.15, 0.25 - 0.5 * fposmod(i * 0.37, 1.0)))
			var who := at * stands
			who.basis = who.basis.orthonormalized().scaled(Vector3.ONE * lerpf(1.0, float(tomb.size), 0.5))
			_group(kinds, String(tomb.who), who, fire)
	for key: String in kinds:
		var name := key.get_slice("|", 0)
		var person := name.begins_with("b15_")
		var many := _many(FinaleFigures.mesh(name) if person else thing(name), kinds[key])
		many.material_override = people if person or name == "effigy" else lids if name.begins_with("lid") else tombs
		if name == "effigy": # It has fine parts that a plainer version tears.
			_fine.append(many)
		add_child(many)


## Gathers copies of a thing by where they are, so that far ones can be drawn plainer.
func _group(kinds: Dictionary[String, Array], name: String, at: Transform3D, custom: Color) -> void:
	var key := "%s|%d|%d" % [name, floori(at.origin.x / SECTOR), floori((at.origin.z + 6.0) / SECTOR)]
	if not kinds.has(key):
		kinds[key] = []
	kinds[key].append([at, custom])


func _many(mesh: Mesh, rows: Array) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = rows.size()
	for i: int in rows.size():
		many.set_instance_transform(i, rows[i][0])
		many.set_instance_custom_data(i, rows[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.lod_bias = 0.55 # There are over two hundred tombs.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _block(on: Transform3D, middle: Vector3, size: Vector3) -> void:
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	var scale_ := on.basis.x.length()
	shape.size = size * scale_
	solid.shape = shape
	solid.transform = Transform3D(on.basis.orthonormalized(), on * middle)
	add_child(solid)


func _add_fires() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var groups: Dictionary[String, Array] = {}
	var sparks: Array = []
	for tomb: Dictionary in places.tombs:
		if String(tomb.lies) == "none": # That one has its own, which can be shut in.
			continue
		var at := tomb_at(tomb)
		var strong: float = tomb.fire
		var high := (1.35 + 0.95 * strong) * dice.randf_range(0.85, 1.2)
		var box := Transform3D(at.basis * Basis.from_scale(Vector3(1.02, high + 1.6, 2.3)), at * Vector3(0, 0.16, 0))
		if strong < 0.5:
			high = 0.85
			box = Transform3D(at.basis * Basis.from_scale(Vector3(0.9, 1.7, 2.1)), at * Vector3(0, 0.16, 0))
		if tomb == places.tombs[0]: # Farinata stands before his.
			high *= 0.8
			box = Transform3D(at.basis * Basis.from_scale(Vector3(0.52, high + 1.6, 2.3)), at * Vector3(0.24, 0.16, 0))
		_group(groups, "fire", box, Color(minf(0.35 + 0.65 * strong, 1.25), dice.randf(), high * float(tomb.size), 0.8 if strong > 0.5 else 0.0))
		for i: int in ceili(4.0 * strong):
			sparks.append([Transform3D(Basis.IDENTITY, at * Vector3(0, TALL, 0)), Color(dice.randf(), dice.randf(), 0, 0)])
	for crack: Array in places.cracks:
		var size: float = crack[4]
		var box := Transform3D(Basis(Vector3.UP, deg_to_rad(crack[3])) * Basis.from_scale(Vector3(0.75, 1.5, 1.7) * size), Vector3(crack[0], float(crack[1]) - 0.12, crack[2]))
		_group(groups, "fire", box, Color(0.8, dice.randf(), 0.95 * size, 0.25))
		for i: int in 2:
			sparks.append([Transform3D(Basis.IDENTITY, Vector3(crack[0], crack[1], crack[2])), Color(dice.randf(), dice.randf(), 0, 0)])
	# The summit of the tower burns behind them.
	for spot: Vector3 in [Vector3(-0.9, 0, -1.6), Vector3(1.6, 0, -1.8), Vector3(0.1, 0, -0.4)]:
		var there := TOWER + Vector3(0, -0.1, 0) + Basis(Vector3.UP, deg_to_rad(35.0)) * spot
		_group(groups, "fire", Transform3D(Basis.from_scale(Vector3(3.4, 8.0, 3.4)), there), Color(0.7, dice.randf(), 5.2, 0.6))
	var flames := flame_material()
	for key: String in groups:
		var many := _many(unit_box(), groups[key])
		many.material_override = flames
		add_child(many)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var glints := _many(quad, sparks)
	var material := ShaderMaterial.new()
	material.shader = SPARKS
	_lit.append(material)
	glints.material_override = material
	glints.extra_cull_margin = 12.0
	add_child(glints)


func _add_furies() -> void:
	var material := flesh(Color("#c89f86"), 0.7, Vector2(1, 0))
	material.set_shader_parameter(&"rim", 4.5)
	material.set_shader_parameter(&"own", own(TOWER + Basis(Vector3.UP, deg_to_rad(35.0)) * Vector3(0.4, 0.6, 7.0), 0.0, 1.9))
	material.set_shader_parameter(&"wide", 4.5)
	material.set_shader_parameter(&"depth", 0.2)
	for row: Array in FURIES:
		var fury := FinaleFigures.one("b15_" + String(row[0]), material)
		fury.position = TOWER + Basis(Vector3.UP, deg_to_rad(35.0)) * (row[1] as Vector3)
		fury.scale = Vector3.ONE * FURY
		add_child(fury)
		_furies.append(fury)


func _add_air() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var air := MeshInstance3D.new()
	air.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = HAZE
	material.set_shader_parameter(&"lumps", _lumps)
	material.render_priority = -100
	light(material)
	_haze = material
	air.material_override = material
	air.extra_cull_margin = 16000.0
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(air)


## Broken stone round the tombs.
func _add_pieces() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var material := stone(EMBER, 0.6)
	material.set_shader_parameter(&"many", true)
	var groups: Dictionary[String, Array] = {}
	for tomb: Dictionary in places.tombs:
		var at := tomb_at(tomb)
		if tomb == places.tombs[1]: # It would hide the writing.
			continue
		for i: int in dice.randi_range(2, 6) + (8 if int(tomb.design) == 4 else 0):
			var side := 1.0 if dice.randf() < 0.5 else -1.0
			var spot := at * Vector3(side * dice.randf_range(0.66, 1.15), 0, dice.randf_range(-1.35, 1.35))
			spot.y = float(tomb.y) + float(tomb.sunk) + 0.0
			var turned := Basis.from_euler(Vector3(dice.randf() * TAU, dice.randf() * TAU, 0)).scaled(Vector3.ONE * dice.randf_range(0.2, 0.85) * float(tomb.size))
			_group(groups, "piece_%d" % dice.randi_range(0, 2), Transform3D(turned, spot), Color(0, -9, 0, 0))
	for key: String in groups:
		var many := _many(thing(key.get_slice("|", 0)), groups[key])
		many.material_override = material
		many.visibility_range_end = 40.0
		add_child(many)


func _read_noise() -> ImageTexture3D:
	var sheet := (load(NOISE) as Texture2D).get_image()
	if sheet.is_compressed():
		sheet.decompress()
	sheet.convert(Image.FORMAT_RGB8)
	var wide := sheet.get_width()
	var slices: Array[Image] = []
	for i: int in sheet.get_height() / wide:
		slices.append(sheet.get_region(Rect2i(0, i * wide, wide, wide)))
	var made := ImageTexture3D.new()
	made.create(Image.FORMAT_RGB8, wide, wide, wide, false, slices)
	return made
