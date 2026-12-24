class_name MobyChapelService
extends Node3D
## Father Mapple's service: which part is being given, the voice, the storm outside
## and who has heard what. The pulpit makes it. Its origin is where he speaks from.
##
## Nobody is kept in: leave the chapel and he stops, and goes on from that line
## when asked for the same part again.

signal changed ## It began, stopped or went on to another part.
signal gusted ## The wind struck the windows.
signal over ## The last part was given to its end.

const GROUP := &"moby_chapel_service"
const WORDS := "res://data/moby_dick/chapel_service.json"
const VOICES := "moby_chapel/"
## The nave and the gallery over it, from the plan: x, z.
const ROOM := Rect2(-8, -15, 16, 10)
const HEIGHT := 9.2
const CALM := 0.1
const PATIENCE := 4.0 # Seconds he goes on to an empty chapel.
const ANSWER_SECONDS := 20.0
const WINDOWS: Array[float] = [-4.35, -1.45, 1.45, 4.35]
const GUST_WORDS: Array[String] = ["The windows shake in their frames.", "Sleet, thrown by the handful."]

static var _service: Dictionary = {}

var part := -1 ## The part being given, or -1.
var line := 0
var heard: Dictionary[String, bool] = {}
var storm := CALM ## From 0 to 1.

var _voice: Voice
var _wind: AudioStreamPlayer3D
var _sleet: AudioStreamPlayer3D
var _ground := 0.0 # The nave's floor.
var _until := 0.0 # Seconds to the next line.
var _waiting := false
var _away := 0.0
var _gust := 8.0
var _asking := 0.0
var _asked_at := Vector3.ZERO
var _resume := {"part": -1, "line": 0}


static func of(node: Node) -> MobyChapelService:
	return node.get_tree().get_first_node_in_group(GROUP) as MobyChapelService if node.is_inside_tree() else null


static func service() -> Dictionary:
	if _service.is_empty():
		_service = Building.read_json(WORDS)
	return _service


func parts() -> Array:
	return service().sections


func _ready() -> void:
	add_to_group(GROUP)
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0), 1.0)
	_voice.unit_size = 7.0
	_voice.max_distance = 24.0
	_voice.said.connect(_on_said)
	_wind = _weather("loop_moby_chapel_wind")
	_sleet = _weather("loop_moby_chapel_sleet")


func _weather(id: String) -> AudioStreamPlayer3D:
	Sounds.set_up()
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = Sounds.stream(id)
	speaker.bus = Sounds.ROOM_BUS
	speaker.unit_size = 8.0
	speaker.max_distance = 26.0
	speaker.top_level = true
	add_child(speaker)
	return speaker


## Called by the pulpit with the height of the nave's floor.
func settle(ground: float) -> void:
	_ground = ground
	_wind.global_position = Vector3(0, ground + 5.0, -14.5)
	_sleet.global_position = Vector3(1.5, ground + 3.5, -14.6)


func is_on() -> bool:
	return part >= 0


func is_given(id: String) -> bool:
	return is_on() and parts()[part].id == id


func visitor() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func is_visited() -> bool:
	var player := visitor()
	if player == null:
		return false
	var at := player.camera.global_position
	return ROOM.has_point(Vector2(at.x, at.z)) and at.y > _ground - 0.2 and at.y < _ground + HEIGHT


# --- Asking for a part ------------------------------------------------------------

## Offers the parts, to be chosen with the number keys.
func ask(player: Player) -> void:
	if _asking > 0.0:
		_answered()
		return
	var titles: Array = parts().map(func(each: Dictionary) -> String:
		return each.title + ("   (heard)" if heard.has(each.id) else ""))
	Captions.offer(self, titles)
	Captions.say(self, "What shall he give?" if not is_on() else "Which part instead?", 4.0)
	_asking = ANSWER_SECONDS
	_asked_at = player.camera.global_position


func _answered() -> void:
	_asking = 0.0
	Captions.offer(self, [])


func _unhandled_input(event: InputEvent) -> void:
	if _asking <= 0.0:
		return
	var pick := Captions.picked(event)
	if pick >= 0 and pick < parts().size():
		get_viewport().set_input_as_handled()
		_answered()
		start(pick)


# --- Giving it ----------------------------------------------------------------------

func start(new_part: int) -> void:
	_quiet_all()
	part = new_part
	line = int(_resume.line) if int(_resume.part) == new_part else 0
	_resume = {"part": -1, "line": 0}
	_away = 0.0
	_until = 0.6
	_waiting = false
	changed.emit()


func stop() -> void:
	if not is_on():
		return
	_resume = {"part": part, "line": line}
	part = -1
	_quiet_all()
	changed.emit()


func _quiet_all() -> void:
	if _voice.is_speaking():
		_voice.quiet()
	_waiting = false
	var organ := MobyChapelOrgan.of(self)
	if organ != null and organ.serving:
		organ.stop_hymn()


func _on_said(_id: String) -> void:
	if not is_on():
		return
	line += 1
	var here: Dictionary = parts()[part]
	_until = 0.7 if line < (here.lines as Array).size() else 2.6
	_waiting = false
	if here.id == "orders" and line == 1: # The scattered people condense.
		Sounds.play(self, "moby_chapel_boots", to_local(Vector3(1.0, _ground + 0.4, -11.0)), 0.0)
		_until = 6.0


func _give() -> void:
	var here: Dictionary = parts()[part]
	var lines: Array = here.lines
	if here.id == "hymn":
		var organ := MobyChapelOrgan.of(self)
		if organ == null or line > 0:
			_finish_part()
			return
		_waiting = true
		organ.play_hymn("windham", true)
		return
	if line >= lines.size():
		_finish_part()
		return
	_waiting = true
	_voice.earshot = 60.0 if is_visited() else 0.0
	_voice.speak(VOICES + str(lines[line]))


## The organ calls this when the hymn it was given is over.
func hymn_over() -> void:
	if is_given("hymn") and _waiting:
		line = 1
		_waiting = false
		_until = 1.5


func _finish_part() -> void:
	var done: String = parts()[part].id
	heard[done] = true
	if done == "delight" or heard.size() >= 4:
		Pequod.enter(self, "sermon")
	line = 0
	if part + 1 < parts().size():
		part += 1
		_until = 1.4
	else:
		part = -1
		over.emit()
	changed.emit()


func _process(delta: float) -> void:
	var visited := is_visited()
	_blow(delta, visited)
	if _asking > 0.0:
		_asking -= delta
		var player := visitor()
		if _asking <= 0.0 or player == null or player.camera.global_position.distance_to(_asked_at) > 2.6:
			_answered()
	if not is_on():
		return
	_away = 0.0 if visited else _away + delta
	if _away > PATIENCE:
		stop()
		return
	if not _waiting:
		_until -= delta
		if _until <= 0.0:
			_give()


# --- The storm -------------------------------------------------------------------------

func _blow(delta: float, visited: bool) -> void:
	var wanted := float(parts()[part].storm) if is_on() else CALM
	if is_given("storm"): # It rises with Jonah's, and falls when he goes over the side.
		wanted = lerpf(0.6, 1.0, minf(line / 7.0, 1.0)) if line < 14 else 0.25
	storm = move_toward(storm, wanted, delta * (0.05 if wanted > storm else 0.12))
	for speaker: AudioStreamPlayer3D in [_wind, _sleet]:
		if visited and not speaker.playing:
			speaker.play(randf() * 15.0)
		elif not visited and speaker.playing:
			speaker.stop()
	if not visited:
		return
	_wind.volume_db = lerpf(-25.0, -3.0, sqrt(storm))
	_wind.pitch_scale = lerpf(0.86, 1.08, storm)
	_sleet.volume_db = lerpf(-30.0, -8.0, sqrt(storm))
	_gust -= delta * (0.35 + storm * 1.6)
	if _gust <= 0.0 and storm > 0.2:
		_gust = randf_range(9.0, 17.0)
		Sounds.play(self, "moby_chapel_gust_%d" % randi_range(1, 2),
				to_local(Vector3(WINDOWS.pick_random(), _ground + 3.5, -14.6)), lerpf(-18.0, -2.0, storm), randf_range(0.9, 1.1))
		gusted.emit()
