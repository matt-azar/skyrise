extends Node
## Saves a picture of each kind of prop on a floor, alone and evenly lit, then quits.
## For finding props that look like stand-ins. Use through scripts/gallery.
## --gallery=FOLDER says where to, on the floor of --level. --only=TEXT,TEXT takes
## just the kinds with that in their name.

const BACKGROUND := Color(0.42, 0.45, 0.5)
const FROM := Vector3(0.55, 0.42, 1.0) # The front and one side, from a little above.


func _ready() -> void:
	var game := get_parent() as Game
	var folder := Args.value("gallery")
	DirAccess.make_dir_recursive_absolute(folder)
	game.hud.hide()
	game.player.frozen = true
	game.player.set_process(false)
	while not game.floors.is_complete:
		await get_tree().process_frame
	game.city_is_visible(false)
	var camera := Camera3D.new()
	camera.fov = 30.0
	camera.near = 0.01
	camera.far = 500.0
	camera.environment = _plain()
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.4
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.shadow_enabled = true
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	camera.add_child(sun)
	add_child(camera)
	camera.make_current()
	var kinds := {}
	for prop: Dictionary in Building.read_json("res://data/floors/%s.json" % Building.stop_at(game.floors.level).floor).props:
		# Of a repeated prop, the first copy is enough.
		kinds[String(prop.id).to_pascal_case() + ("_1_1" if prop.has("repeat") else "")] = prop.kind
	var props := game.floors.floor_root.find_child("Props", true, false)
	for part: Node in props.get_parent().get_children():
		if part != props and part is Node3D:
			(part as Node3D).hide()
	for part: Node in game.floors.floor_root.find_children("*", "VisualInstance3D", true, false):
		if not props.is_ancestor_of(part):
			(part as VisualInstance3D).hide()
	get_viewport().use_occlusion_culling = false # The hidden walls would still count.
	for prop: Node in props.get_children():
		if prop is Node3D:
			(prop as Node3D).hide()
	game.elevator.hide()
	await get_tree().create_timer(2.0).timeout # The loading screen fades out over the first pictures.
	# The floor stands still, and only the frames of a picture are drawn. Without this a large floor takes ten times as long.
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	RenderingServer.render_loop_enabled = false
	var taken := {}
	for prop: Node in props.get_children():
		var kind := String(kinds.get(String(prop.name), ""))
		if kind == "" or taken.has(kind) or prop is not Node3D:
			continue
		if Args.has("only") and not Array(Args.value("only").split(",")).any(func(part: String) -> bool: return kind.contains(part)):
			continue
		var thing := prop as Node3D
		thing.show()
		var box := _extent(thing)
		if box.size.length() > 0.001 and box.size.length() < 60.0:
			taken[kind] = true
			var middle := thing.global_transform * box.get_center()
			var reach := box.size.length() * 0.5 / sin(deg_to_rad(camera.fov * 0.5))
			camera.look_at_from_position(middle + (thing.global_basis.orthonormalized() * FROM.normalized()) * reach, middle)
			await get_tree().process_frame
			for i: int in 2: # The first may lack a shadow.
				RenderingServer.force_draw(false)
			var drawn := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			get_viewport().get_texture().get_image().save_jpg(folder.path_join(kind + ".jpg"), 0.85)
			print("prop %s %.2f %.2f %.2f %d" % [kind, box.size.x, box.size.y, box.size.z, drawn])
		thing.hide()
	RenderingServer.render_loop_enabled = true
	get_tree().paused = false
	printerr("shots saved")
	game.quit()


## The box around everything the prop shows, as the prop sees it.
func _extent(thing: Node3D) -> AABB:
	var whole := AABB()
	for part: Node in thing.find_children("*", "GeometryInstance3D", true, false):
		var shape := part as GeometryInstance3D
		if not shape.is_visible_in_tree() or shape.get_aabb().size.length() < 0.001:
			continue
		var box := thing.global_transform.affine_inverse() * shape.global_transform * shape.get_aabb()
		whole = whole.merge(box) if whole.size.length() > 0.0 else box
	return whole


func _plain() -> Environment:
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = BACKGROUND
	var sky := Sky.new() # Only for metal to reflect.
	sky.sky_material = ProceduralSkyMaterial.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	plain.sky = sky
	plain.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	plain.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	plain.ambient_light_color = Color.WHITE
	plain.ambient_light_energy = 0.55
	plain.tonemap_mode = Environment.TONE_MAPPER_AGX
	return plain
