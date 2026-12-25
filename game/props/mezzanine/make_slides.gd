extends Node3D
## Takes the photographs in the slide viewer: the tower going up, in the game's
## own city. It is only a tool, and nothing in the game uses it. Run it with a
## display and a folder for the pictures, then run make_art.py on them:
##   godot --path . res://game/props/mezzanine/make_slides.tscn -- --slides=out/slides

const WIDE := 40.0
const DEEP := 30.0
const STOREY := 4.0
const SHOTS: Array[Dictionary] = [
	{"id": "1_pit", "steel": 0, "glass": 0, "from": Vector3(-12, 104, 58), "to": Vector3(3, 0, -2), "sun": Vector2(-38, 60), "fov": 38.0},
	{"id": "2_steel", "steel": 17, "glass": 0, "from": Vector3(66, 104, -84), "to": Vector3(0, 34, 0), "sun": Vector2(-36, 128), "fov": 50.0},
	{"id": "3_beam", "steel": 58, "glass": 34, "from": Vector3(27, 238.5, 34), "to": Vector3(-14, 233, -34), "sun": Vector2(-28, 64), "fov": 58.0, "lunch": true},
	{"id": "4_glass", "steel": 62, "glass": 41, "from": Vector3(31, 2, -47), "to": Vector3(-3, 100, 0), "sun": Vector2(-30, -130), "fov": 84.0},
	{"id": "5_top", "steel": 84, "glass": 70, "from": Vector3(33, 352, 40), "to": Vector3(2, 341, 0), "sun": Vector2(-16, 100), "fov": 50.0, "tree": true},
	{"id": "7_done", "steel": 84, "glass": 84, "from": Vector3(-230, 74, -960), "to": Vector3(20, 172, 0), "sun": Vector2(-7, 104), "fov": 30.0},
]

var _site: Node3D
var _steel: StandardMaterial3D
var _sun: DirectionalLight3D
var _sky: ProceduralSkyMaterial


func _ready() -> void:
	var folder := Args.value("slides")
	DirAccess.make_dir_recursive_absolute(folder)
	get_window().size = Vector2i(1200, 800)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_SKY
	world.environment.sky = Sky.new()
	_sky = ProceduralSkyMaterial.new()
	_sky.sky_top_color = Color(0.42, 0.55, 0.7)
	_sky.sky_horizon_color = Color(0.86, 0.84, 0.78)
	_sky.ground_horizon_color = Color(0.7, 0.68, 0.62)
	world.environment.sky.sky_material = _sky
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	world.environment.ambient_light_energy = 0.9
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment.fog_enabled = true
	world.environment.fog_light_color = Color(0.8, 0.79, 0.74)
	world.environment.fog_density = 0.0004
	add_child(world)
	_sun = DirectionalLight3D.new()
	_sun.light_color = Color(1.0, 0.92, 0.78)
	_sun.light_energy = 2.2
	_sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY # Drawn once, with the sun in it.
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 700.0
	add_child(_sun)
	add_child(City.new())
	_steel = Blocks.paint("#8a3b22 r0.7")
	var camera := Camera3D.new()
	camera.far = 9000.0
	add_child(camera)
	for shot: Dictionary in SHOTS:
		if _site != null:
			_site.free()
		_site = Node3D.new()
		add_child(_site)
		_build(shot)
		_sun.rotation_degrees = Vector3(shot.sun.x, shot.sun.y, 0)
		camera.fov = shot.fov
		camera.look_at_from_position(shot.from, shot.to)
		for i: int in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(folder.path_join(shot.id + ".png"))
		print("slide ", shot.id)
	get_tree().quit()


func _build(shot: Dictionary) -> void:
	var steel: int = shot.steel
	var glass: int = shot.glass
	if steel == 0:
		_pit()
		return
	var posts: Array[Transform3D] = []
	var along: Array[Transform3D] = []
	var across: Array[Transform3D] = []
	var decks: Array[Transform3D] = []
	for level: int in range(glass, steel):
		var y := level * STOREY
		for i: int in 6:
			for j: int in 5:
				posts.append(Transform3D(Basis.IDENTITY, Vector3(-WIDE / 2 + i * 8.0, y + STOREY / 2, -DEEP / 2 + j * 7.5)))
		for j: int in 5:
			along.append(Transform3D(Basis.IDENTITY, Vector3(0, y + STOREY, -DEEP / 2 + j * 7.5)))
		for i: int in 6:
			across.append(Transform3D(Basis.IDENTITY, Vector3(-WIDE / 2 + i * 8.0, y + STOREY, 0)))
		if level < steel - 3:
			decks.append(Transform3D(Basis.IDENTITY, Vector3(0, y + STOREY + 0.35, 0)))
	_many(Vector3(0.45, STOREY, 0.45), posts, _steel)
	_many(Vector3(WIDE, 0.55, 0.3), along, _steel)
	_many(Vector3(0.3, 0.55, DEEP), across, _steel)
	_many(Vector3(WIDE - 0.6, 0.2, DEEP - 0.6), decks, Blocks.paint("#8d8778 r0.95"))
	if glass > 0:
		var tall := glass * STOREY
		_block(Vector3(WIDE + 0.4, tall, DEEP + 0.4), Vector3(0, tall / 2, 0), "#26323a r0.12 m0.2")
		var bands: Array[Transform3D] = []
		var fins: Array[Transform3D] = []
		for level: int in glass:
			bands.append(Transform3D(Basis.IDENTITY, Vector3(0, level * STOREY + 0.6, 0)))
		for i: int in 21:
			for side: float in [-1.0, 1.0]:
				fins.append(Transform3D(Basis.IDENTITY, Vector3(-WIDE / 2 + i * 2.0, tall / 2, side * (DEEP / 2 + 0.35))))
		for i: int in 16:
			for side: float in [-1.0, 1.0]:
				fins.append(Transform3D(Basis.IDENTITY, Vector3(side * (WIDE / 2 + 0.35), tall / 2, -DEEP / 2 + i * 2.0)))
		_many(Vector3(WIDE + 0.6, 1.1, DEEP + 0.6), bands, Blocks.paint("#6f675a r0.7"))
		_many(Vector3(0.28, tall, 0.28), fins, Blocks.paint("#a8a090 r0.5"))
	var top := steel * STOREY
	if glass < steel or steel == 0:
		_crane(Vector3(-10, top, -6), 0.6)
	if shot.has("lunch"): # A beam out over the street, with everything but the men.
		_block(Vector3(0.45, 0.6, 26), Vector3(20.5, top + 0.4, 22), "#8a3b22 r0.7")
		for i: int in 7:
			var z := 17.0 + i * 1.7
			_block(Vector3(0.24, 0.2, 0.36), Vector3(20.5, top + 0.8, z), ["#3a4a42 r0.5 m0.5", "#7a7a74 r0.4 m0.6", "#5a2c22 r0.5"][i % 3])
			_block(Vector3(0.1, 0.26, 0.1), Vector3(20.55, top + 0.83, z + 0.42), "#b9b2a2 r0.4 m0.4")
			var hat := Shapes.sphere(Vector3(0.34, 0.34, 0.36), Blocks.paint(["#c8a020 r0.4", "#d8d4c8 r0.4", "#a83020 r0.4"][(i * 2) % 3]))
			_put(hat, Vector3(20.5, top + 0.74, z - 0.5))
	if shot.has("tree"):
		_block(Vector3(0.4, 0.5, 12), Vector3(6, top + 3.6, 4), "#e8e2d4 r0.6")
		for z: float in [-0.5, 8.5]:
			_block(Vector3(0.05, 9, 0.05), Vector3(6, top + 8.0, z), "#202020")
		for i: int in 5:
			var cone := CylinderMesh.new()
			cone.top_radius = 0.05
			cone.bottom_radius = 1.3 - i * 0.22
			cone.height = 1.2
			cone.material = Blocks.paint("#1e3a20 r0.95")
			_put(cone, Vector3(6, top + 4.6 + i * 0.6, 4))
		_block(Vector3(0.06, 4.5, 0.06), Vector3(6, top + 6, 8), "#d0ccc0")
		_block(Vector3(0.03, 1.3, 2.2), Vector3(6, top + 7.5, 9.1), "#22593c r0.8")


func _pit() -> void:
	_block(Vector3(58, 0.4, 46), Vector3(0, 0.1, 0), "#7a6a52 r1")
	_block(Vector3(44, 0.3, 34), Vector3(0, 0.35, 0), "#4a3c2c r1")
	for i: int in 6:
		for j: int in 5:
			_block(Vector3(1.6, 1.0, 1.6), Vector3(-WIDE / 2 + i * 8.0, 0.8, -DEEP / 2 + j * 7.5), "#a29c8c r0.95")
	for i: int in 9:
		_block(Vector3(0.45, 6.0, 0.45), Vector3(-WIDE / 2 + (i % 5) * 8.0, 3.4, -DEEP / 2 + (i / 5) * 7.5), "#8a3b22 r0.7")
	for side: float in [-1.0, 1.0]:
		_block(Vector3(58, 2.4, 0.15), Vector3(0, 1.2, side * 23), "#35513f r0.9")
		_block(Vector3(0.15, 2.4, 46), Vector3(side * 29, 1.2, 0), "#35513f r0.9")
	for i: int in 5:
		_block(Vector3(2.4, 1.4, 6), Vector3(-22 + i * 6.5, 1.3, 18.5), ["#b8862a r0.6", "#6a3a28 r0.6", "#8a8a80 r0.6"][i % 3])
	_crane(Vector3(14, 0, -8), 2.4)


func _crane(at: Vector3, turn: float) -> void:
	var crane := Node3D.new()
	crane.position = at
	crane.rotation.y = turn
	_site.add_child(crane)
	var yellow := "#c09a2c r0.6"
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.8, 0.8]:
			_block(Vector3(0.2, 26, 0.2), Vector3(x, 13, z), yellow, crane)
	for i: int in 13:
		for x: float in [-0.8, 0.8]:
			_block(Vector3(0.1, 2.5, 0.1), Vector3(x, 1 + i * 2.0, 0), yellow, crane).rotation.x = 0.7 * (1 if i % 2 == 0 else -1)
	_block(Vector3(2.2, 2.2, 2.6), Vector3(0, 27, 0), "#d8d0bc r0.6", crane)
	for z: float in [-0.6, 0.6]:
		_block(Vector3(46, 0.2, 0.2), Vector3(13, 28.6, z), yellow, crane)
	_block(Vector3(46, 0.2, 0.2), Vector3(13, 30.0, 0), yellow, crane)
	for i: int in 22:
		_block(Vector3(0.1, 1.9, 0.1), Vector3(-8 + i * 2.0, 29.3, 0), yellow, crane).rotation.z = 0.7 * (1 if i % 2 == 0 else -1)
	_block(Vector3(4, 2.4, 2), Vector3(-9, 27.6, 0), "#6a665c r0.9", crane)
	_block(Vector3(0.08, 14, 0.08), Vector3(26, 21.5, 0), "#202020", crane)
	_block(Vector3(0.4, 0.5, 9), Vector3(26, 14.4, 0), "#8a3b22 r0.7", crane)


func _block(size: Vector3, at: Vector3, paint: String, parent: Node3D = _site) -> MeshInstance3D:
	return _put(Blocks.box_mesh(size, paint), at, parent)


func _put(mesh: Mesh, at: Vector3, parent: Node3D = _site) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


func _many(size: Vector3, places: Array[Transform3D], material: Material) -> void:
	if places.is_empty():
		return
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	_site.add_child(node)
