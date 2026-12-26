class_name B17Pit
extends Prop
## Everybody and everything in Malebolge but the monks and the cloak: the light of each ditch, the
## crowds in them, the pitch, the fires, the serpents, the giants in the well, and the mist.
## tools/finale/land/b17.py says where they stand and how much light reaches them there.
##
## Angles are degrees round the well from the south, positive to the east.

const STONE := preload("res://game/props/finale/inferno/b17_stone.gdshader")
const PITCH := preload("res://game/props/finale/inferno/b17_pitch.gdshader")
const FLAME := preload("res://game/props/finale/inferno/b17_flame.gdshader")
const MIST := preload("res://game/props/finale/inferno/b17_mist.gdshader")
const THINGS := "res://art/models/finale_rock/b17_things.glb"
const PLACES := "res://data/finale/b17.json"
const GLOW := preload("res://game/props/finale/inferno/b17_glow.gdshader")
const UNDER := preload("res://game/props/finale/inferno/b17_under.gdshader")
const SHAFT := preload("res://game/props/finale/inferno/b17_shaft.gdshader")
const SPANS := "res://art/models/finale_rock/b17_span_%s.glb"
const LAND: Array[String] = ["b17_cliff", "b17_bridges", "b17_road", "b17_far"]
const CRAGS: Array[float] = [0.0, 72.0] # The two that the player walks on. Near them people are drawn well.
const NEAR := 32.0 ## Meters along a ditch from a crag.
const PLAINER := 40.0 ## From here on a crowd is drawn with the simpler figures.
const PLAIN_SPANS := 26.0 ## The same for the bridges.
const SECTORS := 6
const LEAD := Color("#8b8d92")
const TONES := {"driven": Color("#a39a8e"), "demon": Color("#3a3634"), "mired": Color("#5a5238"), "buried": Color("#a89c8c"), "turned": Color("#757b84"), "boiled": Color("#6a5c50"), "thief": Color("#98958a"), "serpent": Color("#3d4238")}
const STAKED := Vector2(44.0, 35.3) # Degrees and how far out. Also in tools/finale/land/b17.py.
const WELL := Color("#a9bccb") # The light out of the well, once the act is done.
const WINGS: Array[Array] = [ # Who, degrees, how far out, height, how fast it goes round, size.
	["b17_wing_dive", -8.0, 46.5, 4.6, 0.10, 1.35], ["b17_wing_dive", 40.0, 47.5, 7.5, -0.075, 1.35], ["b17_wing_dive", 150.0, 46.0, 5.5, 0.09, 1.4], ["b17_wing_dive", 230.0, 47.0, 8.5, -0.08, 1.4]]
const PERCHED: Array[Array] = [ # Who, degrees, how far out, above the bank or pitch, which way it faces, size.
	["b17_wing_haul", -6.6, 52.7, 0.0, 190.0, 1.25], ["b17_wing_wait", 8.0, 41.0, 0.0, 0.0, 1.25], ["b17_wing_wait", -15.0, 40.4, 0.0, -20.0, 1.2], ["b17_wing_wait", 24.0, 53.0, 0.0, 200.0, 1.25], ["b17_wing_haul", 60.0, 53.0, 0.0, 240.0, 1.3], ["b17_wing_wait", 120.0, 53.0, 0.0, 300.0, 1.3], ["b17_wing_wait", 200.0, 53.0, 0.0, 20.0, 1.3]]
const GIANTS: Array[Array] = [["b17_giant_a", 252.0, 5.2, 19.0], ["b17_giant_b", 166.0, 7.2, 13.0], ["b17_giant_b", 334.0, 7.4, 12.0]] # Who, degrees, out, size.

static var _things: Dictionary[String, ArrayMesh] = {}

var places: Dictionary = {}

var _lit: Array[ShaderMaterial] = []
var _rings: Array[Vector4] = []
var _colors: Array[Vector4] = []
var _flyers: Array[Node3D] = []
var _flames: Node3D
var _pitch: ShaderMaterial
var _fell := 100.0 # Seconds since a stone fell into the pitch.
var _roused := 0.0 # From 0 to 1: the horn has called them.
var _rousing := 0.0
var _time := 0.0


static func of(node: Node) -> B17Pit:
	return node.get_tree().get_first_node_in_group(&"b17_pit") as B17Pit


## A place, by degrees and how far out.
static func on(degrees: float, out: float, y := 0.0) -> Vector3:
	var a := deg_to_rad(degrees)
	return Vector3(sin(a) * out, y, cos(a) * out)


## A mesh from tools/finale/b17_things.py.
static func thing(id: String) -> ArrayMesh:
	if _things.is_empty():
		var scene := (load(THINGS) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_things[String(node.name)] = (node as MeshInstance3D).mesh as ArrayMesh
		scene.free()
	return _things[id]


func _ready() -> void:
	add_to_group(&"b17_pit")
	places = Building.read_json(PLACES)
	for row: Array in places.ditches:
		_rings.append(Vector4(row[1], row[2], row[3], row[6]))
		var light := Color(String(row[4])).srgb_to_linear() * float(row[5]) * 4.4
		_colors.append(Vector4(light.r, light.g, light.b, 0))
	_rings.append(Vector4(-10.5, 10.5, -33.0, 17.0))
	_colors.append(Vector4.ZERO)
	var ground := FinaleGround.of(self)
	for model: String in LAND:
		_follow(ground.material_of(model))
	open_well(0.4)
	_add_bridges()
	_add_glow()
	_add_crowds()
	await FloorManager.breathe(self)
	_add_pools()
	_add_fires()
	_add_wings()
	_add_giants()
	_add_others()
	_add_light_and_falls()
	loop("loop_b17_pit", Vector3(0, -8, 45), -8.0, 160.0).play()
	loop("loop_b17_pitch", Vector3(0, -17, 46.5), -4.0, 32.0).play()
	loop("loop_b17_fire", on(50.0, 16.0, -26.0), -6.0, 30.0).play()


## Lead or skin, with as much gilding as `gilt` says.
func stone(color: Color, gilt := 0.0, seen := Vector2.ONE) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = STONE
	FinaleFigures.carve(material)
	material.set_shader_parameter(&"dust", Color(0.3, 0.29, 0.28, 0.12))
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"gilt", gilt)
	material.set_shader_parameter(&"seen", seen)
	_follow(material)
	return material


## The light that comes up out of the well, from 0 to 1.
func open_well(strength: float) -> void:
	var light := WELL.srgb_to_linear() * strength * 3.0
	_colors[-1] = Vector4(light.r, light.g, light.b, 0)
	for material: ShaderMaterial in _lit:
		material.set_shader_parameter(&"ring_color", _colors)


## The horn: those over the pitch leave their places for a while.
func rouse() -> void:
	_rousing = 16.0


## A stone goes into the pitch.
func strike_pitch(at: Vector3) -> void:
	_pitch.set_shader_parameter(&"struck", Vector4(to_global(at).x, 0, to_global(at).z, 0))
	_fell = 0.0


func roused() -> float:
	return _roused


func _process(delta: float) -> void:
	_time += delta
	_rousing = maxf(0.0, _rousing - delta)
	_roused = move_toward(_roused, 1.0 if _rousing > 0.0 else 0.0, delta * 0.4)
	_flames.rotation.y += delta * 0.012
	if _fell < 12.0:
		_fell += delta
		var struck: Vector4 = _pitch.get_shader_parameter(&"struck")
		struck.w = _fell
		_pitch.set_shader_parameter(&"struck", struck)
	for i: int in WINGS.size():
		var row := WINGS[i]
		_flyers[i].rotation.y += delta * float(row[4]) * (1.0 + 1.6 * _roused)
		var body := _flyers[i].get_child(0) as Node3D
		body.position.y = -17.2 + float(row[3]) + 0.7 * sin(_time * 0.5 + i * 2.0) + 2.2 * _roused
		body.rotation.z = 0.16 * sin(_time * 0.37 + i)
	for i: int in range(WINGS.size(), _flyers.size()):
		var up := smoothstep(0.0, 1.0, clampf(_roused * 1.5 - 0.1 * i, 0.0, 1.0))
		var body := _flyers[i].get_child(0) as Node3D
		body.position.y = float(body.get_meta(&"y")) + up * (3.0 + 0.5 * sin(_time * 1.3 + i))
		_flyers[i].rotation.y = 0.35 * up * sin(_time * 0.4 + i * 1.7)


func _follow(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"ring", _rings)
	material.set_shader_parameter(&"ring_color", _colors)
	material.set_shader_parameter(&"pit", global_position)
	_lit.append(material)


func _add_crowds() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 17
	var crowds: Dictionary = places.crowds
	var materials: Dictionary[String, ShaderMaterial] = {}
	for kind: String in crowds:
		var family := kind.trim_prefix("b17_").get_slice("_", 0)
		if not materials.has(family):
			var material := stone(TONES[family])
			material.set_shader_parameter(&"many", true)
			if family in ["mired", "boiled"]:
				material.set_shader_parameter(&"drown", global_position.y + (-7.75 if family == "mired" else -17.1))
			if family == "boiled":
				material.set_shader_parameter(&"sheen", 0.45)
			elif family in ["demon", "serpent"]:
				material.set_shader_parameter(&"sheen", 0.08)
			materials[family] = material
		var cells: Dictionary[String, Array] = {}
		for row: Array in crowds[kind]:
			var at := Vector3(row[0], row[1], row[2])
			var out := Vector2(at.x, at.z).length()
			var turn := rad_to_deg(atan2(at.x, at.z))
			var cell := "far%d" % (floori((turn + 180.0) / 360.0 * SECTORS) % SECTORS)
			for crag: float in CRAGS:
				var off := deg_to_rad(wrapf(turn - crag, -180.0, 180.0)) * out
				if absf(off) < NEAR and (crag == 0.0 or out < 40.0):
					cell = "%d_%d" % [int(crag), floori(off / 16.0)]
			if not cells.has(cell):
				cells[cell] = []
			cells[cell].append([Transform3D(Basis(Vector3.UP, deg_to_rad(row[3])).scaled(Vector3.ONE * float(row[4])), at), Color(row[5], row[6], dice.randf(), 0.0)])
		var serpents := family == "serpent"
		for cell: String in cells:
			if serpents:
				_crowd(thing(kind), cells[cell], materials[family]).visibility_range_end = 60.0
				continue
			var near := cell.begins_with("far")
			var plain := _crowd(FinaleFigures.mesh(kind + "_far"), cells[cell], materials[family])
			if not near:
				plain.visibility_range_begin = PLAINER
				_crowd(FinaleFigures.mesh(kind), cells[cell], materials[family]).visibility_range_end = PLAINER


func _crowd(mesh: Mesh, rows: Array, material: Material) -> MultiMeshInstance3D:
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
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## The bridges of cut stone. Each is carved once and stands over all five crags. The player walks on the first
## and, over the flames, on the second.
func _add_bridges() -> void:
	var paint := FinaleGround.of(self).material_of("b17_bridges").duplicate() as ShaderMaterial
	paint.set_shader_parameter(&"meters", 2.2)
	paint.set_shader_parameter(&"cut", 1.0)
	_follow(paint)
	var ground := StaticBody3D.new()
	add_child(ground)
	for id: String in places.decks:
		var own := CRAGS[1] if id == "flames" else CRAGS[0]
		for plain: String in ["", "_far"]:
			var scene := (load(SPANS % (id + plain)) as PackedScene).instantiate()
			var mesh := (scene.find_child("part_*", true, false) as MeshInstance3D).mesh
			scene.free()
			for i: int in 5:
				if plain == "" and i > 1:
					continue # Nobody comes near those.
				var span := part(mesh, Vector3.ZERO)
				span.rotation.y = deg_to_rad(72.0 * i)
				span.material_override = paint
				span.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if plain == "":
					span.visibility_range_end = PLAIN_SPANS
				elif i < 2:
					span.visibility_range_begin = PLAIN_SPANS
		if id != "cloaks":
			_add_deck(ground, places.decks[id], own)


## Even ground over the steps, and the walls beside it.
func _add_deck(ground: StaticBody3D, line: Array, degrees: float) -> void:
	var turned := Basis(Vector3.UP, deg_to_rad(degrees))
	var faces := PackedVector3Array()
	for i: int in line.size() - 1:
		var a := Vector3(0, line[i][1], line[i][0])
		var b := Vector3(0, line[i + 1][1], line[i + 1][0])
		var w := Vector3(1.7, 0, 0)
		for corner: Vector3 in [a - w, b + w, a + w, a - w, b - w, b + w] as Array[Vector3]:
			faces.append(turned * corner)
		if i < 3 or i > line.size() - 5:
			continue # Open to the bank at its ends.
		for side: float in [-1.6, 1.6]:
			var s := Vector3(side, 0, 0)
			var up := Vector3(0, 0.62, 0)
			for corner: Vector3 in [a + s, b + s, b + s + up, a + s, b + s + up, a + s + up] as Array[Vector3]:
				faces.append(turned * corner)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var solid := CollisionShape3D.new()
	solid.shape = shape
	ground.add_child(solid)


func _add_glow() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 90
	for i: int in places.ditches.size():
		var row := _rings[i]
		var light := _colors[i]
		var color := Color(light.x, light.y, light.z)
		for layer: int in 3:
			var y: float = row.z + [0.5, 1.4, 2.6][layer] * row.w / 4.4
			var grow := 0.25 + 0.2 * layer
			var outs: Array[float] = [row.x + 0.6 - grow, row.x + (row.y - row.x) * 0.3, row.x + (row.y - row.x) * 0.7, row.y - 0.6 + grow]
			for k: int in 3:
				for s: int in STEPS:
					var a := 360.0 / STEPS * s
					var b := 360.0 / STEPS * (s + 1)
					for corner: Vector2 in [Vector2(a, k), Vector2(b, k + 1), Vector2(a, k + 1), Vector2(a, k), Vector2(b, k), Vector2(b, k + 1)] as Array[Vector2]:
						color.a = (1.0 - 0.25 * layer) if corner.y > 0.5 and corner.y < 2.5 else 0.0
						tool.set_color(color)
						tool.add_vertex(on(corner.x, outs[int(corner.y)], y))
	var rings := part(tool.commit(), Vector3.ZERO)
	var material := ShaderMaterial.new()
	material.shader = GLOW
	material.set_shader_parameter(&"strength", 0.024)
	rings.material_override = material
	rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Shafts of light from the hole in the clouds, and three falls down the far cliff.
func _add_light_and_falls() -> void:
	var from := Vector3(-78, 112, -58)
	for row: Array in [[Vector3(-30, -8, -72), 26.0, 0.10], [Vector3(6, -14, -40), 20.0, 0.085], [Vector3(44, -6, -62), 30.0, 0.075], [Vector3(-52, -5, 10), 22.0, 0.07]]:
		var to: Vector3 = row[0]
		var quad := QuadMesh.new()
		quad.size = Vector2(row[1], from.distance_to(to))
		var shaft := part(quad, (from + to) / 2.0)
		var up := (from - to).normalized()
		var toward := (Vector3(-36, 16, 94) - to).slide(up).normalized()
		shaft.basis = Basis(up.cross(toward), up, toward)
		shaft.material_override = _paint_shaft(Color("#a9b6c8"), row[2], 0.0)
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for row: Array in [[171.0, 93.0, 31.0, 13.0, 0.26], [128.0, 93.5, 28.0, 6.0, 0.16], [236.0, 93.5, 29.0, 8.0, 0.18]]:
		var quad := QuadMesh.new()
		quad.size = Vector2(row[3], row[2])
		var fall := part(quad, on(row[0], row[1], float(row[2]) / 2.0 - 1.0))
		fall.rotation.y = deg_to_rad(float(row[0]) + 180.0)
		fall.material_override = _paint_shaft(Color("#c9b3ac"), row[4], 1.0)
		fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _paint_shaft(color: Color, strength: float, water: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHAFT
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"strength", strength)
	material.set_shader_parameter(&"water", water)
	return material


## The surfaces of the second ditch and of the fifth.
func _add_pools() -> void:
	for id: String in ["filth", "pitch"]:
		var row: Array = (places.ditches as Array).filter(func(one: Array) -> bool: return one[0] == id)[0]
		var pool := part(_ring_mesh(float(row[1]) - 0.4, float(row[2]) + 0.4), Vector3(0, float(row[3]) + (0.42 if id == "filth" else 0.05), 0))
		var material := ShaderMaterial.new()
		material.shader = PITCH
		if id == "filth":
			material.set_shader_parameter(&"deep", Color("#1d1a0e"))
			material.set_shader_parameter(&"skin", Color("#4d4526"))
			material.set_shader_parameter(&"boils", 0.35)
			material.set_shader_parameter(&"shine", 0.45)
		else:
			_pitch = material
		_follow(material)
		pool.material_override = material
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ring_mesh(inner: float, outer: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	const STEPS := 120
	for i: int in STEPS:
		var a := 360.0 / STEPS * i
		var b := 360.0 / STEPS * (i + 1)
		for corner: Vector3 in [on(a, inner), on(b, outer), on(a, outer), on(a, inner), on(b, inner), on(b, outer)] as Array[Vector3]:
			tool.add_vertex(corner)
	return tool.commit()


func _add_fires() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 26
	var standing: Array = []
	for i: int in 104:
		var a := i * 360.0 / 104.0 + dice.randf_range(-2.0, 2.0)
		var size := dice.randf_range(2.0, 3.3)
		standing.append([Transform3D(Basis.IDENTITY.scaled(Vector3(size * 0.95, size, 1)), on(a, dice.randf_range(14.6, 18.2), -28.05)), Color(dice.randf(), 0, dice.randf_range(-0.25, 0.25), dice.randf_range(0.7, 1.15))])
	_flames = pivot(Vector3.ZERO)
	var flames := _fire(standing, 1.0)
	remove_child(flames)
	_flames.add_child(flames)
	var soles: Array = []
	for kind: String in places.soles:
		for row: Array in places.crowds[kind]:
			var body := Transform3D(Basis(Vector3.UP, deg_to_rad(row[3])).scaled(Vector3.ONE * float(row[4])), Vector3(row[0], row[1], row[2]))
			for foot: Array in places.soles[kind]:
				var size := dice.randf_range(0.42, 0.62)
				soles.append([Transform3D(Basis.IDENTITY.scaled(Vector3(size * 0.75, size, 1)), body * (Vector3(foot[0], foot[1], foot[2])) + Vector3(0, -0.04, 0)), Color(dice.randf(), 0, 0, dice.randf_range(0.6, 1.0))])
	_fire(soles, 0.9)


func _fire(rows: Array, strength: float) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	quad.center_offset = Vector3(0, 0.5, 0)
	var material := ShaderMaterial.new()
	material.shader = FLAME
	material.set_shader_parameter(&"strength", strength)
	var fires := _crowd(quad, rows, material)
	fires.custom_aabb = AABB(Vector3(-80, -30, -80), Vector3(160, 30, 160))
	return fires


func _add_wings() -> void:
	var black := stone(Color("#1f1d1d"), 0.0, Vector2(1.0, 0.3))
	black.set_shader_parameter(&"rim", 0.35)
	black.set_shader_parameter(&"sheen", 0.06)
	for row: Array in WINGS + PERCHED:
		var arm := pivot(Vector3.ZERO)
		var flies := row in WINGS
		var body := FinaleFigures.one(row[0], black)
		var ground := -10.85 if float(row[2]) > 51.0 else -13.65
		body.position = on(row[1], row[2], -17.2 + float(row[3]) if flies else ground + float(row[3]))
		body.set_meta(&"y", body.position.y)
		body.rotation.y = deg_to_rad(float(row[1]) + (90.0 if float(row[4]) > 0.0 else -90.0)) if flies else deg_to_rad(float(row[4]))
		body.scale = Vector3.ONE * float(row[5])
		arm.add_child(body)
		_flyers.append(arm)


func _add_giants() -> void:
	var gray := stone(Color("#4d5158"), 0.0, Vector2(0.45, 0.0))
	gray.set_shader_parameter(&"rim", 1.0)
	gray.set_shader_parameter(&"sheen", 0.05)
	gray.set_shader_parameter(&"grains", 5.0)
	var lamp := OmniLight3D.new() # On the last gate, whose face would be black.
	lamp.position = on(68.0, 12.6, -20.4)
	lamp.light_color = Color("#9db4cc")
	lamp.light_energy = 2.2
	lamp.omni_range = 7.5
	add_child(lamp)
	for row: Array in GIANTS:
		var giant := FinaleFigures.one(row[0], gray)
		giant.position = on(row[1], row[2], -26.2 if float(row[3]) > 15.0 else -28.0)
		giant.rotation.y = deg_to_rad(float(row[1]) + 180.0) # Toward the last crag, over the well.
		giant.scale = Vector3.ONE * float(row[3])
		add_child(giant)
	for i: int in 4:
		var wide := 9.6 - i * 0.3
		_mist(Vector3(0, -24.2 - i * 1.7, 0), wide, Color("#56606a"), 0.34)


func _mist(at: Vector3, wide: float, color: Color, strength: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * wide * 2.0
	var sheet := part(plane, at)
	var material := ShaderMaterial.new()
	material.shader = MIST
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"strength", strength)
	material.set_shader_parameter(&"wide", wide)
	sheet.material_override = material
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Caiaphas across the road, and those of the last ditches on the bank of the well.
func _add_others() -> void:
	var pale := stone(Color("#857a6c"), 0.0, Vector2(0.5, 0.8))
	var staked := FinaleFigures.one("b17_staked", pale)
	# On a slab that leans toward the road, his feet to it. The monks go by below him.
	staked.basis = Basis(Vector3.UP, deg_to_rad(STAKED.x + 180.0)) * Basis(Vector3.RIGHT, 0.346) * Basis.from_scale(Vector3.ONE * 1.5)
	staked.position = on(STAKED.x, STAKED.y, -17.5) - staked.basis.y * 0.065 # His back rests on it.
	add_child(staked)
	var under := PlaneMesh.new()
	under.size = Vector2(1.9, 2.4)
	var shade := MeshInstance3D.new()
	shade.mesh = under
	var dark := ShaderMaterial.new()
	dark.shader = UNDER
	shade.material_override = dark
	shade.position.y = 0.085
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	staked.add_child(shade)
	var gray := stone(Color("#8d8c8c"), 0.0, Vector2(0.8, 0.4))
	for row: Array in [["b17_leaning", 46.0, 11.4, 100.0], ["b17_leaning", 43.9, 11.4, 280.0]]:
		var one := FinaleFigures.one(row[0], gray)
		one.position = on(row[1], row[2], -23.22)
		one.rotation.y = deg_to_rad(row[3])
		add_child(one)
