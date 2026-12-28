extends Node
## Flies the fixed routes in data/views.json and records frame times and
## graphics memory as JSON, then quits. Use through scripts/bench.

const WARM_UP_SECONDS := 2.0

var _camera := Camera3D.new()
# When this frame's drawing began and ended, and the next one's first physics step began.
var _drawing := 0
var _drawn := 0
var _physics := 0
var _game: Game


func _ready() -> void:
	_game = get_parent() as Game
	_game.hud.hide()
	_game.player.frozen = true
	_game.player.set_process(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var screen := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(screen, true)
	_camera.near = 0.04
	_camera.far = 6000.0
	_camera.fov = 75.0
	add_child(_camera)
	_camera.make_current()
	RenderingServer.frame_pre_draw.connect(func() -> void: _drawing = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _drawn = Time.get_ticks_usec())
	get_tree().physics_frame.connect(func() -> void:
		if _physics == 0:
			_physics = Time.get_ticks_usec())
	var results: Array[Dictionary] = []
	for route: Dictionary in _finale_routes() if Args.has("finale") else Building.read_json("res://data/views.json").routes:
		if Args.value("route") not in String(route.name):
			continue
		results.append(await _fly(route, screen))
	var size := get_viewport().get_visible_rect().size
	var report := {
		"card": RenderingServer.get_video_adapter_name(),
		"driver": OS.get_video_adapter_driver_info(),
		"window": [get_window().size.x, get_window().size.y],
		"canvas": [size.x, size.y],
		"debug_build": OS.is_debug_build(),
		"routes": results,
	}
	var text := JSON.stringify(report, "  ")
	print(text)
	var path := Args.value("bench")
	if not path.is_empty():
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		FileAccess.open(path, FileAccess.WRITE).store_string(text + "\n")
	_game.quit()


## Looks round from each view of the Divine Comedy, whose levels have no routes.
func _finale_routes() -> Array:
	var routes := []
	var floors: Array[String] = []
	for stop: Dictionary in Building.finale():
		if stop.floor in floors: # Another storey of it.
			continue
		floors.append(String(stop.floor))
		for view: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/finale/views/%s.json" % stop.floor)):
			var path := [-45.0, 45.0].map(func(turn: float) -> Array: return view.at + [view.yaw + turn, view.pitch])
			routes.append({"name": view.name, "level": view.level, "seconds": 4, "path": path, "done": view.get("done", false), "moment": view.get("moment", [])})
	return routes


func _fly(route: Dictionary, screen: RID) -> Dictionary:
	var level := int(route.level)
	if _game.floors.level != level or route.get("done", false):
		if route.get("done", false):
			Finale.of(self).finish(level)
		if Args.has("finale"):
			Finale.pretend(level)
		_game.floors.unload_floor()
		await _game.floors.load_floor(level)
		_game.elevator.place_at(level)
		if Args.has("finale"):
			_game.floors.announce() # So that its elevator goes where it belongs.
			_camera.make_current()
	if not route.get("moment", []).is_empty():
		FinaleAct.here(self).callv(&"hold", route.moment)
	var station := await sit(_game, route)
	# Fly it once first, so compiling shaders does not count.
	await _pass(route, WARM_UP_SECONDS, screen, station)
	var frames := await _pass(route, route.seconds, screen, station)
	if Args.has("scripts"):
		var watcher: Node = (load("res://game/dev/script_times.gd") as GDScript).new()
		add_child(watcher)
		watcher.watch(_game.floors.floor_root)
		await _pass(route, route.seconds, screen, station)
		print(route.name, "\n  ", "\n  ".join(watcher.report()))
		watcher.queue_free()
	if station != null:
		station.leave()
	var times: PackedFloat64Array = frames.times
	var gpu: PackedFloat64Array = frames.gpu
	# Where the longest frames were, and what each spent its time on, to find their cause.
	var order: Array = range(times.size())
	order.sort_custom(func(a: int, b: int) -> bool: return times[a] > times[b])
	var worst: Array[String] = []
	for i: int in order.slice(0, 8):
		worst.append("%.1f ms, %s, %.1f on the card, at %s" % [times[i], frames.parts[i], gpu[i], frames.places[i]])
	var total := 0.0
	for time: float in times:
		total += time
	times.sort()
	gpu.sort()
	return {
		"name": route.name,
		"frames": times.size(),
		"average_fps": snappedf(times.size() / total * 1000.0, 0.1),
		"median_ms": snappedf(times[times.size() / 2], 0.01),
		"slowest_1_percent_ms": snappedf(times[int(times.size() * 0.99)], 0.01),
		"slowest_ms": snappedf(times[-1], 0.01),
		"slowest_at": worst,
		"median_gpu_ms": snappedf(gpu[gpu.size() / 2], 0.01),
		"draw_calls": RenderingServer.get_rendering_info(
				RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"graphics_memory_mb": snappedf(RenderingServer.get_rendering_info(
				RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, 0.1),
	}


## Uses the station a route names, if any, and `call`s its prop's method. The camera
## then stays in the player's seat, for things only seen from there.
static func sit(game: Game, route: Dictionary) -> ActivityStation:
	if not route.has("station"):
		return null
	var station := game.floors.floor_root.get_node(NodePath(route.station)) as ActivityStation
	station.use(game.player)
	await game.get_tree().create_timer(1.5).timeout
	if route.has("call"):
		station.get_parent().callv(route.call[0], (route.call as Array).slice(1))
		await game.get_tree().create_timer(3.0).timeout
	return station


func _pass(route: Dictionary, seconds: float, screen: RID, station: ActivityStation) -> Dictionary:
	var times := PackedFloat64Array()
	var gpu := PackedFloat64Array()
	var parts := PackedStringArray()
	var places := PackedStringArray()
	var path: Array = route.path
	var up := Building.elevation(int(route.level))
	var start := Time.get_ticks_usec()
	var last := start
	while last - start < seconds * 1000000.0:
		var along := (last - start) / (seconds * 1000000.0) * (path.size() - 1)
		var from: Array = path[int(along)]
		var to: Array = path[mini(int(along) + 1, path.size() - 1)]
		var between := smoothstep(0.0, 1.0, fmod(along, 1.0))
		_camera.global_position = Vector3(lerpf(from[0], to[0], between),
				lerpf(from[1], to[1], between) + up, lerpf(from[2], to[2], between))
		_camera.rotation.y = lerp_angle(deg_to_rad(from[3]), deg_to_rad(to[3]), between)
		_camera.rotation.x = deg_to_rad(from[4]) if from.size() > 4 else 0.0
		if station != null:
			_camera.global_transform = station.view.global_transform
		_drawing = 0
		_drawn = 0
		_physics = 0
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		# Performance.TIME_PROCESS won't do here: it includes drawing, and is the longest of the last second.
		parts.append("%.1f in scripts, %.1f in physics, %.1f in drawing" % [
				(_drawing - last) / 1000.0 if _drawing > 0 else 0.0,
				(now - _physics) / 1000.0 if _physics > 0 else 0.0,
				(_drawn - _drawing) / 1000.0 if _drawn > 0 else 0.0])
		times.append((now - last) / 1000.0)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(screen))
		places.append("%.1f s, [%.1f, %.1f, %.1f]" % [(last - start) / 1000000.0,
				_camera.position.x, _camera.position.y - up, _camera.position.z])
		last = now
	return {"times": times, "gpu": gpu, "parts": parts, "places": places}
