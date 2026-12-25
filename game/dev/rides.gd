extends Node
## Rides the elevator and records how long each ride took and its longest frame,
## as JSON, then quits. Use through scripts/bench --rides.
##
##   --rides=22,1,80   Levels to ride to, one after another, from the lobby. For a level of the
##                     finale, everything before it counts as done. Those without a stop of the
##                     main elevator are changed to at once
##   --loads           Reads floors on the main thread and prints what comes in, for
##                     scripts/bench --loads
##   --at-once         Changes the floor without the elevator, as on the basement's stairs
##   --pieces          Also lists the long frames and the slowest things to add

const LONG_MS := 50.0
const AFTER_SECONDS := 10.0 # Kept watching once the doors are open, out on the floor.
const COMPILED: Dictionary[String, Performance.Monitor] = {
	"mesh": Performance.PIPELINE_COMPILATIONS_MESH,
	"surface": Performance.PIPELINE_COMPILATIONS_SURFACE,
	"draw": Performance.PIPELINE_COMPILATIONS_DRAW,
	"special": Performance.PIPELINE_COMPILATIONS_SPECIALIZATION,
}

var _game: Game
var _times := PackedFloat64Array()
var _watching := false
var _last := 0
var _pre_draw := 0
var _post_draw := 0
var _doing := ""
var _compiled: Dictionary[String, int] = {}
var _long_frames: Array[String] = []
var _costs: Dictionary[String, int] = {}
var _slowest: Dictionary[String, int] = {}


func _ready() -> void:
	_game = get_parent() as Game
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 120 # So a free processor is not spent on needless frames.
	get_tree().process_frame.connect(_on_frame)
	RenderingServer.frame_pre_draw.connect(func() -> void: _pre_draw = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _post_draw = Time.get_ticks_usec())
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	FloorManager.reads_ahead = not Args.has("loads") # Also without a screen, to measure the same thing.
	_game.floors.added.connect(_on_added)
	var results: Array[Dictionary] = []
	await get_tree().create_timer(2.0).timeout
	for asked: String in Args.value("rides").split(","):
		var level := asked.to_int()
		if Finale.includes(level):
			_open_the_way(level)
		if Args.has("at-once") or not _can_ride_to(level):
			results.append(await _swap(level))
		else:
			results.append(await _ride(level))
		print("ride ", JSON.stringify(results[-1]))
		if Args.has("pieces"):
			_print_pieces()
	var report := {
		"card": RenderingServer.get_video_adapter_name(),
		"load_average": FileAccess.get_file_as_string("/proc/loadavg").get_slice(" ", 0).to_float(),
		"rides": results,
	}
	var path := Args.value("out")
	if not path.is_empty():
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(report, "  ") + "\n")
	_game.quit()


## As for a player who has been everywhere and done every act before this level.
func _open_the_way(level: int) -> void:
	Finale.pretend(level)
	Facts.put(Finale.OPEN, true, ["finale"])
	Facts.put(Finale.LAMP, true, ["finale"])
	for before: int in Finale.levels():
		if before == level:
			break
		Facts.put("finale:act:%d" % before, true, ["finale"])
	if level != Finale.FIRST: # The main elevator goes to the others only after the end.
		Facts.put(Finale.DONE, true, ["finale"])
	_game.floors.announce() # The elevator gets its new buttons now and not on the way.


## The rest of the finale is reached through its gates, so its floors are changed at once.
func _can_ride_to(level: int) -> bool:
	return not Finale.includes(level) or level in [Finale.FIRST, Finale.SHORE, Finale.MOON]


func _on_frame() -> void:
	var now := Time.get_ticks_usec()
	if _watching:
		var took := (now - _last) / 1000.0
		_times.append(took)
		if took > 25.0:
			_long_frames.append("%d ms at %.1f s, %s (scripts %d, drawing %d, rest %d)%s" % [took, _sum() / 1000.0, _doing,
					(_pre_draw - _last) / 1000, (_post_draw - _pre_draw) / 1000, (now - _post_draw) / 1000, _why()])
	_last = now
	for id: String in COMPILED:
		_compiled[id] = int(Performance.get_monitor(COMPILED[id]))
	if _game.floors.has_method(&"doing"):
		_doing = _game.floors.call(&"doing")


## What the engine says about the frame that just ended.
func _why() -> String:
	var found := ", drawing set up in %d ms" % (
			RenderingServer.get_frame_setup_time_cpu()
			+ RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()))
	for id: String in COMPILED:
		var more: int = int(Performance.get_monitor(COMPILED[id])) - int(_compiled.get(id, 0))
		if more > 0:
			found += ", %d %s pipelines" % [more, id]
	return found


## Adds the kinds of materials that props made in code, and the shaders in use, to
## FloorManager.LOOKS.
func _note_looks() -> void:
	var looks := Resource.new()
	if ResourceLoader.exists(FloorManager.LOOKS):
		looks = load(FloorManager.LOOKS)
	var known: Array = looks.get_meta(&"looks", [])
	var kinds := known.map(func(look: StandardMaterial3D) -> String: return str(_kind_of(look)))
	var needed: Array[int] = []
	var shaders: Array[String] = []
	for node: Node in _game.floors.floor_root.find_children("*", "GeometryInstance3D", true, false):
		var found: Array[Material] = [(node as GeometryInstance3D).material_override]
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
			for i: int in (node as MeshInstance3D).get_surface_override_material_count():
				found.append((node as MeshInstance3D).get_surface_override_material(i))
		elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
			mesh = (node as MultiMeshInstance3D).multimesh.mesh
		elif node is GPUParticles3D:
			mesh = (node as GPUParticles3D).draw_pass_1
		elif node is CPUParticles3D:
			mesh = (node as CPUParticles3D).mesh
		for i: int in mesh.get_surface_count() if mesh != null else 0:
			found.append(mesh.surface_get_material(i))
		for material: Material in found:
			var kind := _kind_of(material as StandardMaterial3D)
			var shader: Shader = (material as ShaderMaterial).shader if material is ShaderMaterial else null
			if shader != null and shader.resource_path.get_extension() == "gdshader" and shader.resource_path not in shaders:
				shaders.append(shader.resource_path)
			if material is not StandardMaterial3D:
				continue
			if str(kind) not in kinds:
				var look := StandardMaterial3D.new()
				for id: String in kind:
					look.set(id, kind[id])
				kinds.append(str(kind))
				known.append(look)
			var number := kinds.find(str(kind))
			if number not in needed:
				needed.append(number)
	looks.set_meta(&"looks", known)
	var needs: Dictionary = looks.get_meta(&"floors", {})
	needs[Building.stop_at(_game.floors.level).floor] = needed
	looks.set_meta(&"floors", needs)
	var by_floor: Dictionary = looks.get_meta(&"shaders", {})
	shaders.sort()
	by_floor[Building.stop_at(_game.floors.level).floor] = shaders
	looks.set_meta(&"shaders", by_floor)
	ResourceSaver.save(looks, FloorManager.LOOKS)


## What decides which shader a material needs: its switches, not its colors.
func _kind_of(material: StandardMaterial3D) -> Dictionary:
	var kind := {}
	if material == null:
		return kind
	for property: Dictionary in material.get_property_list():
		var id: String = property.name
		if property.usage & PROPERTY_USAGE_STORAGE and property.type in [TYPE_BOOL, TYPE_INT] \
				and not id.begins_with("resource_") and id != "render_priority" \
				and material.get(id) != ClassDB.class_get_property_default_value(&"StandardMaterial3D", id):
			kind[id] = material.get(id)
	return kind


func _sum() -> float:
	var total := 0.0
	for time: float in _times:
		total += time
	return total


func _on_added(piece: Node, microseconds: int) -> void:
	if Args.has("loads"):
		print("added ", piece.name)
	var kind := piece.scene_file_path.get_file().get_basename()
	if kind.is_empty():
		kind = piece.get_parent().name
	_costs[kind] = _costs.get(kind, 0) + microseconds
	_slowest[kind] = maxi(_slowest.get(kind, 0), microseconds)


func _print_pieces() -> void:
	for line: String in _long_frames:
		print("   ", line)
	var kinds: Array[String] = _costs.keys()
	var total := 0
	for kind: String in kinds:
		total += _costs[kind]
	print("   pieces: %d ms in all" % (total / 1000))
	kinds.sort_custom(func(a: String, b: String) -> bool: return _costs[a] > _costs[b])
	for kind: String in kinds.slice(0, 25):
		print("   %6.1f ms, at most %5.1f ms: %s" % [_costs[kind] / 1000.0, _slowest[kind] / 1000.0, kind])
	kinds.sort_custom(func(a: String, b: String) -> bool: return _slowest[a] > _slowest[b])
	print("   longest: ", ", ".join(kinds.slice(0, 15).map(func(kind: String) -> String: return "%s %.0f ms" % [kind, _slowest[kind] / 1000.0])))


func _ride(level: int) -> Dictionary:
	var elevator := _game.elevator
	var from := elevator.level
	_game.player.place(elevator.global_position + Vector3.UP * 0.02, PI, 0.0)
	elevator.open_doors()
	while not elevator.is_open():
		await get_tree().process_frame
	_times.clear()
	_long_frames.clear()
	Shapes.asked = 0
	_costs.clear()
	_slowest.clear()
	_watching = true
	var began := Time.get_ticks_msec()
	elevator.ride_to(level)
	while elevator.destination != 0:
		await get_tree().process_frame
	await get_tree().process_frame # Counts the frame it arrived in.
	var riding := _times.duplicate()
	var seconds := (Time.get_ticks_msec() - began) / 1000.0
	while not elevator.is_open():
		await get_tree().process_frame
	if Args.has("loads"):
		_note_looks()
	else:
		await _walk(level)
	_watching = false
	var after := _times.slice(riding.size())
	var long := 0
	for time: float in riding:
		long += int(time > LONG_MS)
	riding.sort()
	after.sort()
	var long_after := after.size() - after.bsearch(LONG_MS)
	return {
		"from": from,
		"to": level,
		"floor": Building.stop_at(level).floor,
		"seconds": snappedf(seconds, 0.1),
		"frames": riding.size(),
		"longest_ms": snappedf(riding[-1], 0.1),
		"second_longest_ms": snappedf(riding[-2], 0.1),
		"over_50_ms": long,
		"longest_after_ms": snappedf(after[-1], 0.1),
		"over_50_ms_after": long_after,
		"asked_the_card": Shapes.asked,
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
	}


## Changes the floor without the elevator.
func _swap(level: int) -> Dictionary:
	_times.clear()
	_long_frames.clear()
	_costs.clear()
	_slowest.clear()
	var swapped: Array[int] = []
	var note := func() -> void: swapped.append(Time.get_ticks_msec())
	_game.floors.coming.connect(note, CONNECT_ONE_SHOT)
	_watching = true
	var began := Time.get_ticks_msec()
	await _game.floors.load_floor(level, false, func(node: Node) -> bool: return node is BasementStair)
	var filling := (Time.get_ticks_msec() - swapped[0]) / 1000.0
	var seconds := (Time.get_ticks_msec() - began) / 1000.0
	await get_tree().create_timer(3.0).timeout
	_watching = false
	if Args.has("loads"):
		_note_looks()
	_times.sort()
	return {
		"to": level,
		"floor": Building.stop_at(level).floor,
		"at_once": true,
		"seconds": snappedf(seconds, 0.1),
		"seconds_after_the_swap": snappedf(filling, 0.1),
		"longest_ms": snappedf(_times[-1], 0.1),
		"second_longest_ms": snappedf(_times[-2], 0.1),
	}


## Steps out and follows the floor's route from data/views.json, looking around.
func _walk(level: int) -> void:
	var path: Array = [[0, 1.67, 0, 180], [0, 1.67, 2.4, 180], [0, 1.67, 2.4, 0]]
	for route: Dictionary in Building.read_json("res://data/views.json").routes:
		if int(route.level) == level:
			path = [[0, 1.67, 0, 180]] + (route.path as Array)
			break
	var up := Building.elevation(level) - 1.67
	var began := Time.get_ticks_msec()
	var player := _game.player
	player.frozen = true
	while true:
		var along := (Time.get_ticks_msec() - began) / 1000.0 / AFTER_SECONDS * (path.size() - 1)
		if along >= path.size() - 1:
			break
		var from: Array = path[int(along)]
		var to: Array = path[int(along) + 1]
		var part := fmod(along, 1.0)
		player.place(Vector3(lerpf(from[0], to[0], part), lerpf(from[1], to[1], part) + up, lerpf(from[2], to[2], part)),
				lerp_angle(deg_to_rad(from[3]), deg_to_rad(to[3]), part), 0.0)
		await get_tree().process_frame
	player.frozen = false
