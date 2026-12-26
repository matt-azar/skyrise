class_name P85Orchard
extends Prop
## Everything on the sixth terrace that only stands there: the fruit trees, Dante's tree, grass and
## flowers, herbs on the rock, the marble, and the starved who lift their hands.

const GRASS := preload("res://game/props/finale/purgatorio/p85_grass.gdshader")
const WATER := preload("res://game/props/finale/purgatorio/p85_water.gdshader")
const FAR_TREE := preload("res://game/props/finale/purgatorio/p85_far_tree.gdshader")
const SPREAD := {"apple": "apple", "orange": "orange", "pomegranate": "pomegranate", "fig": "fig", "old": "apple"} ## The fruit of each kind.
const FAR := 8.5 ## Where plainer leaves take over.
const FAR_LOW := 5.0 ## The same on Low.
const DANTE_FAR := 17.0
const DANTE_FAR_LOW := 8.0
const PATCH := 7.0 ## Grass is drawn by the patch.
const GRASS_NEAR := 6.5
const GRASS_ENDS := 26.0
const GRASS_NEAR_LOW := 3.0
const FLOWERS_END := GRASS_ENDS * 0.6
const FLOWERS_END_LOW := 11.0
const FRUIT_ENDS_LOW := 30.0 ## Smaller than a dot from there.
const PETALS: Array[Color] = [Color("#f4ecd8"), Color("#8a6fc0"), Color("#d8442c"), Color("#f0c23a")]
const TRUNKS := {"apple": 0.2, "orange": 0.16, "pomegranate": 0.17, "fig": 0.18, "old": 0.52, "dante": 0.33}

var leaves: Dictionary[String, ShaderMaterial] = {} ## By kind.
var fruit: Dictionary[String, ShaderMaterial] = {}
var begging: Array[MeshInstance3D] = []
var pool: ShaderMaterial
var forese: MeshInstance3D
var basins: Array[ShaderMaterial] = [] ## The water in each.

var _data: Dictionary
var _ranges: Array[Array] = [] # What is drawn, from where and to where on High, and the same on Low.
var _crowds: Array[MultiMeshInstance3D] = [] # Of which Low draws a part.
var _far_trees: Array[MultiMeshInstance3D] = []
var _tufts: Array[MultiMesh] = [] # The plain grass farther off.
var _plainer: Array[GeometryInstance3D] = [] # Whose own plainer meshes come sooner on Low.
var _blades: ShaderMaterial
var _petals: ShaderMaterial


static func of(node: Node) -> P85Orchard:
	return node.get_tree().get_first_node_in_group(&"p85_orchard") as P85Orchard


## Runs on the thread that reads the floor.
func prepare() -> void:
	P85.warm()


func _ready() -> void:
	add_to_group(&"p85_orchard")
	_data = P85.data()
	_light_land()
	_grow_trees()
	await FloorManager.breathe(self)
	_grow_dante()
	await FloorManager.breathe(self)
	_grow_grass()
	await FloorManager.breathe(self)
	_set_marble()
	_guard_rim()
	_pour()
	await FloorManager.breathe(self)
	_stand_people()
	for model: String in ["p85_cliff", "p85_far"]:
		_plainer.append_array(_pieces_of(model))
	FloorManager.when_complete(_sun_on_others)
	Settings.graphics_changed.connect(_by_graphics)
	_by_graphics()


## Low has fewer triangles: plain leaves and grass begin nearer, and a far tree is plainer.
func _by_graphics() -> void:
	var low := P85.is_low()
	for one: Array in _ranges:
		var node: GeometryInstance3D = one[0]
		node.visibility_range_begin = one[3] if low else one[1]
		node.visibility_range_end = one[4] if low else one[2]
	for crowd: MultiMeshInstance3D in _crowds:
		crowd.multimesh.visible_instance_count = crowd.multimesh.instance_count * 7 / 10 if low else -1
	for crowd: MultiMeshInstance3D in _far_trees:
		crowd.lod_bias = 0.35 if low else 128.0
	for tufts: MultiMesh in _tufts:
		tufts.visible_instance_count = tufts.instance_count * (7 if low else 4) / 10
	for one: GeometryInstance3D in _plainer:
		one.lod_bias = 0.45 if low else 1.0
	_blades.set_shader_parameter(&"ends", (GRASS_NEAR_LOW if low else GRASS_NEAR) + PATCH * 0.7)
	_petals.set_shader_parameter(&"ends", FLOWERS_END_LOW if low else FLOWERS_END)


## The meshes of the land that have the material of `model`.
func _pieces_of(model: String) -> Array[GeometryInstance3D]:
	var made := FinaleGround.of(self).material_of(model)
	var result: Array[GeometryInstance3D] = []
	for node: Node in FinaleGround.of(self).find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		if piece.material_override == made or piece.mesh != null and piece.get_active_material(0) == made:
			result.append(piece)
	return result


func _ranged(node: GeometryInstance3D, from: float, to: float, from_low: float, to_low: float) -> void:
	_ranges.append([node, from, to, from_low, to_low])


func _exit_tree() -> void:
	P85.forget()


## Takes part of the leaves and fruit of a tree away, from 0 to 1.
func bare(kind: String, share: float) -> void:
	for id: String in [kind, kind + "_far"]:
		if leaves.has(id):
			leaves[id].set_shader_parameter(&"bare", share)
		if fruit.has(id):
			fruit[id].set_shader_parameter(&"bare", share * 0.8)


func _light_land() -> void:
	var ground := FinaleGround.of(self)
	for model: String in ["p85_ground", "p85_cliff", "p85_far", "p85_low"]:
		var made := ground.material_of(model)
		made.set_shader_parameter(&"marble", load("res://art/textures/hotel_marble_cream/color.jpg"))
		made.set_shader_parameter(&"paving", 1.0 if model == "p85_ground" else 0.0)
		made.set_shader_parameter(&"distant", 1.0 if model in ["p85_far", "p85_low"] else 0.0)
		for value: StringName in [&"low", &"band", &"band_bright"]:
			made.set_shader_parameter(value, PurgatorioHeavens.of(self).values[String(value)])
		if model == "p85_ground":
			made.set_shader_parameter(&"hollow", Vector3(_data.ring[0], _data.ring[2], 2.1))
		P85.give_sun(made, self)


func _grow_trees() -> void:
	var near := P85.mesh("spray", "near")
	var far := P85.mesh("spray", "far")
	var woods: Dictionary[String, ShaderMaterial] = {}
	var clouds: Dictionary[String, MultiMesh] = {}
	for tree: Array in _data.trees:
		var kind: String = tree[0]
		var fruits: String = SPREAD[kind]
		if not leaves.has(kind):
			leaves[kind] = P85.leaf(self)
			leaves[kind + "_far"] = P85.leaf(self, {"larger": 1.42, "sway": 0.0})
			fruit[kind] = P85.fruit(self, fruits)
			fruit[kind + "_far"] = P85.fruit(self, fruits, {"larger": 1.15})
			woods[kind] = P85.bark(self, kind == "old", {"bright": 0.9 if kind != "fig" else 1.15, "gray": 0.55 if kind != "pomegranate" else 0.3, "tint": Color("#d9c6b0") if kind != "fig" else Color("#d8d4cc")})
			clouds[kind] = P85.cloud(kind + "_leaves", near)
			clouds[kind + "_far"] = P85.cloud(kind + "_leaves", far, 0.48)
			clouds[kind + "_fruit"] = P85.cloud(kind + "_fruit", P85.mesh("fruit", fruits))
			clouds[kind + "_fruit_far"] = P85.cloud(kind + "_fruit", P85.mesh("fruit", fruits + "_far"), 0.7)
		var at := P85.turned(Vector3(tree[1], tree[2], tree[3]), tree[4], tree[5])
		_plainer.append(P85.shown(P85.mesh(kind, "bark"), woods[kind], self, at))
		_ranged(P85.strew(clouds[kind], leaves[kind], self, at), 0.0, FAR, 0.0, FAR_LOW)
		_ranged(P85.strew(clouds[kind + "_far"], leaves[kind + "_far"], self, at), FAR, 0.0, FAR_LOW, 0.0)
		P85.strew(clouds[kind + "_fruit"], fruit[kind], self, at, 0.0, 7.0)
		_ranged(P85.strew(clouds[kind + "_fruit_far"], fruit[kind + "_far"], self, at), 7.0, 0.0, 7.0, FRUIT_ENDS_LOW)
		_post(at.origin, TRUNKS[kind], 2.2)
		if kind == "old":
			P85.carved("hollow", P85.marble(self, Color.WHITE, 0.85, {"wood": Color("#6d5a44"), "weather": 0.0}), self, at)


func _grow_dante() -> void:
	var at := Transform3D(Basis.IDENTITY, P85.place(_data.tree))
	_plainer.append(P85.shown(P85.mesh("dante", "bark"), P85.bark(self, true, {"bright": 1.15, "gray": 0.35, "tint": Color("#e0c6a4"), "wet_below": 0.55, "mossy": 0.5}), self, at))
	leaves["dante"] = P85.leaf(self, {"glow": 1.25, "larger": 1.12})
	fruit["dante"] = P85.fruit(self, "dante")
	_ranged(P85.strew(P85.cloud("dante_leaves", P85.mesh("spray", "near"), 0.8), leaves["dante"], self, at), 0.0, DANTE_FAR, 0.0, DANTE_FAR_LOW)
	leaves["dante_far"] = P85.leaf(self, {"glow": 1.25, "larger": 1.35, "sway": 0.0})
	_ranged(P85.strew(P85.cloud("dante_leaves", P85.mesh("spray", "far"), 0.6), leaves["dante_far"], self, at), DANTE_FAR, 0.0, DANTE_FAR_LOW, 0.0)
	_ranged(P85.strew(P85.cloud("dante_fruit", P85.mesh("fruit", "apple")), fruit["dante"], self, at), 0.0, 7.5, 0.0, 4.5)
	_ranged(P85.strew(P85.cloud("dante_fruit", P85.mesh("fruit", "apple_far")), fruit["dante"], self, at), 7.5, 0.0, 4.5, FRUIT_ENDS_LOW)
	_post(at.origin, TRUNKS["dante"], 8.0)
	leaves["herbs"] = P85.leaf(self, {"sway": 0.5})
	_crowds = P85.strew_in_parts((load(P85.CLOUDS % "herbs_leaves") as P85Cloud).buffer, 14.0, P85.mesh("spray", "far"), leaves["herbs"], self)
	var woods := P85.material(FAR_TREE, self)
	for value: StringName in [&"low", &"band", &"band_bright"]:
		woods.set_shader_parameter(value, PurgatorioHeavens.of(self).values[String(value)])
	for kind: String in ["pine", "cypress"]:
		_far_trees.append_array(P85.strew_in_parts((load(P85.CLOUDS % (kind + "_places")) as P85Cloud).buffer, 60.0, P85.mesh("spray", kind), woods, self))


func _grow_grass() -> void:
	_blades = P85.material(GRASS, self, {"ends": GRASS_NEAR + PATCH * 0.7})
	var tall := P85.material(GRASS, self, {"ends": GRASS_ENDS})
	_petals = P85.material(GRASS, self, {"flowers": true, "petals": PETALS, "ends": FLOWERS_END})
	var near := P85.mesh("grass", "near")
	var far := P85.mesh("grass", "far")
	var patches := _by_patch((load(P85.CLOUDS % "grass_places") as P85Cloud).buffer)
	for spot: Vector2i in patches:
		var middle := Vector3(spot.x + 0.5, 0, spot.y + 0.5) * PATCH
		_ranged(P85.strew(P85.many(_moved(patches[spot], middle), near), _blades, self, Transform3D(Basis.IDENTITY, middle)), 0.0, GRASS_NEAR + PATCH * 0.5, 0.0, GRASS_NEAR_LOW + PATCH * 0.5)
		_tufts.append(P85.many(_moved(patches[spot], middle), far))
		_ranged(P85.strew(_tufts[-1], tall, self, Transform3D(Basis.IDENTITY, middle)), GRASS_NEAR + PATCH * 0.5, GRASS_ENDS, 0.0, GRASS_ENDS) # On Low among the finer tufts too, which sink away sooner.
	patches = _by_patch((load(P85.CLOUDS % "flower_places") as P85Cloud).buffer)
	for spot: Vector2i in patches:
		var middle := Vector3(spot.x + 0.5, 0, spot.y + 0.5) * PATCH
		_ranged(P85.strew(P85.many(_moved(patches[spot], middle), P85.mesh("grass", "flower")), _petals, self, Transform3D(Basis.IDENTITY, middle)), 0.0, FLOWERS_END, 0.0, FLOWERS_END_LOW)


func _by_patch(from: PackedFloat32Array) -> Dictionary[Vector2i, PackedFloat32Array]:
	var result: Dictionary[Vector2i, PackedFloat32Array] = {}
	for i: int in range(0, from.size(), 16):
		var spot := Vector2i(floori(from[i + 3] / PATCH), floori(from[i + 11] / PATCH))
		if not result.has(spot):
			result[spot] = PackedFloat32Array()
		result[spot].append_array(from.slice(i, i + 16))
	return result


func _moved(buffer: PackedFloat32Array, middle: Vector3) -> PackedFloat32Array:
	buffer = buffer.duplicate() # Or the patch itself would be moved, and again at the next call.
	for i: int in range(0, buffer.size(), 16):
		buffer[i + 3] -= middle.x
		buffer[i + 11] -= middle.z
	return buffer


func _set_marble() -> void:
	var white := P85.marble(self, P85.MARBLE, 0.5, {"weather": 0.35})
	P85.carved("pool", white, self, Transform3D(Basis.IDENTITY, P85.place(_data.tree)), self)
	P85.carved("ring", white, self, Transform3D(Basis.IDENTITY, P85.place(_data.ring)), self)
	for basin: Array in _data.basins:
		P85.carved("basin", white, self, P85.turned(P85.place(basin), basin[3]))
		_post(P85.place(basin), 0.5, 1.0)
		var water := P85.material(WATER, self, {"center": P85.place(basin), "deep": Color("#3c5148")})
		var disc := CylinderMesh.new()
		disc.top_radius = 0.545
		disc.bottom_radius = 0.545
		disc.height = 0.002
		disc.rings = 0
		disc.radial_segments = 24
		disc.cap_bottom = false
		_mirror(water)
		P85.shown(disc, water, self, Transform3D(Basis.IDENTITY, P85.place(basin) + Vector3.UP * 0.885))
		basins.append(water)
	P85.carved("dial", white, self, P85.turned(P85.place(_data.dial), 0.0), self)
	P85.carved("bench", white, self, P85.turned(P85.place(_data.bench), _data.bench[3]), self)


## The rim is low so that the sea shows. An unseen wall keeps whoever runs at it from going over.
func _guard_rim() -> void:
	const AXIS := 110.0 # The mountain's, as in tools/finale/land/p85.py.
	const OUT := 97.0 + 22.1
	const PIECES := 24
	for i: int in PIECES:
		var a := lerpf(-0.33, 0.33, (i + 0.5) / PIECES)
		var node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.3, 5.0, OUT * 0.66 / PIECES + 0.2)
		node.shape = shape
		node.transform = Transform3D(Basis(Vector3.UP, a), Vector3(AXIS - OUT * cos(a), 1.0, OUT * sin(a)))
		add_child(node)


func _pour() -> void:
	pool = P85.material(WATER, self, {"center": P85.place(_data.tree), "rings": 1.0})
	_mirror(pool)
	var surface := CylinderMesh.new()
	surface.top_radius = float(_data.pool_r) + 0.04
	surface.bottom_radius = surface.top_radius
	surface.height = 0.002
	surface.radial_segments = 72
	surface.rings = 0
	surface.cap_bottom = false
	P85.shown(surface, pool, self, Transform3D(Basis.IDENTITY, P85.place(_data.tree) + Vector3.UP * 0.335))
	var runs := P85.material(WATER, self, {"flows": 1.0})
	_mirror(runs)
	for i: int in 3:
		P85.shown(P85.mesh("rills", "rill_%d" % i), runs, self)
		P85.add_solid(self, P85.mesh("rills", "over_%d" % i), Transform3D.IDENTITY)
	var rising := P85Rising.new()
	rising.position = P85.place(_data.tree)
	add_child(rising)
	rising.build(self, P85.place(_data.mouth) - P85.place(_data.tree))


## Water gives back the level's own sky.
func _mirror(water: ShaderMaterial) -> void:
	water.set_shader_parameter(&"sky_sun_way", P85.place(_data.sun))
	PurgatorioHeavens.of(self).mirror(water)


func _person(color: Color, roughness: float, more: Dictionary) -> ShaderMaterial:
	var made := P85.marble(self, color, roughness, more)
	FinaleFigures.carve(made)
	made.set_shader_parameter(&"carved", true)
	made.set_shader_parameter(&"grime", 0.6)
	made.set_shader_parameter(&"pits", 0.2)
	made.set_shader_parameter(&"marks", 0.4)
	return made


func _stand_people() -> void:
	var pale := _person(Color("#d3bd9b"), 0.55, {"weather": 0.2, "veins": 0.3})
	for one: Array in _data.begging:
		var at := P85.turned(Vector3(one[1], one[2], one[3]), one[4], one[5])
		begging.append(P85.shown(FinaleFigures.mesh(one[0]), pale, self, at))
		begging[-1].visibility_range_end = 3.0
		P85.shown(FinaleFigures.mesh(String(one[0]) + "_far"), pale, self, at).visibility_range_begin = 3.0
		_post(at.origin, 0.3, 1.7)
	forese = P85.shown(FinaleFigures.mesh("p85_forese"), _person(Color("#d3bd9b"), 0.55, {"weather": 0.12, "veins": 0.3}), self, P85.turned(P85.place(_data.forese), _data.forese[3]))
	_post(P85.place(_data.forese), 0.3, 1.7)
	var gray := _person(Color("#bba785"), 0.66, {"weather": 0.55, "veins": 0.4})
	var places: Dictionary[String, Array] = {}
	for one: Array in _data.crowd:
		var at := P85.turned(Vector3(one[1], one[2], one[3]), one[4], one[5])
		(places.get_or_add(one[0], []) as Array).append(at)
		_post(at.origin, 0.3, 1.7)
	for who: String in places:
		var every: Array[Transform3D] = []
		every.assign(places[who])
		for at: Transform3D in every:
			P85.shown(FinaleFigures.mesh(who), gray, self, at).visibility_range_end = 4.5
			P85.shown(FinaleFigures.mesh(who + "_far"), gray, self, at).visibility_range_begin = 4.5


## The doorways and the stones with the cantos belong to every level. Here the sun falls on them.
func _sun_on_others() -> void:
	for node: Node in get_parent().find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		var made := piece.material_override as ShaderMaterial
		if made != null and made.shader == FinaleFigures.STONE:
			made.shader = P85.STONE_SHADER
			P85.give_sun(made, self)
			var was: Color = made.get_shader_parameter(&"color")
			made.set_shader_parameter(&"color", Color(was.r * 0.76, was.g * 0.71, was.b * 0.62))


func _post(at: Vector3, radius: float, high: float) -> void:
	var node := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = high
	node.shape = shape
	node.position = at + Vector3.UP * high / 2.0
	add_child(node)
