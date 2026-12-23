extends Node
## Saves a picture from each fixed view in data/views.json, then quits.
## Use through scripts/shots.

const SETTLE_FRAMES := 20


func _ready() -> void:
	var game := get_parent() as Game
	var directory := Args.value("shots")
	DirAccess.make_dir_recursive_absolute(directory)
	game.hud.hide()
	game.player.frozen = true
	game.player.set_process(false)
	var camera := Camera3D.new()
	camera.near = 0.04
	camera.far = 6000.0
	camera.fov = 75.0
	add_child(camera)
	camera.make_current()
	var failures := 0
	for view: Dictionary in Building.read_json("res://data/views.json").shots:
		var level := int(view.level)
		if game.floors.level != level:
			await game.floors.load_floor(level)
			game.elevator.place_at(level)
		if view.get("elevator_open", false):
			game.elevator.open_doors()
			while not game.elevator.is_open():
				await get_tree().physics_frame
		camera.global_position = Vector3(view.at[0], view.at[1] + Building.elevation(level), view.at[2])
		camera.rotation_degrees = Vector3(view.pitch, view.yaw, 0)
		if view.has("station"):
			var station := game.floors.floor_root.get_node(NodePath(view.station)) as ActivityStation
			camera.global_transform = station.view.global_transform
		for i: int in SETTLE_FRAMES:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var path := directory.path_join(String(view.name) + ".png")
		var error := get_viewport().get_texture().get_image().save_png(path)
		if error != OK:
			failures += 1
			printerr("shots: %s: %s" % [path, error_string(error)])
		else:
			print("shot ", path)
	get_tree().quit(1 if failures > 0 else 0)
