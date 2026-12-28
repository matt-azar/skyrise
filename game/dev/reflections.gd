extends Node
## Looks for reflections with invalid values in them, which black out the walls and
## floors of a whole room. One pixel of a shader that divides by nothing is enough.
## Use through scripts/reflections.

const SMALLEST_SHARE := 0.015 ## Less black than this could be a dark corner.
const DRAWN_AFTER := 14 ## Frames until a reflection that just appeared is drawn.
const MOST_CAUSES := 6
const BRIGHTER := 40.0 ## So that only what has no value at all is black, and not the dark corners.
const STEP := 12 ## Every so many pixels are looked at.

var _camera := Camera3D.new()


func _ready() -> void:
	var game := get_parent() as Game
	game.hud.hide()
	game.player.frozen = true
	game.player.set_process(false)
	_camera.near = 0.04
	_camera.fov = 90.0
	add_child(_camera)
	_camera.make_current()
	var bad := 0
	for id: String in _floors():
		var level := _level_of(id)
		if game.floors.level != level:
			await game.floors.load_floor(level)
			game.elevator.place_at(level)
			await _frames(60)
		var reflections := game.floors.floor_root.find_children("*", "ReflectionProbe", true, false).filter(func(node: Node) -> bool: return (node as Node3D).is_visible_in_tree())
		for reflection: ReflectionProbe in reflections:
			reflection.hide()
		var before := bad
		var sky := game.get_viewport().find_world_3d().environment
		var exposure := sky.tonemap_exposure
		sky.tonemap_exposure = exposure * BRIGHTER
		for reflection: ReflectionProbe in reflections:
			if not await _is_sound(reflection, id):
				bad += 1
		sky.tonemap_exposure = exposure
		print("reflections %s: %d, %d broken" % [id, reflections.size(), bad - before])
	print("reflections checked, %d broken" % bad)
	game.quit(1 if bad > 0 else 0)


func _floors() -> PackedStringArray:
	var chosen := Args.value("reflections").split(",", false)
	if not chosen.is_empty():
		return chosen
	for stop: Dictionary in Building.data().stops:
		if not chosen.has(String(stop.floor)):
			chosen.append(String(stop.floor))
	return chosen


func _level_of(id: String) -> int:
	for stop: Dictionary in Building.data().stops + Building.finale():
		if stop.floor == id:
			return Building.base_of(int(stop.level))
	push_error("No floor is named %s" % id)
	return 1


func _is_sound(reflection: ReflectionProbe, id: String) -> bool:
	_camera.global_position = reflection.global_position
	var worst := 0.0
	var worst_way := 0.0
	await _frames(3)
	var without: Array[float] = []
	for turn: int in 4:
		_camera.rotation_degrees = Vector3(-10.0, turn * 90.0, 0.0)
		without.append(await _black())
	reflection.show()
	await _frames(DRAWN_AFTER)
	for turn: int in 4:
		_camera.rotation_degrees = Vector3(-10.0, turn * 90.0, 0.0)
		var more := await _black() - without[turn]
		if more > worst:
			worst = more
			worst_way = turn * 90.0
	if worst < SMALLEST_SHARE:
		reflection.hide()
		return true
	_camera.rotation_degrees.y = worst_way
	print("broken %s %s: %d%% black" % [id, reflection.name, roundi(worst * 100.0)])
	await _name_causes(reflection, worst * 0.4)
	reflection.hide()
	return false


## Halves what the reflection sees until one thing alone still breaks it.
func _name_causes(reflection: ReflectionProbe, enough: float) -> void:
	var things := get_tree().root.find_children("*", "GeometryInstance3D", true, false).filter(func(node: Node) -> bool: return (node as Node3D).is_visible_in_tree() and (node as VisualInstance3D).layers & reflection.cull_mask != 0)
	var everything := things
	var base := await _black_with(everything, [], reflection)
	for cause: int in MOST_CAUSES:
		if await _black_with(everything, things, reflection) - base < enough:
			return
		var suspects := things
		while suspects.size() > 1:
			var half := suspects.slice(0, suspects.size() / 2)
			suspects = half if await _black_with(everything, half, reflection) - base >= enough else suspects.slice(suspects.size() / 2)
		var found := suspects[0] as GeometryInstance3D
		var look := _look_of(found)
		print("   cause: %s  %s" % [get_tree().root.get_path_to(found), look])
		things = things.filter(func(node: Node) -> bool: return node != found and (look.is_empty() or _look_of(node as GeometryInstance3D) != look))


func _look_of(thing: GeometryInstance3D) -> String:
	var paint := thing.material_override
	if paint == null and thing is MeshInstance3D and (thing as MeshInstance3D).mesh != null and (thing as MeshInstance3D).mesh.get_surface_count() > 0:
		paint = (thing as MeshInstance3D).get_active_material(0)
	elif paint == null and thing is MultiMeshInstance3D and (thing as MultiMeshInstance3D).multimesh != null and (thing as MultiMeshInstance3D).multimesh.mesh != null:
		paint = (thing as MultiMeshInstance3D).multimesh.mesh.surface_get_material(0)
	if paint is ShaderMaterial and (paint as ShaderMaterial).shader != null:
		return (paint as ShaderMaterial).shader.resource_path
	return paint.resource_path if paint != null else ""


## How much is black when the reflection sees only some of the things.
func _black_with(things: Array, seen: Array, reflection: ReflectionProbe) -> float:
	var kept := {}
	for thing: GeometryInstance3D in seen:
		kept[thing] = true
	var layers := {}
	for thing: Variant in things:
		if is_instance_valid(thing) and not kept.has(thing):
			layers[thing] = (thing as VisualInstance3D).layers
			(thing as VisualInstance3D).layers = 0
	reflection.hide()
	await _frames(3)
	reflection.show()
	await _frames(DRAWN_AFTER)
	for thing: Variant in layers:
		if is_instance_valid(thing):
			(thing as VisualInstance3D).layers = layers[thing]
	return await _black()


func _black() -> float:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	var black := 0
	var all := 0
	for y: int in range(4, picture.get_height(), STEP):
		for x: int in range(4, picture.get_width(), STEP):
			all += 1
			if picture.get_pixel(x, y).get_luminance() <= 0.0005:
				black += 1
	return black / float(all)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame
