extends Node
## Measures starting the game, prints it as JSON, then quits. Once the player could
## move, it turns them once around where they stand, as anyone would, and counts the
## long frames. Use through scripts/bench --startup.

const LONG_MS := 50.0
const STILL_MS := 500.0
const TURN_SECONDS := 8.0
const AFTER_SECONDS := 4.0

var _last := 0
var _longest_wait := 0.0
var _first := 0
var _playing := false
var _times := PackedFloat64Array()
var _steps: Dictionary[String, int] = {} # When each step of the loading was first seen.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last = Time.get_ticks_usec()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 120
	get_tree().process_frame.connect(_on_frame)
	RenderingServer.frame_post_draw.connect(func() -> void: _first = Time.get_ticks_msec(), CONNECT_ONE_SHOT)
	while _game() == null or not _game().playing:
		if _game() != null:
			_note(_game().floors.doing())
		await get_tree().process_frame
	var began := Time.get_ticks_msec()
	_note("playing")
	_playing = true
	var game := _game()
	var from := game.player.yaw
	while Time.get_ticks_msec() - began < (TURN_SECONDS + AFTER_SECONDS) * 1000.0:
		game.player.yaw = from + TAU * minf((Time.get_ticks_msec() - began) / 1000.0 / TURN_SECONDS, 1.0)
		await get_tree().process_frame
	var long := Array(_times).filter(func(time: float) -> bool: return time > LONG_MS)
	var sorted := _times.duplicate()
	sorted.sort()
	print("startup ", JSON.stringify({
		"card": RenderingServer.get_video_adapter_name(),
		"level": game.floors.level,
		"first_picture_s": snappedf(_first / 1000.0, 0.01),
		"longest_still_s": snappedf(_longest_wait / 1000.0, 0.01),
		"playable_s": snappedf(began / 1000.0, 0.01),
		"steps_ms": _steps,
		"then_frames": _times.size(),
		"then_median_ms": snappedf(sorted[sorted.size() / 2], 0.1),
		"then_long_frames": long.size(),
		"then_long_frames_ms": roundi(long.reduce(func(sum: float, time: float) -> float: return sum + time, 0.0)),
		"then_longest_ms": roundi(sorted[-1]),
	}))
	game.quit()


func _game() -> Game:
	return get_tree().root.find_child("Game", true, false) as Game


func _pipelines() -> String:
	return "%d mesh, %d surface, %d draw and %d special pipelines so far" % [
			Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE),
			Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)]


func _note(step: String) -> void:
	if not _steps.has(step):
		_steps[step] = Time.get_ticks_msec()
		print("startup at %.1f s: %s" % [_steps[step] / 1000.0, step])


func _on_frame() -> void:
	var now := Time.get_ticks_usec()
	var took := (now - _last) / 1000.0
	_last = now
	if _playing:
		_times.append(took)
	else:
		_longest_wait = maxf(_longest_wait, took)
		if took > STILL_MS:
			var game := _game()
			print("startup stood still for %.1f s until %.1f s, %s, %s" % [took / 1000.0, now / 1000000.0,
					"%d%%, %s" % [game.progress * 100.0, game.floors.doing()] if game != null else "before the game", _pipelines()])
