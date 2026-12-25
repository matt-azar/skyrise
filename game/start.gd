extends CanvasLayer
## The loading screen, and the first thing the game runs. It reads the game in the
## background, starts it, and goes away once the player can move.
##
## Name none of the game's larger classes here. Godot would read them, and all that they
## name, before it could draw this screen.

const GAME := "res://game/main.tscn"
const CITY := "res://game/city/generated/blocks.scn" ## Read ahead, as the city asks for it at once.
const READING := 0.15 ## The part of the bar for reading the game itself.
const FADE_SECONDS := 0.5
const EASE := 8.0 ## How fast the bar catches up with the loading.

var _game: Node
var _reached := 0.0
var _is_closing := false
var _was_mute := false

@onready var _cover: Control = %Cover
@onready var _bar: Control = %Bar
@onready var _first: Label = %First


func _ready() -> void:
	QuickScenes.start()
	_bar.anchor_right = 0.0
	_first.hide()
	_was_mute = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true) # A floor can be heard before it is seen.
	if Args.has("startup"):
		get_tree().root.add_child.call_deferred((load("res://game/dev/startup.gd") as GDScript).new())
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless": # There Godot reads only in turn, as for floors.
		await RenderingServer.frame_post_draw # So that this screen is up first.
	var kept: Array[Resource] = await _read([GAME, CITY])
	_game = (kept[0] as PackedScene).instantiate()
	_game.connect(&"ready_to_play", _leave)
	get_tree().root.add_child(_game)
	if _is_closing:
		_game.call(&"quit")


func _process(delta: float) -> void:
	if is_instance_valid(_game):
		_reached = lerpf(READING, 1.0, _game.get(&"progress"))
		_first.visible = _game.get(&"is_first_start")
	_bar.anchor_right = lerpf(_bar.anchor_right, _reached, 1.0 - exp(-EASE * delta))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_is_closing = true # Once the game is there, it sees to this by itself.


## Keeps keys from opening the menu under this screen.
func _input(_event: InputEvent) -> void:
	if _game == null or not _game.get(&"playing"):
		get_viewport().set_input_as_handled()


func _read(paths: Array[String]) -> Array[Resource]:
	var found: Array[Resource] = []
	paths = paths.filter(ResourceLoader.exists)
	if DisplayServer.get_name() == "headless":
		for path: String in paths:
			found.append(load(path))
		return found
	for path: String in paths:
		ResourceLoader.load_threaded_request(path)
	for path: String in paths:
		var share: Array = []
		while ResourceLoader.load_threaded_get_status(path, share) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_reached = maxf(_reached, READING * float(share[0]))
			await get_tree().process_frame
		found.append(ResourceLoader.load_threaded_get(path))
	return found


func _leave() -> void:
	AudioServer.set_bus_mute(0, _was_mute)
	if Args.has("shots") or Args.has("bench") or Args.has("parts"): # Never in a picture.
		queue_free()
		return
	var tween := create_tween()
	tween.tween_property(_cover, "modulate:a", 0.0, FADE_SECONDS)
	tween.tween_callback(queue_free)
