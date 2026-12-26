class_name D88Pond
extends FinaleAct
## Mercury: a pond without a breath on it, under a dome of silver. Whoever kneels at its edge and keeps still
## sees lights turn far down in the water and come, "as in a fish-pond which is pure and tranquil". First one,
## then ten, then hundreds. They circle, and lay themselves in a path over the water. Moving only makes them
## wait. Anywhere along the edge will do, and the path starts there.
##
## The pond is a mirror because all that stands around it is drawn a second time, upside down below the water:
## `mirror()` does that. d88_mirror.gdshaderinc turns such a copy back for its light. `ring()` sends a ring
## over the pond, which bends what it mirrors.
##
## `at(turn, r, y)` is a place in the hall by the compass: 0 is north, 90 east.

const WATER := -0.5 # These are the same as in tools/finale/land/d88.py.
const SHORE := 17.75
const WALL := 26.35
const KNEEL := 17.3
const ISLAND := 4.1
const COPY_DETAIL := 0.3 # The copies in the water take plainer meshes sooner than the hall does.
const LENGTH := 47.0 ## Seconds on the knees until the path is whole.
const PATH_FROM := 29.0 # Of those, when the first stone is laid, and how long until the next.
const PATH_EACH := 0.68
const STONES := 24
const TO_EACH := 13 # Lights that lie on each stone.
const LIGHTS := STONES * TO_EACH + 28 # The last ones stay in the depth.
const FIRST := 1.0 # When the first light starts to come.
const LAY := 2.2 # Seconds from the circle to a stone.
const RINGS := 16
const LOW := 1.25 # The eyes are this high over the feet, at most, on the knees.
const LAND := "res://art/models/finale_rock/%s.glb"
const STONE := preload("res://game/props/finale/paradiso/d88_stone.gdshader")
const DOME := preload("res://game/props/finale/paradiso/d88_dome.gdshader")
const POND := preload("res://game/props/finale/paradiso/d88_water.gdshader")
const PATH := preload("res://game/props/finale/paradiso/d88_path.gdshader")
const SHAFT := preload("res://game/props/finale/paradiso/d88_shaft.gdshader")
const BEYOND := preload("res://game/props/finale/paradiso/d88_beyond.gdshader")
const SINKING := preload("res://game/props/finale/paradiso/d88_sinking.gdshader")
const MARBLE := "res://art/textures/hotel_marble_white/%s.jpg"
const ENGRAVED := "res://art/pictures/paradiso/d88_engraved.png"
const SILVER := Vector2(1, 0)
const GOLD := Vector2(1, 1)

## How far the lights have come, in seconds. It only grows while somebody kneels and is still.
var progress := 0.0
var is_kneeling := false
## Where the player knelt, by the compass.
var turn := 180.0
## Turns the great rings behind the gate, in radians. The armillary on the shore works them.
var heaven := 0.0

var _time := 0.0
var _still := 0.0
var _was_low := false
var _now_ring := 0
var _ring_data := PackedVector4Array()
var _breath := 1.0
var _glow := 0.0
var _water: ShaderMaterial
var _dome: ShaderMaterial
var _paints: Dictionary[String, ShaderMaterial] = {}
var _models: Dictionary[String, Node] = {}
var _mirror: Node3D
var _lights: FinaleSouls
var _own: Array[Vector4] = [] # Of each light: when it comes, how long it takes, how far out it circles, and where.
var _from: Array[Vector3] = []
var _middle := Vector3.ZERO # Where they circle.
var _stones: MultiMeshInstance3D
var _solids: Array[CollisionShape3D] = []
var _laid := 0
var _warm: Array[float] = []
var _on_stone := -1
var _shaft: Node3D
var _shaft_paint: ShaderMaterial
var _specks: ShaderMaterial
var _wheels: Array[Array] = [] # Pairs of a ring and its copy, and how fast it goes.
var _spun := 0.0
var _hush: AudioStreamPlayer3D
var _pad: AudioStreamPlayer3D
var _path_from := 0
var _was_wading := Vector3.INF


static func of(node: Node) -> D88Pond:
	return FinaleAct.here(node) as D88Pond


static func at(turn_: float, r: float, y := 0.0) -> Vector3:
	var a := deg_to_rad(turn_)
	return Vector3(sin(a) * r, y, -cos(a) * r)


func focus() -> Vector3:
	if is_kneeling or progress > 0.0:
		return to_global(at(turn, KNEEL - 2.5, WATER - 0.4))
	return to_global(at(180.0, KNEEL, WATER + 0.4))


func capture() -> Dictionary:
	return {"turn": turn}


func restore(state: Dictionary) -> void:
	turn = state.get("turn", 180.0)
	if is_done():
		_lay_out()
		_lay_all()


# What can be seen ------------------------------------------------------------

func _build() -> void:
	remember()
	_mirror = Node3D.new()
	_mirror.name = "Mirror"
	_mirror.position.y = WATER * 2.0
	_mirror.scale.y = -1.0
	add_child(_mirror)
	_raise_dome()
	_line_shore()
	_fill_niches()
	_raise_rings()
	_plant()
	_fill_pond()
	_light_kneeling_place()
	_lay_out()
	_wake_lights()
	add_child(FinaleMotes.new())
	_pad = loop("loop_d88_pond", Vector3(0, 3, 0), -13.0, 80.0)
	_pad.play()
	_hush = loop("loop_d88_near", at(180.0, 12.0, 0.5), -60.0, 60.0)
	_hush.play()
	FloorManager.when_complete(_dress_gates)
	player().stepped.connect(_on_step)


## One part of a carved model. `d88_stone` colors it by its points, and `reads` is explained there.
func piece(model: String, part_: String) -> Mesh:
	if not _models.has(model):
		_models[model] = (load(LAND % model) as PackedScene).instantiate()
	return (_models[model].get_node(NodePath(part_)) as MeshInstance3D).mesh


func paint(id: String, values: Dictionary = {}) -> ShaderMaterial:
	if not _paints.has(id):
		var material := ShaderMaterial.new()
		material.shader = STONE
		_dye(material)
		for value: String in values:
			material.set_shader_parameter(value, values[value])
		if values.get("carved", false):
			FinaleFigures.carve(material)
			material.set_shader_parameter(&"dust", Color.TRANSPARENT)
			material.set_shader_parameter(&"pits", 0.25)
			material.set_shader_parameter(&"grime", 0.6)
		_paints[id] = material
	return _paints[id]


func _dye(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"rock_color", load(MARBLE % "color"))
	material.set_shader_parameter(&"rock_normal", load(MARBLE % "normal"))
	material.set_shader_parameter(&"water", global_position.y + WATER)


func show_piece(mesh: Mesh, where: Transform3D, material: Material, under: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = where
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(node)
	return node


## Shows a thing and its copy in the water. `plain` is a simpler mesh for the copy.
func mirror(mesh: Mesh, where: Transform3D, material: Material, plain: Mesh = null) -> Array[Node3D]:
	var both: Array[Node3D] = [show_piece(mesh, where, material), show_piece(plain if plain != null else mesh, where, material, _mirror)]
	(both[0] as GeometryInstance3D).lod_bias = 0.65
	(both[1] as GeometryInstance3D).lod_bias = COPY_DETAIL
	return both


## A crowd of one mesh, and its copy.
func _many(mesh: Mesh, places: Array[Transform3D], material: Material, plain: Mesh = null) -> void:
	for copy: bool in [false, true]:
		var crowd := MultiMesh.new()
		crowd.transform_format = MultiMesh.TRANSFORM_3D
		crowd.mesh = plain if copy and plain != null else mesh
		crowd.instance_count = places.size()
		for i: int in places.size():
			crowd.set_instance_transform(i, places[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = crowd
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.lod_bias = COPY_DETAIL if copy else 0.65
		(_mirror if copy else self as Node3D).add_child(node)


## Standing in the hall and looking at its middle, or away from it with `out`.
static func facing(turn_: float, r: float, y := 0.0, scale_ := 1.0, more := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(-turn_ + more)).scaled(Vector3.ONE * scale_), at(turn_, r, y))


func _raise_dome() -> void:
	_dome = ShaderMaterial.new()
	_dome.shader = DOME
	_dome.set_shader_parameter(&"engraved", load(ENGRAVED))
	_dome.set_shader_parameter(&"water", global_position.y + WATER)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 96
	var rows := 24
	for j: int in rows:
		for i: int in around:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				var up := lerpf(deg_to_rad(17.6), PI / 2.0, (j + corner.y) / float(rows))
				tool.set_normal(Vector3.DOWN)
				tool.add_vertex(at((i + corner.x) * 360.0 / around, cos(up) * 28.75, sin(up) * 28.75 + WATER))
	mirror(tool.commit(), Transform3D.IDENTITY, _dome)


func _line_shore() -> void:
	var ground := FinaleGround.of(self)
	for model: String in ["d88_shore", "d88_drum", "d88_kneel", "d88_island"]:
		var material := ground.material_of(model)
		_dye(material)
		material.set_shader_parameter(&"shore", model != "d88_drum")
		if model != "d88_drum":
			material.set_shader_parameter(&"lapis", Color("#3059bd"))
		_models[model] = (load(LAND % model) as PackedScene).instantiate()
		for node: Node in _models[model].get_children():
			if node is MeshInstance3D and node.name != &"solid":
				show_piece((node as MeshInstance3D).mesh, Transform3D.IDENTITY, material, _mirror).lod_bias = COPY_DETAIL
	var plain := paint("land")
	for i: int in 15:
		mirror(piece("d88_frieze", "part_%d" % i), Transform3D.IDENTITY, plain, piece("d88_frieze", "far_%d" % i))
	mirror(piece("d88_throne", "fine"), Transform3D.IDENTITY, plain, piece("d88_throne", "plain"))
	var solid := CollisionShape3D.new()
	solid.shape = piece("d88_throne", "solid").create_trimesh_shape()
	add_child(solid)


func _fill_niches() -> void:
	var plain := paint("land")
	var bays: Array[Transform3D] = []
	for k: int in range(2, 47):
		bays.append(Transform3D(Basis(Vector3.UP, deg_to_rad(-7.5 * k)), Vector3.ZERO))
		if bays.size() == 5:
			_many(piece("d88_bay", "fine"), bays, plain, piece("d88_bay", "plain"))
			bays = []
	# Those who were active for fame and honor stand in every second niche.
	var people := paint("people", {"reads": 2, "carved": true, "whole": SILVER, "loose": true})
	var who: Array[String] = ["d88_emperor", "d88_lawgiver", "d88_soldier", "d88_lady"]
	for k: int in range(3, 46, 2): # Each by itself, so that those far off can be plainer.
		var name_of := who[((k - 3) / 2) % who.size()]
		mirror(FinaleFigures.mesh(name_of), facing(7.5 * k, WALL + 0.42, 0.6, 1.1, 8.0 * sin(k * 1.7)), people, piece("d88_people", name_of.trim_prefix("d88_")))
	mirror(FinaleFigures.mesh("d88_justinian"), facing(0.0, WALL + 0.68, 1.24, 2.25), paint("justinian", {"reads": 2, "carved": true, "whole": SILVER, "loose": true, "silver": Color("#e6e2d6")}), piece("d88_people", "justinian"))
	var name_ := words("CAESAR I WAS, AND AM JUSTINIAN", 0.2, at(0.0, WALL - 1.15, 0.83), Color("#ffc870"), "garamond")
	name_.shaded = false
	var romeo := facing(74.0, 23.0, 0.0, 1.06)
	mirror(FinaleFigures.mesh("d88_romeo"), romeo, paint("romeo", {"reads": 2, "carved": true, "whole": Vector2(0, 0), "loose": true, "stone": Color("#b9c4ba")}), piece("d88_people", "romeo"))
	_solid_post(romeo.origin, 0.34, 1.8)


func _solid_post(where: Vector3, r: float, high: float) -> void:
	var node := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = high
	node.shape = shape
	node.position = where + Vector3.UP * high / 2.0
	add_child(node)


## The circles behind the gate stand in the water to their middles, and the pond makes them whole.
func _raise_rings() -> void:
	var gold := paint("rings", {"loose": true, "cut_by_water": true, "glow": Color(0.09, 0.075, 0.05)})
	var heart := Vector3(0, WATER, -2.7)
	var deeper := 0.0
	for entry: Array in [["ring_a", 0.0], ["ring_b", -0.02], ["ring_c", 0.03], ["ring_d", -0.008]]:
		_wheels.append([mirror(piece("d88_rings", entry[0]), Transform3D(Basis.IDENTITY, heart + Vector3(0, 0, -deeper)), gold), float(entry[1])])
		deeper += 0.16
	_wheels.append([mirror(piece("d88_rings", "epicycle"), Transform3D.IDENTITY, gold), 0.0])
	_wheels.append([mirror(piece("d88_rings", "mercury"), Transform3D.IDENTITY, gold), 0.0])
	var eagle := paint("eagle", {"loose": true, "glow": Color(0.06, 0.05, 0.035)})
	mirror(piece("d88_eagle", "fine"), Transform3D(Basis.from_scale(Vector3.ONE * 1.12), Vector3(0, WATER + 4.55 + 1.19, -2.68)), eagle, piece("d88_eagle", "plain"))
	_turn_rings(0.0)


func _turn_rings(delta: float) -> void:
	_spun += delta
	var heart := Vector3(0, WATER, -2.7)
	var ride := 0.75 + heaven + _spun * 0.03
	for i: int in _wheels.size():
		var spin := heaven * float([0.0, -0.6, 1.0, -0.25, 0.0, 0.0][i]) + _spun * float(_wheels[i][1])
		var where := Transform3D(Basis(Vector3.BACK, -spin), heart + Vector3(0, 0, -0.16 * i))
		var hub := heart + Vector3(sin(ride) * 7.8, cos(ride) * 7.8, -0.26)
		if i == 4:
			where = Transform3D(Basis(Vector3.BACK, -ride * 4.14), hub)
		elif i == 5:
			where = Transform3D(Basis.IDENTITY, hub + Vector3(sin(ride * 4.14), cos(ride * 4.14), 0.02) * 1.35)
		for node: Node3D in _wheels[i][0]:
			node.transform = where


func _plant() -> void:
	var material := paint("plants", {"loose": true, "stone": Color("#5f8a68"), "silver": Color("#b9d2bd"), "lapis": Color(1.7, 1.58, 1.68), "laid": 0.0})
	var dice := RandomNumberGenerator.new()
	dice.seed = 88
	for kind: String in ["reeds_a", "reeds_b", "lily_a", "lily_b"]:
		var quarters: Array[Array] = [[], [], [], []]
		var is_lily := kind.begins_with("lily")
		for clump: float in ([22.0, 58.0, 101.0, 147.0, 208.0, 247.0, 291.0, 338.0] as Array[float]):
			for i: int in (2 if is_lily else 3):
				var turn_ := clump + dice.randf_range(-7.5, 7.5)
				var r := dice.randf_range(14.2, 16.6) if is_lily else dice.randf_range(16.7, 17.5)
				if absf(turn_ - 180.0) < 17.0:
					continue
				var place := Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.85, 1.2)), at(turn_, r, WATER))
				quarters[floori(fposmod(turn_, 360.0) / 90.0)].append(place)
		for quarter: Array in quarters:
			var places: Array[Transform3D] = []
			places.assign(quarter)
			if not places.is_empty():
				_many(piece("d88_reeds", kind), places, material)


func _fill_pond() -> void:
	_ring_data.resize(RINGS)
	_water = ShaderMaterial.new()
	_water.shader = POND
	_water.render_priority = -10
	_water.set_shader_parameter(&"rings", _ring_data)
	var disc := show_piece(_disc(SHORE + 0.02, 64), Transform3D(Basis.IDENTITY, Vector3(0, WATER, 0)), _water)
	disc.sorting_offset = -100.0


func _disc(r: float, sides: int) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in sides:
		for corner: Vector3 in [Vector3.ZERO, at(i * 360.0 / sides, r), at((i + 1) * 360.0 / sides, r)] as Array[Vector3]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corner)
	return tool.commit()


## The place to kneel: a tongue of stone with two worn hollows, and light that falls on it.
func _light_kneeling_place() -> void:
	_shaft = pivot(at(180.0, KNEEL, WATER))
	_shaft_paint = ShaderMaterial.new()
	_shaft_paint.shader = SHAFT
	_shaft_paint.set_shader_parameter(&"strength", 0.7)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.35
	cone.bottom_radius = 1.5
	cone.height = 13.0
	cone.radial_segments = 40
	cone.cap_top = false
	cone.cap_bottom = false
	var light := part(cone, Vector3(0, 6.5, 0), _shaft)
	light.material_override = _shaft_paint
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_specks = ShaderMaterial.new()
	_specks.shader = SINKING
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	many.mesh = quad
	many.instance_count = 150
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i: int in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	many.custom_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 10, 6))
	var specks := MultiMeshInstance3D.new()
	specks.multimesh = many
	specks.material_override = _specks
	specks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shaft.add_child(specks)


## Gives the gates this level's stone, and stands them in the mirror too.
func _dress_gates() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"finale_gates"):
		var gate := node as FinaleGate
		var material := paint("gate", {"reads": 1, "loose": true, "cut_by_water": true, "lapis": Color("#22418f")})
		for found: Node in gate.find_children("*", "MeshInstance3D", true, false):
			var stone_ := found as MeshInstance3D
			if stone_.mesh is QuadMesh: # What is seen in the doorway.
				var beyond := ShaderMaterial.new()
				beyond.shader = BEYOND
				beyond.set_shader_parameter(&"color", Color("#ffd9b0") if gate.is_way_on() else Color("#c9d8ee"))
				beyond.set_shader_parameter(&"strength", 1.0 if gate.is_way_on() else 0.45)
				stone_.material_override = beyond
				show_piece(stone_.mesh, global_transform.affine_inverse() * stone_.global_transform, beyond, _mirror)
				continue
			stone_.material_override = material
			var copy := show_piece(stone_.mesh, global_transform.affine_inverse() * stone_.global_transform, material, _mirror)
			if stone_.get_parent() != gate: # The slab, which sinks.
				_slabs.append([stone_, copy])

var _slabs: Array[Array] = []


# The lights ------------------------------------------------------------------

func _wake_lights() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1088
	var places: Array[Vector3] = []
	for i: int in LIGHTS:
		var a := dice.randf() * TAU
		var r := sqrt(dice.randf()) * 14.0
		var start := Vector3(cos(a) * r, -dice.randf_range(8.0, 21.0), sin(a) * r)
		_from.append(start)
		places.append(start)
		var when := FIRST
		if i > 0 and i < 10:
			when = 7.5 + (i - 1) * 0.75
		elif i >= 10:
			when = 13.0 + 11.0 * pow((i - 10) / float(LIGHTS - 10), 0.6)
		_own.append(Vector4(when, dice.randf_range(5.5, 8.0), 0.55 + 3.9 * pow(dice.randf(), 0.8), dice.randf() * TAU))
	_lights = FinaleSouls.crowd(places, Color("#ffe3ac"), 0.42, 88)
	_lights.value(&"rays", 0.35)
	_lights.value(&"ring", 0.25)
	_lights.value(&"drift", 0.02)
	_lights.value(&"least", 0.0035)
	_lights.roam(Vector3(0, -8, 0), 40.0)
	add_child(_lights)
	# A few are in the air, under the dome, and in the water below it.
	var high: Array[Vector3] = []
	for i: int in 34:
		high.append(at(dice.randf() * 360.0, dice.randf_range(6.0, 23.0), dice.randf_range(8.5, 17.0)))
	add_child(FinaleSouls.crowd(high, Color("#ffd998"), 0.5, 3))
	for i: int in high.size():
		high[i].y = 2.0 * WATER - high[i].y
	var below := FinaleSouls.crowd(high, Color("#d9c9a0"), 0.5, 3)
	below.value(&"energy", 1.0)
	add_child(below)
	_place_lights(0.0)


## Where one of them is when it circles, near the top of the water.
func _circling(i: int) -> Vector3:
	var own := _own[i]
	var speed := 0.62 / sqrt(own.z)
	var a := own.w + _time * speed + 0.25 * sin(_time * 0.7 + own.w * 5.0)
	var r := own.z * (1.0 + 0.10 * sin(_time * 0.5 + own.w * 3.0))
	return _middle + Vector3(cos(a) * r, -0.10 - 0.42 * own.z - 0.18 * sin(_time * 0.8 + own.w * 7.0), sin(a) * r)


func _place_lights(_delta: float) -> void:
	for i: int in LIGHTS:
		var own := _own[i]
		var start := _from[i]
		var wheel := Vector3(start.x, 0, start.z).rotated(Vector3.UP, _time * 0.03)
		var where := Vector3(wheel.x, start.y + 0.4 * sin(_time * 0.3 + own.w), wheel.z)
		var bright := 0.20 + 0.10 * sin(_time * 0.7 + own.w * 4.0)
		var came := clampf((progress - own.x) / own.y, 0.0, 1.0)
		var stone := i / TO_EACH
		var fades := i >= STONES * TO_EACH
		if fades:
			came = minf(came, 0.62)
		if came > 0.0:
			var eased := came * came * (3.0 - 2.0 * came)
			var goal := _circling(i)
			if i == 0: # The first comes right up to the one who kneels, and looks.
				goal = goal.lerp(at(turn, KNEEL - 1.9, WATER + 0.02), smoothstep(6.0, 7.5, progress) * (1.0 - smoothstep(12.5, 15.0, progress)))
			# They come round in a wide turn, as fish do.
			var side := (goal - where).cross(Vector3.UP).normalized() * sin(eased * PI) * (2.6 if i % 3 else -1.8)
			where = where.lerp(goal, eased) + side
			bright = lerpf(bright, 0.9 if i < 10 else 0.42, eased)
		var lay := clampf((progress - PATH_FROM - (stone * PATH_EACH) - 0.02 * (i % TO_EACH)) / LAY, 0.0, 1.0)
		if lay > 0.0 and not fades:
			var eased := lay * lay * (3.0 - 2.0 * lay)
			where = where.lerp(_slot(stone, i % TO_EACH), eased) + Vector3.UP * sin(eased * PI) * 0.35
			bright = lerpf(bright, 0.11 if i % TO_EACH else 0.26, eased)
		var deep := maxf(WATER - where.y, 0.0)
		_lights.put(i, where, lerpf(0.42 if i < 10 else 0.27, 0.14 if i % TO_EACH else 0.3, lay))
		_lights.tint(i, Color("#ffe3ac").lerp(Color("#8fb4ff"), clampf(deep / 13.0, 0.0, 0.85)), bright * (1.0 / (1.0 + deep * 0.05)))


# The path --------------------------------------------------------------------

## Where a stone lies: from the player's edge to the island, in a long bend.
func stone_at(i: int) -> Vector3:
	var t := i / float(STONES - 1)
	var way := at(turn, 1.0)
	var side := way.cross(Vector3.UP)
	return way * lerpf(16.0 if absf(turn - 180.0) < 6.0 else 17.0, ISLAND + 0.45, t) + side * sin(t * TAU) * 1.15 * sin(t * PI) + Vector3.UP * WATER


func _slot(stone: int, i: int) -> Vector3:
	var a := TAU * i / float(TO_EACH - 1) + stone * 0.4
	return stone_at(stone) + (Vector3(0, 0.05, 0) if i == 0 else Vector3(cos(a) * 0.415, 0.035, sin(a) * 0.415))


func _lay_out() -> void:
	if _stones == null:
		var crowd := MultiMesh.new()
		crowd.transform_format = MultiMesh.TRANSFORM_3D
		crowd.use_custom_data = true
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * 1.16
		crowd.mesh = plane
		crowd.instance_count = STONES
		_stones = MultiMeshInstance3D.new()
		_stones.multimesh = crowd
		_stones.custom_aabb = AABB(Vector3(-18, -1, -18), Vector3(36, 1, 36))
		var material := ShaderMaterial.new()
		material.shader = PATH
		material.render_priority = -5
		_stones.material_override = material
		_stones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_stones)
		for i: int in STONES:
			var solid := CollisionShape3D.new()
			var shape := ConvexPolygonShape3D.new() # With slopes, so that nobody who steps off is stuck beside it.
			var points := PackedVector3Array()
			for k: int in 10:
				var a := TAU * k / 10.0
				points.append(Vector3(cos(a) * 0.66, 0.0, sin(a) * 0.66))
				points.append(Vector3(cos(a) * 1.75, -0.46, sin(a) * 1.75))
			shape.points = points
			solid.shape = shape
			solid.disabled = true
			add_child(solid)
			_solids.append(solid)
			_warm.append(0.0)
	for i: int in STONES:
		_stones.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 0.4), stone_at(i) + Vector3.UP * 0.012))
		_stones.multimesh.set_instance_custom_data(i, Color(0, 0, fposmod(i * 0.618, 1.0), 0))
		_solids[i].position = stone_at(i) + Vector3.UP * 0.02


func _lay_all() -> void:
	progress = LENGTH
	_laid = STONES
	for solid: CollisionShape3D in _solids:
		solid.disabled = false
	_middle = at(turn, KNEEL - 3.0, WATER)
	_place_lights(0.0)
	_dome.set_shader_parameter(&"lit", 20.0)
	_dome.set_shader_parameter(&"traced", 1.0)
	_shaft_paint.set_shader_parameter(&"strength", 0.35)


func _show_done() -> void:
	_lay_all()


# What happens ----------------------------------------------------------------

## Sends a ring over the pond from a place on it.
func ring(where: Vector3, strength := 1.0) -> void:
	_ring_data[_now_ring] = Vector4(global_position.x + where.x, global_position.z + where.z, _time, strength * 0.075)
	_now_ring = (_now_ring + 1) % RINGS
	_water.set_shader_parameter(&"rings", _ring_data)


## The rings of the dome shine for a moment, one after another.
func flash(seconds := 5.0) -> void:
	create_tween().tween_method(func(lit: float) -> void: _dome.set_shader_parameter(&"lit", lit), 0.0, 20.0 if is_done() else 11.0, seconds)


func _physics_process(delta: float) -> void:
	_time += delta
	var here := player_at()
	var r := Vector2(here.x, here.z).length()
	var walks := Vector2(player().velocity.x, player().velocity.z).length()
	var is_low := player().camera.global_position.y - player().global_position.y < LOW
	var by_water := r < 19.3 and r > 14.5
	_still = _still + delta if is_low and by_water and walks < 0.25 and player().station == null else 0.0
	is_kneeling = _still > 0.35
	if is_done():
		is_kneeling = false
	else:
		_ask(by_water, is_low)
		_come(delta)
		if r < 15.6 and here.y < 1.0: # The pond turns back who wades out into it.
			var out := Vector3(here.x, 0, here.z).normalized() if r > 0.1 else Vector3.BACK
			player().move_and_collide(global_basis * out * minf((15.6 - r) * 3.0, 3.4) * delta)
	if here.y < -6.0:
		player().place(to_global(at(turn, KNEEL + 1.2, 0.1)))
	_tread(here, delta)


## A word about the key, once somebody is at the edge.
func _ask(by_water: bool, is_low: bool) -> void:
	var wanted := by_water and not is_low and player().station == null
	if wanted != _asks:
		_asks = wanted
		say("[Ctrl]  Kneel" if wanted else "")

var _asks := false


func _come(delta: float) -> void:
	if is_kneeling:
		var here := player_at()
		if progress < PATH_FROM - 1.5: # After that the path is on its way from where it began.
			var now := fposmod(rad_to_deg(atan2(here.x, -here.z)), 360.0)
			if absf(angle_difference(deg_to_rad(now), PI)) < deg_to_rad(5.5):
				now = 180.0
			if absf(angle_difference(deg_to_rad(now), deg_to_rad(turn))) > 0.02:
				turn = now
				_lay_out()
		var was := progress
		progress = minf(progress + delta, LENGTH)
		_tell(was)
	var goal := at(turn, KNEEL - 3.2, WATER)
	_middle = goal if progress < FIRST + 0.5 else _middle.lerp(goal, 1.0 - exp(-0.6 * delta))
	if progress >= LENGTH and not is_done():
		finish()


## What changes at each moment of it.
func _tell(was: float) -> void:
	var passes := func(moment: float) -> bool: return was < moment and progress >= moment
	if passes.call(0.05):
		sound("d88_hush", at(turn, KNEEL - 2.0, WATER), -10.0)
	if passes.call(7.4): # The first one is there.
		ring(at(turn, KNEEL - 1.9), 0.8)
		sound("d88_touch_0", at(turn, KNEEL - 1.9, WATER), -8.0)
	for i: int in range(1, 10):
		if passes.call(_own[i].x + _own[i].y):
			var where := _circling(i)
			ring(where, 0.45)
			sound("d88_touch_%d" % (i % 5), Vector3(where.x, WATER, where.z), -13.0)
	for i: int in 9: # Then too many to hear each.
		if passes.call(17.5 + i * 1.25):
			var where := _circling(10 + i * 7)
			ring(where, 0.35)
			sound("d88_touch_%d" % (i * 3 % 5), Vector3(where.x, WATER, where.z), -16.0)
	if progress > 18.0: # Their light climbs up into the dome.
		_dome.set_shader_parameter(&"traced", smoothstep(18.0, 46.0, progress))
	while _laid < STONES and progress >= PATH_FROM + _laid * PATH_EACH + LAY * 0.75:
		var where := stone_at(_laid)
		_solids[_laid].disabled = false
		ring(where, 0.5)
		sound("d88_stone_%d" % (_laid % 8), where, -9.0)
		_laid += 1


## Steps on the path warm the stone under them, and each sends one ring.
func _tread(here: Vector3, delta: float) -> void:
	var on := -1
	if here.y < WATER + 0.25 and here.y > WATER - 0.2:
		for i: int in _laid:
			var to := stone_at(i)
			if Vector2(here.x - to.x, here.z - to.z).length() < 0.42:
				on = i
	if on != _on_stone:
		_on_stone = on
		if on >= 0:
			ring(stone_at(on), 1.0)
			sound("d88_stone_%d" % (on % 8), stone_at(on), -13.0)


func _on_step(_speed: float) -> void:
	var here := player_at()
	if here.y < WATER - 0.05 and Vector2(here.x, here.z).length() < 18.2:
		ring(here, 0.8)
		sound("deep_wade", Vector3(here.x, WATER, here.z), -14.0, randf_range(1.1, 1.3))


func _process(delta: float) -> void:
	_turn_rings(delta * (1.0 if is_done() else smoothstep(24.0, 40.0, progress)))
	_breath = move_toward(_breath, 0.0 if is_kneeling or is_done() else 1.0, delta * 0.4)
	_glow = move_toward(_glow, smoothstep(12.0, 27.0, progress) * (0.35 if is_done() else 1.0 - 0.5 * smoothstep(34.0, 46.0, progress)), delta * 0.5)
	_water.set_shader_parameter(&"now", _time)
	_water.set_shader_parameter(&"breath", _breath)
	_water.set_shader_parameter(&"glow", _glow)
	_water.set_shader_parameter(&"glow_at", to_global(_middle))
	_specks.set_shader_parameter(&"strength", 0.4 if is_done() else 1.0)
	_hush.volume_db = lerpf(_hush.volume_db, -14.0 if is_kneeling else -60.0, 1.0 - exp(-1.2 * delta))
	for i: int in STONES:
		var laid := clampf((progress - PATH_FROM - i * PATH_EACH - LAY * 0.6) / 1.4, 0.0, 1.0)
		_warm[i] = move_toward(_warm[i], 1.0 if i == _on_stone else 0.0, delta * (6.0 if i == _on_stone else 0.5))
		_stones.multimesh.set_instance_custom_data(i, Color(laid, _warm[i], fposmod(i * 0.618, 1.0), 0))
	for pair: Array in _slabs:
		(pair[1] as Node3D).transform = global_transform.affine_inverse() * (pair[0] as Node3D).global_transform
	if progress > 0.0 or player_at().length() < 40.0:
		_place_lights(delta)


func finish() -> void:
	super()
	flash(8.0)
	sound("d88_dome", Vector3(0, 12, 0), -4.0)
	create_tween().tween_property(_shaft_paint, "shader_parameter/strength", 0.35, 4.0)


func _exit_tree() -> void:
	for model: String in _models:
		_models[model].free()
	_models.clear()
