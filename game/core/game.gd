class_name Game
extends Node3D
## Starts the game, restores the save, and writes it again as the player goes.

signal ready_to_play

const AUTOSAVE_SECONDS := 30.0
const LAST_FRAMES := 5 # Two more than Godot prepares ahead of the card.
## Ways the player's eye is turned behind the loading screen, once around.
const WAYS := 4
const FEWEST_FRAMES := 3 ## Drawn once all of a view is in sight.
const NEAREST := 1.0 ## How far the eye sees at first, in meters, and how much farther each frame.
const FARTHER := 1.6
const CREEP := 0.005 ## The part of the way that the bar goes in each frame while it isn't known how much is left.
const FRAMES_FOR_A_REFLECTION := 2
const LONGEST_LOOK := 4.0 # Seconds for the reflections. The rest are drawn once the player sees them.
const LONGEST_LOOK_LATER := 1.5 # On any other start.
## Says which shaders the last start had. It lies with Godot's own, so both go together.
const PREPARED := "user://shader_cache/prepared.txt"
const OPEN_AIR := preload("res://art/blue_hour.tres")
const UNDERGROUND := preload("res://art/underground.tres")

var playing := false
## How far starting has come, from 0 to 1, for the loading screen.
var progress := 0.0
## True while starting for the first time after an update, when the card has shaders to
## make ready, which takes longer.
var is_first_start := false

var _is_closing := false

@onready var player: Player = $Player
@onready var elevator: Elevator = $Elevator
@onready var floors: FloorManager = $Floors
@onready var hud: Hud = $Hud


func _ready() -> void:
	player.pause_requested.connect(hud.open_pause)
	player.prompt_changed.connect(hud.show_prompt)
	player.hint_changed.connect(hud.show_hint)
	player.station_changed.connect(hud.set_using)
	hud.quit_requested.connect(quit)
	floors.floor_entered.connect(_on_floor_entered)
	floors.coming.connect(_on_floor_coming) # Before its props, which may change the sky.
	elevator.arrived.connect(func(_level: int) -> void: store())
	player.frozen = true
	await _start()
	if _is_closing:
		return
	player.frozen = false
	playing = true
	var timer := Timer.new()
	timer.wait_time = AUTOSAVE_SECONDS
	timer.timeout.connect(store)
	add_child(timer)
	timer.start()
	if Args.has("shots"):
		_add_tool("shots")
	elif Args.has("bench"):
		_add_tool("bench")
	elif Args.has("cctv"):
		_add_tool("cctv_tool")
	elif Args.has("gallery"):
		_add_tool("gallery")
	elif Args.has("parts"):
		_add_tool("parts")
	elif Args.has("rides"):
		_add_tool("rides")
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if dev_mode():
			_add_tool("dev_notes")
	ready_to_play.emit()


## Dev mode is on whenever the game runs from the project. An exported game
## never has it, and `./play --release` shows the project without it.
static func dev_mode() -> bool:
	return OS.has_feature("editor") and not Args.has("release")


## True for runs that photograph or measure the floors, with nobody playing.
static func is_automated() -> bool:
	return ["shots", "bench", "parts", "rides", "cctv", "gallery"].any(Args.has)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit()


## Closes the game. Use this instead of SceneTree.quit(). If shaders or files are
## still queued in the background when it closes, Godot 4.7 can wait forever: a
## thread that wakes and sees them goes back to sleep without saying it may stop.
func quit(code := 0) -> void:
	if _is_closing:
		return
	_is_closing = true
	store()
	_go_dark()
	# Playing sounds are only let go after the next mix, and Godot complains if
	# it closes before then.
	process_mode = Node.PROCESS_MODE_DISABLED
	AudioServer.set_bus_mute(0, true)
	for sound: Node in find_children("*", "AudioStreamPlayer", true, false) \
			+ find_children("*", "AudioStreamPlayer3D", true, false):
		sound.call(&"stop")
	await get_tree().create_timer(0.1).timeout
	# Drawing and new props would ask for more shaders.
	get_viewport().disable_3d = true
	floors.hide()
	await floors.halt()
	_leave(get_tree(), self, code)


## The last of closing, which outlives the game itself. Everything in it goes while
## frames are still drawn, so that the card is done with it all before Godot stops.
static func _leave(tree: SceneTree, game: Node, code: int) -> void:
	await _finish_background_work(tree)
	game.queue_free()
	for i: int in LAST_FRAMES:
		await tree.process_frame
	await _finish_background_work(tree)
	QuickScenes.stop()
	tree.quit(code)


## The queue is served in order, so all that was in it has begun once this is done.
static func _finish_background_work(tree: SceneTree) -> void:
	var last := WorkerThreadPool.add_task(func() -> void: pass)
	while not WorkerThreadPool.is_task_completed(last):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(last)


## Closing in the middle of a ride can take a few seconds.
func _go_dark() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var layer := CanvasLayer.new()
	layer.layer = 128
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	var words := Label.new()
	words.text = "Closing"
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override(&"font_size", 32)
	words.modulate.a = 0.6
	layer.add_child(words)
	# Not at once: the window is busy while it tells everything that it is closing.
	get_tree().root.add_child.call_deferred(layer)


func _physics_process(_delta: float) -> void:
	if playing and elevator.destination == 0 and not elevator.passenger_in_cab():
		floors.follow(player)


## Writes the save. Automated runs that measure or photograph never do.
func store() -> void:
	if not playing or is_automated() or Args.has("startup"):
		return
	floors.capture()
	var state := {}
	if elevator.destination != 0 and not floors.is_complete:
		state = {"level": elevator.destination, "in_elevator": true} # Mid-ride.
	else:
		var at := player.global_position - Vector3.UP * Building.elevation(floors.level)
		state = {
			"level": floors.level,
			"in_elevator": elevator.passenger_in_cab() or elevator.passenger_in_doorway(),
			"at": [at.x, at.y, at.z],
			"yaw": player.yaw,
			"pitch": player.pitch,
		}
	Save.data["player"] = state
	Save.write()


## Loads from game/dev by name, so an export can leave that folder out.
func _add_tool(id: String) -> void:
	var tool_node := (load("res://game/dev/%s.gd" % id) as GDScript).new() as Node
	tool_node.name = id.to_pascal_case()
	add_child(tool_node)


func _start() -> void:
	if not Args.has("new"):
		Save.read()
	var start: Dictionary = Building.data().start
	var saved := Save.section("player")
	var level := int(Args.value("level", str(int(saved.get("level", start.level)))))
	if Building.stop_at(level).is_empty():
		level = int(start.level)
	var is_seen := DisplayServer.get_name() != "headless" and not is_automated()
	var shaders := _shaders_wanted() if is_seen else ""
	get_viewport().disable_3d = is_seen # Drawing it behind the loading screen would only slow that down.
	is_first_start = is_seen and FileAccess.get_file_as_string(PREPARED) != shaders
	var floor_from := 0.0
	if Args.has("warm"):
		floor_from = 0.5
		await floors.compile_all(func(share: float) -> void: progress = share * floor_from)
	if is_seen and not is_first_start:
		_ask_for_shaders() # They are kept from the last time, and come in with the floor.
	Lettering.prepare(self)
	floors.progressed.connect(func(share: float) -> void: progress = lerpf(floor_from, 0.9, share))
	var resumed := int(saved.get("level", 0)) == level
	if not await floors.load_floor(level):
		push_error("Cannot load level %d" % level)
		get_viewport().disable_3d = false
		return
	elevator.place_at(level)
	var up := Vector3.UP * Building.elevation(level)
	var at: Variant = saved.get("at")
	if resumed and not saved.get("in_elevator", false) and at is Array and at.size() == 3:
		player.place(Vector3(at[0], maxf(at[1], Building.elevation(floors.base) - up.y) + 0.02, at[2]) + up, saved.yaw, saved.pitch)
	elif not resumed and level == int(start.level):
		player.place(Vector3(start.at[0], 0.02, start.at[1]) + up, deg_to_rad(start.yaw), 0.0)
	else:
		player.place(elevator.global_position + Vector3.UP * 0.02, PI, 0.0)
		elevator.open_doors()
	if is_seen:
		await _look_around()
	if is_first_start:
		DirAccess.make_dir_recursive_absolute(PREPARED.get_base_dir())
		var file := FileAccess.open(PREPARED, FileAccess.WRITE)
		if file != null:
			file.store_string(shaders)
	floors.announce()


## What the shaders depend on: the engine, the card and the shaders themselves.
func _shaders_wanted() -> String:
	var parts: Array[String] = [Engine.get_version_info().string, RenderingServer.get_video_adapter_name(),
			RenderingServer.get_video_adapter_api_version()]
	for path: String in FloorManager.shader_files() + [FloorManager.LOOKS]:
		parts.append(FileAccess.get_md5(path))
	return "\n".join(parts).md5_text()


## Draws what the player will see first, all the way around, while the loading screen
## still covers it. Otherwise pipelines and reflections would hold up the first frames.
## On a first start it comes into sight a little at a time, as each frame waits for
## whatever is new in it, and the bar should go on. Nothing moves meanwhile, so nothing
## notices being looked at.
func _look_around() -> void:
	get_tree().paused = true
	var camera := player.camera
	var ahead := camera.global_transform
	var far := camera.far
	var reflections: Array[Node] = floors.find_children("*", "ReflectionProbe", true, false).filter(
			func(probe: ReflectionProbe) -> bool: return probe.visible)
	for probe: ReflectionProbe in reflections:
		probe.hide()
	# 3D stays off while Godot's threads make the pipelines for everything there is. Parts of
	# drawing the floor would wait in line behind them, and so would all of the physics.
	PhysicsServer3D.set_active(false)
	await _work_off(0.91)
	if is_first_start:
		await _ask_for_pipelines(false)
		await _work_off(0.92)
		_ask_for_shaders()
		await _work_off(0.93)
	await _ask_for_pipelines(true)
	await _work_off(0.95)
	PhysicsServer3D.set_active(true)
	get_viewport().disable_3d = false
	if _is_closing:
		return
	for way: int in range(1, WAYS + 1): # The last is straight ahead again.
		camera.global_transform = Transform3D(Basis(Vector3.UP, TAU * way / WAYS) * ahead.basis, ahead.origin)
		camera.far = NEAREST if is_first_start else far
		while camera.far < far:
			await _draw(1)
			camera.far = minf(camera.far * FARTHER, far)
		await _draw(FEWEST_FRAMES)
		progress = lerpf(0.95, 0.98, float(way) / WAYS)
	var began := Time.get_ticks_msec()
	reflections.sort_custom(func(a: ReflectionProbe, b: ReflectionProbe) -> bool:
		return a.global_position.distance_squared_to(ahead.origin) < b.global_position.distance_squared_to(ahead.origin))
	for i: int in reflections.size(): # The nearest first, and as many as there is time for.
		(reflections[i] as ReflectionProbe).show()
		if Time.get_ticks_msec() - began < (LONGEST_LOOK if is_first_start else LONGEST_LOOK_LATER) * 1000.0:
			await _draw(FRAMES_FOR_A_REFLECTION)
			progress = lerpf(0.98, 1.0, float(i + 1) / reflections.size())
	get_tree().paused = false
	await get_tree().physics_frame # The floor is solid again after this.
	await get_tree().physics_frame


## Has Godot make the shaders for baked light, which it otherwise starts on at the first
## sight of such light, while that frame waits. Drawing for a bake turns them on, and an
## empty mesh will do. When they are all new, this has to come last: loading a floor and
## first drawing it wait for all the shaders there are, and would wait for these as well.
func _ask_for_shaders() -> void:
	var nothing := ArrayMesh.new()
	RenderingServer.bake_render_uv2(nothing.get_rid(), [], Vector2i(4, 4))


## Has Godot start on the pipelines for everything there is, in sight or not. It does so
## whenever it draws in 3D, and starts again at the first baked light and the first
## reflection. So this draws an empty place that can have both.
func _ask_for_pipelines(lit: bool) -> void:
	var place := SubViewport.new()
	place.own_world_3d = true
	place.size = Vector2i(16, 16)
	place.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	place.add_child(Camera3D.new())
	if lit:
		place.add_child(ReflectionProbe.new())
		var light := LightmapGI.new()
		light.light_data = LightmapGIData.new()
		place.add_child(light)
	add_child(place)
	await _draw(FEWEST_FRAMES)
	place.queue_free()


func _draw(frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame


## Waits for what Godot has queued in the background, while the bar creeps on.
func _work_off(until: float) -> void:
	var last := WorkerThreadPool.add_task(func() -> void: pass)
	while not WorkerThreadPool.is_task_completed(last):
		progress = lerpf(progress, until, CREEP)
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(last)
	progress = until


## Below the street there is no city to draw and no sky to light things.
func _on_floor_coming() -> void:
	city_is_visible(floors.level > 0)


func city_is_visible(now: bool) -> void:
	($City as Node3D).visible = now
	($Sky as WorldEnvironment).environment = OPEN_AIR if now else UNDERGROUND


func _on_floor_entered(level: int) -> void:
	var stop := Building.stop_at(level)
	hud.show_title(stop.label, stop.name)
