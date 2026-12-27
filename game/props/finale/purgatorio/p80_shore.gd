class_name P80Shore
extends Prop
## The beach before dawn, and everything that grows on 80: wet sand under the sky, reeds, grass, pines,
## Cato, the angel's boat of light far out, dew to wash with, and a reed that grows again.
##
## Places are in data/finale/p80.json, written by tools/finale/land/p80.py.

const SAND := preload("res://game/props/finale/purgatorio/p80_sand.gdshader")
const GROWTH := preload("res://game/props/finale/purgatorio/p80_growth.gdshader")
const PILOT := preload("res://game/props/finale/purgatorio/p80_pilot.gdshader")
const STONE := preload("res://game/props/finale/purgatorio/p80_stone.gdshader")
const GLOW := preload("res://game/props/finale/purgatorio/purgatorio_glow.gdshader")
const DEW := preload("res://game/props/finale/purgatorio/p80_dew.gdshader")
const THINGS := "res://art/models/finale_rock/p80_things.glb" ## Not preloaded: see "Code" in CLAUDE.md.
const SPARSE := "res://art/models/finale_rock/p80_sparse.glb" ## Plants with fewer leaves, for Low.
const DATA := "res://data/finale/p80.json"
const PATCH := 9.0 # Plants are drawn by the patch.
const PLANTS_FAR := {"grass": 24.0, "grass_long": 34.0, "flowers_a": 20.0, "flowers_b": 16.0, "reeds": 0.0, "pebbles": 26.0}
const THINS: Array[String] = ["grass", "grass_long", "flowers_a", "flowers_b"]
const THIN_LOW := 0.75 # On Low these are gone after this part of the way.
const PINES: Array[Vector4] = [Vector4(-15.2, 5.15, 15.6, 0.5), Vector4(-1.9, 6.95, -0.6, 2.9), Vector4(1.6, 8.1, -1.2, 2.4)] # x, y, z, turn.
const DRIFTWOOD: Array[Vector4] = [Vector4(6.3, -0.42, 9.8, 0.7), Vector4(-0.6, -0.2, 15.9, 2.4)]
const REED := Vector3(4.7, -0.45, 12.0)
const WASH := Vector3(-3.9, -0.12, 6.6) # Grass with dew, in the shade of the rock.
const CATO := Vector4(-1.4, -0.41, 13.5, 186.0)
const VENUS := Vector3(0.86, 0.225, 0.40)
const FAR_OUT := 420.0
const NEARER := 150.0
const SHALLOWS := -1.35 # Nobody can walk any deeper.

var heavens: PurgatorioHeavens
var is_near := false ## The boat has come closer, as somebody looked at it for a while.

var _meshes: Dictionary[String, ArrayMesh] = {}
var _growth: Dictionary[String, ShaderMaterial] = {}
var _patches: Dictionary[MultiMeshInstance3D, String] = {} # And their kind.
var _sparse: Dictionary[String, ArrayMesh] = {}
var _boat: Node3D
var _boat_light: ShaderMaterial
var _boat_glow: ShaderMaterial
var _boat_road: ShaderMaterial
var _boat_far := FAR_OUT
var _boat_turn := 0.62
var _watched := 0.0
var _rest := 0.0
var _song: AudioStreamPlayer
var _venus: ShaderMaterial
var _reed: Node3D
var _washing := false
var _day := 0.0


static var _things: PackedScene


static func of(node: Node) -> P80Shore:
	return node.get_tree().get_first_node_in_group(&"p80_shore") as P80Shore


## One of the loose things from tools/finale/p80_loose.py.
static func thing(name_: String) -> ArrayMesh:
	if _things == null:
		_things = load(THINGS) as PackedScene
	var scene := _things.instantiate()
	var found := (scene.get_node(name_) as MeshInstance3D).mesh as ArrayMesh
	scene.free()
	return found


## Rough marble for what is loose.
static func rough(color: Color, meters: float) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = STONE
	paint.set_shader_parameter(&"rock_color", load("res://art/textures/hotel_marble_cream/color.jpg"))
	paint.set_shader_parameter(&"rock_normal", load("res://art/textures/hotel_marble_cream/normal.jpg"))
	paint.set_shader_parameter(&"color", color)
	paint.set_shader_parameter(&"meters", meters)
	FinaleFigures.carve(paint)
	return paint


static func data() -> Dictionary:
	return Building.read_json(DATA)


func _ready() -> void:
	add_to_group(&"p80_shore")
	heavens = PurgatorioHeavens.of(self)
	var places := data()
	_lay_sand()
	_close_sea(places.fence)
	_smooth_way(places.way, 1.12, 0.08)
	_smooth_way(places.rift, 1.2, 0.09)
	await FloorManager.breathe(self)
	for kind: String in PLANTS_FAR:
		_plant(kind, places[kind])
		await FloorManager.breathe(self)
	_thin_out()
	Settings.graphics_changed.connect(_thin_out)
	_grow_pines()
	_stand_cato()
	_launch_boat()
	_offer_reed()
	_offer_dew()
	var sea := loop("loop_finale_p80_wash", Vector3(7, 0, 12), -7.0, 46.0)
	sea.unit_size = 9.0
	sea.play()
	var air := loop("loop_finale_p80_air", Vector3(4, 14, -24), -13.0, 90.0)
	air.unit_size = 24.0
	air.play()


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or _boat == null:
		return
	_sail(delta, player)
	# In the elevator on its way here the player is still far below.
	var high := to_local(player.global_position).y
	if high < SHALLOWS - 1.0 and Finale.of(self).elevator().destination == 0 and not player.frozen:
		player.place(to_global(Vector3(1.0, 0.3, 7.0)), PI)


## 0 is before dawn and 1 after sunrise. What grows gets the sun, and the morning star goes.
func set_hour(day: float) -> void:
	_day = day
	if _venus != null:
		_venus.set_shader_parameter(&"strength", 1.5 * (1.0 - smoothstep(0.0, 0.6, day)))


func _lay_sand() -> void:
	var sand := FinaleGround.of(self).material_of("p80_sand")
	sand.set_shader_parameter(&"waves", PurgatorioHeavens.WAVES)
	heavens.mirror(sand)


## A wall that can't be seen, where the water gets deep.
func _close_sea(fence: Array) -> void:
	for i: int in fence.size() - 1:
		var from := Vector3(fence[i][0], 0, fence[i][1])
		var to := Vector3(fence[i + 1][0], 0, fence[i + 1][1])
		var wall := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(from.distance_to(to) + 0.5, 9.0, 0.4)
		wall.shape = shape
		wall.transform = Transform3D(Basis.looking_at((to - from).normalized().cross(Vector3.UP)), (from + to) / 2.0 + Vector3.UP * 2.0)
		add_child(wall)


## A ribbon over the steps, which can't be seen, so that nobody stumbles on them.
func _smooth_way(points: Array, half: float, over: float) -> void:
	var at: Array[Vector3] = []
	for point: Array in points:
		at.append(Vector3(point[0], float(point[2]) + over, point[1]))
	var faces := PackedVector3Array()
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for i: int in at.size():
		var way := at[mini(i + 1, at.size() - 1)] - at[maxi(i - 1, 0)]
		var side := Vector3(-way.z, 0, way.x).normalized() * half
		left.append(at[i] - side)
		right.append(at[i] + side)
	for i: int in at.size() - 1:
		faces.append_array([left[i], right[i], right[i + 1], left[i], right[i + 1], left[i + 1]])
	var ribbon := ConcavePolygonShape3D.new()
	ribbon.backface_collision = true
	ribbon.set_faces(faces)
	var solid := CollisionShape3D.new()
	solid.shape = ribbon
	add_child(solid)


func _mesh(name_: String) -> ArrayMesh:
	if not _meshes.has(name_):
		_meshes[name_] = thing(name_)
	return _meshes[name_]


func _paint(kind: String) -> ShaderMaterial:
	if not _growth.has(kind):
		var paint := ShaderMaterial.new()
		paint.shader = GROWTH
		var colors: Array = {"reeds": ["#2b3318", "#8a8a4c"], "grass": ["#2a3a14", "#7d8f3c"], "dewy": ["#2a3a14", "#7d8f3c"], "grass_long": ["#3a401c", "#b3a761"], "flowers_a": ["#2f4a1c", "#5d7d34"], "flowers_b": ["#2f4a1c", "#5d7d34"],
			"needles": ["#101c10", "#33502b"]}[kind]
		paint.set_shader_parameter(&"root", Color(String(colors[0])))
		paint.set_shader_parameter(&"tip", Color(String(colors[1])))
		paint.set_shader_parameter(&"petal", Color("#efe9ff") if kind == "flowers_a" else Color("#e9a7b8"))
		paint.set_shader_parameter(&"sway", {"reeds": 0.16, "grass_long": 0.10, "needles": 0.10}.get(kind, 0.035))
		if kind in THINS:
			paint.set_shader_parameter(&"thins", float(PLANTS_FAR[kind]) * THIN_LOW)
		_growth[kind] = paint
	return _growth[kind]


func _plant(kind: String, rows: Array) -> void:
	var pebble := rough(Color("#c9c2bb"), 0.35) if kind == "pebbles" else null
	var patches: Dictionary[Vector2i, Array] = {}
	for row: Array in rows:
		var cell := Vector2i(floori(float(row[0]) / PATCH), floori(float(row[2]) / PATCH))
		if not patches.has(cell):
			patches[cell] = []
		patches[cell].append(row)
	for cell: Vector2i in patches:
		var some: Array = patches[cell]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = _mesh(kind)
		many.instance_count = some.size()
		for i: int in some.size():
			var row: Array = some[i]
			many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, row[3]).scaled(Vector3.ONE * float(row[4])), Vector3(row[0], row[1], row[2])))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = pebble if kind == "pebbles" else _paint(kind)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_patches[node] = kind
		add_child(node)


## Grass is most of the work here for a small card. On Low it has fewer leaves, and its tufts shrink away one by one
## with the distance (see the shader), so that a whole patch can end sooner and nobody sees it go.
func _thin_out() -> void:
	var low := float(Settings.in_use().finale_detail) < 0.25
	if low and _sparse.is_empty():
		var scene := (load(SPARSE) as PackedScene).instantiate()
		for node: Node in scene.get_children():
			_sparse[String(node.name)] = (node as MeshInstance3D).mesh as ArrayMesh
		scene.free()
	for node: MultiMeshInstance3D in _patches:
		var kind := _patches[node]
		node.multimesh.mesh = _sparse[kind] if low and kind in _sparse else _mesh(kind)
		if float(PLANTS_FAR[kind]) > 0.0:
			node.visibility_range_end = float(PLANTS_FAR[kind]) * (THIN_LOW if low and kind in THINS else 1.0) + PATCH * 0.7


func _grow_pines() -> void:
	var bark := FinaleFigures.stone(Color("#5b4636"), 0.95, 0.0, 0.0)
	for i: int in PINES.size():
		var tree := pivot(Vector3(PINES[i].x, PINES[i].y, PINES[i].z))
		tree.rotation.y = PINES[i].w
		tree.scale = Vector3.ONE * (1.0 + 0.2 * (i % 2))
		part(_mesh("pine_%d" % (i % 2)), Vector3.ZERO, tree).material_override = bark
		part(_mesh("needles_%d" % (i % 2)), Vector3.ZERO, tree).material_override = _paint("needles")
	var gray := FinaleFigures.stone(Color("#6f6256"), 0.9, 0.0, 0.0)
	for i: int in DRIFTWOOD.size():
		var wood := part(_mesh("drift_%d" % i), Vector3(DRIFTWOOD[i].x, DRIFTWOOD[i].y, DRIFTWOOD[i].z))
		wood.rotation.y = DRIFTWOOD[i].w
		wood.material_override = gray


## The old man who keeps the shore, in stone. He points the way to the dew.
func _stand_cato() -> void:
	var marble := FinaleFigures.stone(Color("#d9d2c6"), 0.7, 0.0, 0.3)
	marble.set_shader_parameter(&"rim", 0.1)
	var cato := FinaleFigures.one("p80_cato", marble)
	cato.position = Vector3(CATO.x, CATO.y, CATO.z)
	cato.rotation_degrees.y = CATO.w
	add_child(cato)
	var solid := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.36
	shape.height = 1.9
	solid.shape = shape
	solid.position = cato.position + Vector3.UP * 0.95
	add_child(solid)


## A light on the sea "white, I knew not what", with wings for sails.
func _launch_boat() -> void:
	_boat = pivot(Vector3.ZERO)
	_boat_light = ShaderMaterial.new()
	_boat_light.shader = PILOT
	var hull := part(_mesh("boat"), Vector3.ZERO, _boat)
	hull.material_override = _boat_light
	hull.scale = Vector3.ONE * 2.6
	_boat_glow = _halo(_boat, Vector3(0, 9, 0), 60.0, Color(1.0, 0.93, 0.84))
	_boat_road = _halo(_boat, Vector3(0, -6, 0), 1.0, Color(1.0, 0.92, 0.82))
	var star := pivot(VENUS.normalized() * 3000.0)
	_venus = _halo(star, Vector3.ZERO, 130.0, Color(0.95, 0.97, 1.0))
	set_hour(_day)
	_song = AudioStreamPlayer.new()
	_song.stream = Sounds.stream("loop_finale_p80_song")
	_song.volume_db = -60.0
	add_child(_song)


func _halo(under: Node3D, at: Vector3, size: float, color: Color) -> ShaderMaterial:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var glow := ShaderMaterial.new()
	glow.shader = GLOW
	glow.set_shader_parameter(&"color", color)
	glow.set_shader_parameter(&"strength", 0.6)
	var node := part(quad, at, under)
	node.visibility_range_end = 0.0
	node.custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	node.scale = Vector3.ONE * size
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = glow
	return glow


## It goes to and fro along the horizon. Whoever keeps looking at it sees it come.
func _sail(delta: float, player: Player) -> void:
	var to_boat := (_boat.global_position + Vector3.UP * 6.0 - player.camera.global_position).normalized()
	var looking := -player.camera.global_basis.z.dot(to_boat) > 0.975 and player.station == null
	_rest = maxf(_rest - delta, 0.0)
	_watched = minf(_watched + delta, 3.0) if looking and _rest <= 0.0 else maxf(_watched - delta * 0.4, 0.0)
	if not is_near and _watched > 1.6:
		is_near = true
		_song.play()
	elif is_near and _watched <= 0.0:
		is_near = false
		_rest = 8.0
	_boat_far = lerpf(_boat_far, NEARER if is_near else FAR_OUT, 1.0 - exp(-delta * 0.32))
	var near := inverse_lerp(FAR_OUT, NEARER, _boat_far)
	_boat_turn += delta * 0.006 * (1.0 - near)
	var turn := 0.75 + 0.5 * sin(_boat_turn * 1.3)
	_boat.position = Vector3(cos(turn) * _boat_far, -0.5 + 0.15 * sin(Time.get_ticks_msec() * 0.0007), sin(turn) * _boat_far)
	_boat.rotation.y = lerp_angle(-turn + PI, -turn - PI / 2.0, near * 0.85)
	_boat_light.set_shader_parameter(&"strength", 0.9 + 0.5 * near)
	_boat_glow.set_shader_parameter(&"strength", 0.30 + 0.25 * near)
	_boat_road.set_shader_parameter(&"strength", 0.0)
	_song.volume_db = lerpf(-60.0, -16.0, pow(clampf(near, 0.0, 1.0), 0.35))
	if near < 0.05 and not is_near and _song.playing:
		_song.stop()


## "Such was it there again to be born at once, there where he plucked it up."
func _offer_reed() -> void:
	_reed = pivot(REED)
	var one := part(_mesh("reeds"), Vector3.ZERO, _reed)
	one.material_override = _paint("reeds")
	one.scale = Vector3.ONE * 1.15
	handle("Pick a reed", Vector3(0.9, 1.3, 0.9), REED + Vector3.UP * 0.65, _pick_reed)


func _pick_reed(player: Player) -> void:
	if _reed.has_meta(&"growing"):
		return
	_reed.set_meta(&"growing", true)
	sound("finale_p80_reed", REED + Vector3.UP * 0.4, -6.0, randf_range(0.95, 1.05))
	var taken := part(_mesh("reed"), Vector3.ZERO, get_parent())
	taken.visibility_range_end = 0.0
	taken.material_override = _paint("reeds")
	taken.global_position = to_global(REED)
	taken.scale = Vector3.ONE * 1.15
	var goal := player.global_position + Vector3.UP * 0.75
	var away := create_tween()
	away.tween_property(taken, "global_position", goal, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	away.parallel().tween_property(taken, "rotation:z", 1.3, 0.9)
	away.parallel().tween_property(taken, "scale", Vector3.ONE * 0.6, 0.9)
	away.tween_callback(taken.queue_free)
	var again := create_tween()
	_reed.scale = Vector3(1, 0.04, 1)
	again.tween_interval(0.7)
	again.tween_callback(func() -> void: sound("finale_p80_grow", REED, -10.0))
	again.tween_property(_reed, "scale", Vector3.ONE, 1.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	again.tween_callback(func() -> void: _reed.remove_meta(&"growing"))


## Wet grass, with drops on it that shine.
func _offer_dew() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	var tufts: Array[Transform3D] = []
	var drops: Array[Transform3D] = []
	for i: int in 34:
		var at := WASH + Vector3(dice.randfn(0.0, 0.42), 0, dice.randfn(0.0, 0.36))
		tufts.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.9, 1.6)), at))
		for k: int in 5:
			drops.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * dice.randf_range(0.5, 1.2)), at + Vector3(dice.randfn(0.0, 0.12), dice.randf_range(0.04, 0.26), dice.randfn(0.0, 0.12))))
	_many(_mesh("grass_long"), tufts, _paint("dewy")) # The drops stay on it, so it never thins.
	var bead := SphereMesh.new()
	bead.radius = 0.009
	bead.height = 0.018
	bead.radial_segments = 8
	bead.rings = 4
	var water := FinaleFigures.stone(Color("#dfeaff"), 0.1, 0.0, 0.0)
	water.set_shader_parameter(&"shine", 2.6)
	_many(bead, drops, water)
	handle("Wash your face", Vector3(1.3, 0.5, 1.3), WASH + Vector3.UP * 0.22, _wash)


func _many(mesh: Mesh, places: Array[Transform3D], material: Material) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 20.0
	add_child(node)


## The dark of the Inferno comes off the eyes.
func _wash(_player: Player) -> void:
	if _washing:
		return
	_washing = true
	sound("finale_p80_dew", WASH, -4.0)
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	var sheet := ColorRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = DEW
	look.set_shader_parameter(&"stain", 0.0)
	look.set_shader_parameter(&"wet", 0.0)
	sheet.material = look
	layer.add_child(sheet)
	var tween := create_tween()
	tween.tween_property(look, "shader_parameter/stain", 1.0, 0.45).from(0.0)
	tween.parallel().tween_property(look, "shader_parameter/wet", 1.0, 0.45).from(0.0)
	tween.tween_property(look, "shader_parameter/stain", 0.0, 2.6).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(look, "shader_parameter/wet", 0.0, 4.2).set_trans(Tween.TRANS_SINE).set_delay(0.8)
	tween.tween_callback(func() -> void:
		layer.queue_free()
		_washing = false)
