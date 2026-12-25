extends Node
## Stands at each point of a route and times the card with one kind of thing after
## another switched off, to find what a floor spends its time on. Use through
## scripts/bench --parts=ROUTE. A part of the name of the Divine Comedy's views, such as
## --finale --parts=purgatorio_5_up, leaves out one shader after another instead.

var _frames := int(Args.value("frames", "24")) # Fewer without a graphics card.
const Bench := preload("res://game/dev/bench.gd")

var _screen: RID


func _ready() -> void:
	var game := get_parent() as Game
	game.hud.hide()
	game.player.frozen = true
	game.player.set_process(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_screen = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_screen, true)
	var camera := Camera3D.new()
	camera.near = 0.04
	camera.far = 6000.0
	camera.fov = 75.0
	add_child(camera)
	camera.make_current()
	var data := Building.read_json("res://data/views.json")
	for route: Dictionary in data.routes:
		if route.name != Args.value("parts"):
			continue
		if game.floors.level != int(route.level):
			await game.floors.load_floor(int(route.level))
			game.elevator.place_at(int(route.level))
		var up := Building.elevation(int(route.level))
		print("card %s, %d by %d" % [RenderingServer.get_video_adapter_name(), get_window().size.x, get_window().size.y])
		print("Milliseconds on the card with everything, then without one kind of thing.")
		var station := await Bench.sit(game, route)
		for point: Array in route.path:
			camera.global_position = Vector3(point[0], point[1] + up, point[2])
			camera.rotation.y = deg_to_rad(point[3])
			if station != null:
				camera.global_transform = station.view.global_transform
			print(await _parts(game.floors.floor_root, point))
	if Args.has("finale"):
		await _views(game, camera)
	game.quit()


func _views(game: Game, camera: Camera3D) -> void:
	for file: String in DirAccess.get_files_at("res://data/finale/views"):
		for view: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/finale/views/" + file)):
			if not Array(Args.value("parts").split(",")).any(func(part: String) -> bool: return String(view.name).ends_with(part)):
				continue
			var level := int(view.level)
			if game.floors.level != level:
				Finale.pretend(level)
				await game.floors.load_floor(level)
				game.elevator.place_at(level)
			camera.position = Vector3(view.at[0], view.at[1] + Building.elevation(level), view.at[2])
			camera.rotation_degrees = Vector3(view.pitch, view.yaw, 0)
			camera.fov = view.get("fov", 75.0)
			print(await _shaders(game.floors.floor_root, view.name))


## What each shader costs in a view: how much less time it takes without the things that have it.
func _shaders(root: Node3D, view: String) -> String:
	var kinds: Dictionary[String, Array] = {}
	await _time() # The shaders are still being made, and a level shows only what can be seen from here.
	for shape: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if not shape.is_visible_in_tree():
			continue
		var material := shape.material_override
		if material == null and shape is MeshInstance3D and (shape as MeshInstance3D).mesh != null and (shape as MeshInstance3D).mesh.get_surface_count() > 0:
			material = (shape as MeshInstance3D).get_active_material(0)
		var name_ := "plain"
		if material is ShaderMaterial:
			name_ = (material as ShaderMaterial).shader.resource_path.get_file().get_basename()
		(kinds.get_or_add(name_, []) as Array).append(shape)
	# Taken off their layer, because scripts may show again what is hidden.
	var layers: Dictionary[GeometryInstance3D, int] = {}
	for shape: GeometryInstance3D in kinds.values().reduce(func(a: Array, b: Array) -> Array: return a + b, []):
		layers[shape] = shape.layers
	var every := (await _time()).to_float()
	var costs: Array[Array] = []
	for kind: String in kinds:
		for shape: GeometryInstance3D in kinds[kind]:
			shape.layers = 0
		costs.append([every - (await _time()).to_float(), kind])
		for shape: GeometryInstance3D in kinds[kind]:
			shape.layers = layers[shape]
	for shape: GeometryInstance3D in layers:
		shape.layers = 0
	costs.append([(await _time()).to_float(), "sky, air and screen"])
	for shape: GeometryInstance3D in layers:
		shape.layers = layers[shape]
	costs.append_array(await _light(root, every))
	costs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return "%s: all %.1f ms. " % [view, every] + ", ".join(costs.filter(func(cost: Array) -> bool: return cost[0] > every * 0.01).map(func(cost: Array) -> String: return "%s %.1f" % [cost[1], cost[0]]))


## The same for the lamps, their shadows and what is done to the whole picture.
func _light(root: Node3D, every: float) -> Array[Array]:
	var costs: Array[Array] = []
	var lamps := root.find_children("*", "Light3D", true, false).filter(func(lamp: Light3D) -> bool: return lamp.is_visible_in_tree())
	var casting := lamps.filter(func(lamp: Light3D) -> bool: return lamp.shadow_enabled)
	for lamp: Light3D in casting:
		lamp.shadow_enabled = false
	costs.append([every - (await _time()).to_float(), "%d SHADOWS" % casting.size()])
	for lamp: Light3D in lamps:
		lamp.hide()
	costs.append([every - (await _time()).to_float(), "%d LAMPS" % lamps.size()])
	for lamp: Light3D in lamps:
		lamp.show()
	for lamp: Light3D in casting:
		lamp.shadow_enabled = true
	var air := get_viewport().get_camera_3d().environment
	if air == null:
		air = get_viewport().world_3d.environment
	for what: StringName in [&"glow_enabled", &"fog_enabled", &"volumetric_fog_enabled", &"ssao_enabled", &"ssil_enabled", &"adjustment_enabled"]:
		if air != null and air.get(what):
			air.set(what, false)
			costs.append([every - (await _time()).to_float(), String(what).to_upper()])
			air.set(what, true)
	return costs


func _parts(root: Node3D, point: Array) -> String:
	var lamps := root.find_children("*", "Light3D", true, false)
	var kinds := {
		"moving lamps": lamps.filter(func(lamp: Light3D) -> bool: return lamp.light_bake_mode != Light3D.BAKE_STATIC),
		"baked lamps": lamps.filter(func(lamp: Light3D) -> bool: return lamp.light_bake_mode == Light3D.BAKE_STATIC),
		"reflections": root.find_children("*", "ReflectionProbe", true, false),
		"props": root.find_children("Props", "Node3D", true, false),
		"own shaders": root.find_children("*", "GeometryInstance3D", true, false).filter(_has_shader),
	}
	var line := "at %s: all %s" % [point, await _time()]
	line += " (%d draws, %dk triangles)" % [_count(RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			_count(RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000]
	for kind: String in kinds:
		var hidden: Array = (kinds[kind] as Array).filter(func(node: Node3D) -> bool: return node.visible)
		for node: Node3D in hidden:
			node.hide()
		line += ", no %s %s" % [kind, await _time()]
		for node: Node3D in hidden:
			node.show()
	get_viewport().debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	line += ", nothing lit " + await _time()
	get_viewport().debug_draw = Viewport.DEBUG_DRAW_DISABLED
	return line


func _has_shader(shape: GeometryInstance3D) -> bool:
	if shape.material_override is ShaderMaterial:
		return true
	var drawn := shape as MeshInstance3D
	return drawn != null and drawn.mesh != null and drawn.mesh.get_surface_count() > 0 and drawn.get_active_material(0) is ShaderMaterial


func _count(what: RenderingServer.ViewportRenderInfo) -> int:
	return RenderingServer.viewport_get_render_info(_screen, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, what)


## The median, after some frames for the change to settle.
func _time() -> String:
	var times := PackedFloat64Array()
	for i: int in _frames * 2:
		await get_tree().process_frame
		if i >= _frames:
			times.append(RenderingServer.viewport_get_measured_render_time_gpu(_screen))
	times.sort()
	return "%.2f" % times[_frames / 2]
