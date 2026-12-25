class_name CctvRecorder
extends Node
## Takes a still from each of a floor's security cameras, one in each frame.
## The elevator does this behind its shut doors, before the floor goes away.

## Things in this group leave undrawn what the player can't see. `all_drawn(on)` tells them to draw everything meanwhile.
const SPARING := &"draws_what_is_seen"
const PATIENCE := 2500 # Milliseconds. A slow computer does the rest next time.

var _task := -1
var _next: Dictionary[String, int] = {} # Where to go on, for each floor.


## Takes stills of the loaded floor into FOLDER/<floor>.zip. The files are packed
## in the background. Returns how many there are.
func record(floors: FloorManager, folder := Cctv.our_folder(), patience := PATIENCE) -> int:
	if not floors.is_complete or not floors.floor_root.has_node(^"Cameras") or DisplayServer.get_name() == "headless":
		return 0
	var main := get_viewport()
	var eye := SubViewport.new()
	eye.size = Cctv.SIZE
	eye.msaa_3d = main.msaa_3d
	eye.screen_space_aa = main.screen_space_aa
	eye.use_occlusion_culling = main.use_occlusion_culling
	eye.positional_shadow_atlas_size = 2048
	eye.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var lens := Camera3D.new()
	lens.fov = Cctv.FIELD
	lens.near = 0.06
	lens.far = 6000.0
	lens.cull_mask = 1 | City.OUTDOORS
	var world := floors.get_world_3d()
	if world.environment != null: # The same light and air, without the costly parts.
		var air := world.environment.duplicate() as Environment
		air.ssil_enabled = false
		air.ssr_enabled = false
		lens.environment = air
	eye.add_child(lens)
	floors.add_child(eye)
	lens.make_current()
	var images: Dictionary[String, Image] = {}
	var floor_id: String = Building.stop_at(floors.level).floor
	var cameras := floors.floor_root.get_node(^"Cameras").get_children()
	var first: int = _next.get(floor_id, 0) % cameras.size()
	var start := Time.get_ticks_msec()
	if get_tree().has_group(SPARING):
		get_tree().call_group(SPARING, &"all_drawn", true)
		await get_tree().process_frame # What is hidden behind walls is worked out from the frame before.
		await RenderingServer.frame_post_draw
	for i: int in cameras.size():
		if Time.get_ticks_msec() - start > patience:
			break
		_next[floor_id] = first + i + 1
		var camera := cameras[(first + i) % cameras.size()] as SecurityCamera
		camera.hide() # Or it would see the inside of its own glass.
		lens.global_transform = camera.lens()
		eye.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		images[String(camera.get_meta(&"camera"))] = eye.get_texture().get_image()
		camera.show()
		await get_tree().process_frame # Every other frame is the cab's alone.
	get_tree().call_group(SPARING, &"all_drawn", false)
	eye.queue_free()
	finish()
	_task = WorkerThreadPool.add_task(_pack.bind(images, folder, floor_id))
	if folder == Cctv.our_folder():
		Save.section("cctv")[floor_id] = Time.get_unix_time_from_system()
	return images.size()


## Waits until everything is written.
func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _exit_tree() -> void:
	finish()


static func _pack(images: Dictionary[String, Image], folder: String, floor_id: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join(floor_id + ".zip")
	var packed: Dictionary[String, PackedByteArray] = {}
	var old := ZIPReader.new()
	if FileAccess.file_exists(path) and old.open(path) == OK: # Cameras that had no turn this time.
		for file: String in old.get_files():
			packed[file.get_basename()] = old.read_file(file)
		old.close()
	for id: String in images:
		images[id].convert(Image.FORMAT_RGB8)
		packed[id] = images[id].save_webp_to_buffer(true, 0.78)
	var zip := ZIPPacker.new()
	if zip.open(path + ".tmp") != OK:
		push_error("Cannot write %s" % path)
		return
	for id: String in packed:
		zip.start_file(id + ".webp")
		zip.write_file(packed[id])
		zip.close_file()
	zip.close()
	DirAccess.rename_absolute(path + ".tmp", path)
