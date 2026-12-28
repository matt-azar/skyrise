extends Node
## Saves a picture from each fixed view in data/views.json, then quits.
## Use through scripts/shots. With --note=ID it takes that dev note's view instead,
## and with --only=TEXT just the views with that in their name. --quick waits less,
## for slow software rendering.

const SETTLE_FRAMES := 20
const REFLECTION_FRAMES := 120 # Reflection probes draw one at a time after a floor loads.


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
	await _frames(REFLECTION_FRAMES)
	var failures := 0
	var taken := 0
	var used: ActivityStation
	var views: Array = Building.read_json("res://data/views.json").shots
	if Args.has("finale"): # Each of its levels has a file of its own.
		views = []
		var floors := {}
		for stop: Dictionary in Building.finale():
			floors[stop.floor] = true
		for id: String in floors:
			views.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://data/finale/views/%s.json" % id)) as Array)
	if Args.has("note"):
		views = [_view_of_note(Args.value("note"))]
	for view: Dictionary in views:
		if Args.has("only") and not Array(Args.value("only").split(",")).any(func(part: String) -> bool: return String(view.name).contains(part)):
			continue
		taken += 1
		if is_instance_valid(used): # Or what it puts on the screen shows in every later picture.
			used.leave()
			Captions.hush(game)
			await get_tree().create_timer(Player.STATION_SECONDS + 0.5).timeout
		used = null
		var level := int(view.level)
		if view.has("seconds") and not Facts.has(Finale.OPEN): # Of the finale, for somebody who has been everywhere and stayed longest there.
			Finale.borrow_visits()
			for id: String in view.seconds:
				Facts.put(Finale.SECONDS + id, view.seconds[id], ["floor_seconds"])
			game.floors.unload_floor()
		if view.get("bare", false): # Only the city, from a level that may have no stop.
			game.floors.unload_floor()
			game.city_is_visible(true)
		elif game.floors.level != level or view.get("done", false):
			if view.get("done", false): # A level of the finale after its act.
				if view.has("given"):
					Finale.give_up(view.given)
				Finale.of(self).finish(level)
			if view.get("finale", false):
				Finale.pretend(level)
			game.floors.unload_floor()
			await game.floors.load_floor(level)
			game.elevator.place_at(level)
			if view.get("finale", false):
				game.floors.announce() # So that its elevator goes where it belongs.
			await _frames(REFLECTION_FRAMES)
			var net := SecurityNet.of(game)
			while net != null and not net.is_loaded: # Its screens fill up over some seconds.
				await get_tree().process_frame
		if view.get("elevator_open", false):
			game.elevator.open_doors()
			while not game.elevator.is_open():
				await get_tree().physics_frame
		camera.make_current()
		camera.global_position = Vector3(view.at[0], view.at[1] + Building.elevation(level), view.at[2])
		camera.fov = view.get("fov", 75.0)
		camera.rotation_degrees = Vector3(view.pitch, view.yaw, 0)
		if view.has("act"): # A method of the finale's act and its arguments, to go to a moment of it.
			FinaleAct.here(self).callv(view.act[0], (view.act as Array).slice(1))
			await get_tree().create_timer(float(view.get("wait", 0.5))).timeout
		if view.has("moment"): # Of an act that runs by itself: its `hold()` shows that.
			FinaleAct.here(self).callv(&"hold", view.moment)
			await get_tree().create_timer(0.6).timeout
		if view.has("station"):
			var station := game.floors.floor_root.get_node(NodePath(view.station)) as ActivityStation
			if view.get("use", false):
				station.use(game.player)
				used = station
				await get_tree().create_timer(1.5).timeout
			if view.has("call"): # A method of the station's prop and its arguments, to go to a moment.
				station.get_parent().callv(view.call[0], (view.call as Array).slice(1))
				var look: Array = view.get("look", [0, 0]) # Degrees to the right and up
				station.view.rotation_degrees += Vector3(look[1], -look[0], 0)
			camera.global_transform = station.view.global_transform
		if view.has("tell"): # A group, a method and its arguments, such as shutting the player's eyes on 81.
			get_tree().call_group.callv(view.tell)
			await get_tree().create_timer(float(view.get("wait", 1.0))).timeout
		if view.get("as_player", false): # Standing there, with whatever the player wears.
			game.player.place(Vector3(view.at[0], view.at[1] - 1.6 + Building.elevation(level), view.at[2]), camera.rotation.y, camera.rotation.x)
			game.player.camera.make_current()
			await get_tree().create_timer(2.0).timeout
		get_tree().call_group(CctvRecorder.SPARING, &"look")
		await _frames(SETTLE_FRAMES)
		await RenderingServer.frame_post_draw
		var path := directory.path_join(String(view.name) + ".png")
		var error := get_viewport().get_texture().get_image().save_png(path)
		if error != OK:
			failures += 1
			printerr("shots: %s: %s" % [path, error_string(error)])
		else:
			print("shot %s  %d draws, %d triangles" % [path, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		if game.player.station != null: # Or what it shows would cover the next view.
			game.player.station.leave()
			camera.make_current()
	if taken == 0:
		printerr("shots: no such view")
	printerr("shots saved") # For the cloud skill's picture.sh.
	game.quit(1 if failures > 0 or taken == 0 else 0)


func _frames(count: int) -> void:
	if Args.has("quick"):
		count = ceili(count / 6.0)
	for i: int in count:
		await get_tree().process_frame


func _view_of_note(id: String) -> Dictionary:
	var note := Building.read_json(NoteStore.new().folder_of(id).path_join("note.json"))
	NoteStore._follow_moves(note)
	var view: Dictionary = (note.camera as Dictionary).duplicate()
	return view.merged({"name": "note_" + id, "level": note.level})
