class_name Game
extends Node3D
## Starts the game, restores the save, and writes it again as the player goes.

signal ready_to_play

const AUTOSAVE_SECONDS := 30.0
const LAST_FRAMES := 5 # Two more than Godot prepares ahead of the card.
const OPEN_AIR := preload("res://art/blue_hour.tres")
const UNDERGROUND := preload("res://art/underground.tres")

var playing := false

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
	if not playing or Args.has("shots") or Args.has("bench") or Args.has("parts") or Args.has("rides") or Args.has("cctv") or Args.has("gallery"):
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
	if Args.has("warm"):
		for stop: Dictionary in Building.stops():
			FloorManager.compile(stop.floor)
	Lettering.prepare(self)
	var resumed := int(saved.get("level", 0)) == level
	if not await floors.load_floor(level):
		push_error("Cannot load level %d" % level)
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
	floors.announce()


## Below the street there is no city to draw and no sky to light things.
func _on_floor_coming() -> void:
	city_is_visible(floors.level > 0)


func city_is_visible(now: bool) -> void:
	($City as Node3D).visible = now
	($Sky as WorldEnvironment).environment = OPEN_AIR if now else UNDERGROUND


func _on_floor_entered(level: int) -> void:
	var stop := Building.stop_at(level)
	hud.show_title(stop.label, stop.name)
