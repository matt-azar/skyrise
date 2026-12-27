class_name Game
extends Node3D
## Starts the game, restores the save, and writes it again as the player goes.

signal ready_to_play

const AUTOSAVE_SECONDS := 30.0
const LAST_FRAMES := 5 # Two more than Godot prepares ahead of the card.
## Ways the player's eye is turned behind the loading screen, once around.
const WAYS := 4
const FEWEST_FRAMES := 3 ## Drawn each way at least, and after the last new pipeline.
const FRAMES_FOR_A_REFLECTION := 2
const LONGEST_LOOK := 4.0 # Seconds for all but the fewest frames, however slow the card is.
## Counts every pipeline Godot has to wait for. The rest it makes in the background.
const PIPELINES: Array[Performance.Monitor] = [Performance.PIPELINE_COMPILATIONS_MESH,
		Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW]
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
	add_child(Finale.new())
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
	elif Args.has("reflections"):
		_add_tool("reflections")
	elif Args.has("survey"):
		_add_tool("survey")
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if dev_mode():
			_add_tool("dev_notes")
			if Args.has("finale"):
				_add_tool("finale_steps")
	ready_to_play.emit()


## Dev mode is on whenever the game runs from the project. An exported game
## never has it, and `./play --release` shows the project without it.
static func dev_mode() -> bool:
	return OS.has_feature("editor") and not Args.has("release")


## True for runs that photograph or measure the floors, with nobody playing.
static func is_automated() -> bool:
	return ["shots", "bench", "parts", "rides", "cctv", "gallery", "reflections", "survey"].any(Args.has)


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
		if not Save.read() and Args.has("finale"):
			Finale.borrow_visits()
	var start: Dictionary = Building.data().start
	var saved := Save.section("player")
	var level := int(Args.value("level", str(int(saved.get("level", start.level)))))
	if Args.has("finale") and not Args.has("level") and not Args.has("rides") and saved.is_empty() and Game.dev_mode() and not Args.has("save-dir"):
		level = Finale.FIRST # Somebody trying out the finale.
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
## Nothing moves meanwhile, so nothing notices being looked at.
func _look_around() -> void:
	get_tree().paused = true
	get_viewport().disable_3d = false
	var camera := player.camera
	var ahead := camera.global_transform
	var reflections := floors.find_children("*", "ReflectionProbe", true, false).filter(
			func(probe: ReflectionProbe) -> bool: return probe.global_position.distance_to(ahead.origin) < probe.size.length() + RoomReflections.REACH).size()
	var frames := FEWEST_FRAMES + ceili(float(reflections * FRAMES_FOR_A_REFLECTION) / WAYS)
	var began := Time.get_ticks_msec()
	for way: int in range(1, WAYS + 1): # The last is straight ahead again.
		camera.global_transform = Transform3D(Basis(Vector3.UP, TAU * way / WAYS) * ahead.basis, ahead.origin)
		var left := frames
		var drawn := 0
		var pipelines := _pipelines()
		while left > 0 and (drawn < FEWEST_FRAMES or Time.get_ticks_msec() - began < LONGEST_LOOK * 1000.0 * way / WAYS):
			await get_tree().process_frame
			if _is_closing:
				return
			left -= 1
			drawn += 1
			if _pipelines() != pipelines:
				pipelines = _pipelines()
				left = maxi(left, FEWEST_FRAMES)
		progress = lerpf(0.9, 1.0, float(way) / WAYS)
	camera.global_transform = ahead
	get_tree().paused = false
	await get_tree().physics_frame # The floor is solid again after this.
	await get_tree().physics_frame


func _pipelines() -> int:
	var count := 0
	for monitor: Performance.Monitor in PIPELINES:
		count += int(Performance.get_monitor(monitor))
	return count


## Below the street there is no city to draw and no sky to light things.
func _on_floor_coming() -> void:
	city_is_visible(floors.level > 0 and not Finale.includes(floors.level))


func city_is_visible(now: bool) -> void:
	($City as City).visible = now
	($City as City).wake(City.EDGE if Finale.is_done() else 0.0)
	($Sky as WorldEnvironment).environment = OPEN_AIR if now else UNDERGROUND


func _on_floor_entered(level: int) -> void:
	var stop := Building.stop_at(level)
	hud.show_title(stop.label, stop.name)
