class_name LibWallsTube
extends Prop
## A speaking tube into the Reading Room. What is whispered here comes out through
## the brass above the paneling. Somebody answers, and the hall keeps the words:
## it says them again, once, the next time the player walks in.

const LINES: Array[String] = ["hello", "anybody", "reading", "shh"]
const ASKED: Array[String] = ["Hello?", "Is anybody there?", "What are you reading?", "Shh."]
const OUTLET := Vector3(5.0, 2.45, 1.7) # On the plan, in the Reading Room.
const KEPT := "walls_whisper"

var _station: PropStation
var _far: Voice
var _near: Voice
var _plug: Node3D
var _busy := false


func _ready() -> void:
	_plug = pivot(Vector3(0, 1.485, 0.155))
	_plug.rotation.x = deg_to_rad(28)
	lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.05, 0.01), Vector2(0.02, 0.02), Vector2(0.012, 0.045), Vector2(0, 0.05)], Vector3.ZERO, "lib_oak_dark_loose", _plug)
	words("READING ROOM", 0.0125, Vector3(0, 1.36, 0.0295), Color("1c1a18"), "serif_bold").visibility_range_end = 6.0
	_station = station("Whisper into the tube", "", Vector3(0.22, 0.4, 0.2), Vector3(0, 1.48, 0.1), Vector3(0.12, 1.6, 0.42), Vector3(0, 1.48, 0.1))
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void:
		if is_inside_tree():
			Captions.offer(self, [])
			_stopper(false))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var which := Captions.picked(event)
		if event.is_action_pressed(&"interact") and not _busy: # For a pad, which has no numbers.
			which = randi() % ASKED.size()
		if which >= 0 and which < ASKED.size():
			whisper(which))
	_near = Voice.add_to(self, Vector3(0, 1.5, 0.15), -6.0)
	_far = Voice.add_to(self, Vector3.ZERO, 0.0)
	_far.top_level = true
	_far.global_position = Vector3(OUTLET.x, global_position.y + OUTLET.y, OUTLET.z)
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.timeout.connect(_give_back)
	add_child(clock)


func _begin() -> void:
	_stopper(true)
	sound("hotel_odd_whistle", _plug.position, -20.0, 0.7)
	Captions.offer(self, ASKED)


func _stopper(out: bool) -> void:
	create_tween().tween_property(_plug, ^"position", Vector3(0, 1.485, 0.155) + (Vector3(-0.09, -0.2, -0.05) if out else Vector3.ZERO), 0.3).set_trans(Tween.TRANS_SINE)


func whisper(which: int) -> void:
	if _busy:
		return
	_busy = true
	Captions.offer(self, [])
	var line := LINES[which]
	_near.speak("lib_walls/you_" + line)
	LibWallsKit.memory(self)[KEPT] = line
	fact("lib_walls_whisper")
	await get_tree().create_timer(3.4, false).timeout
	if not is_inside_tree():
		return
	if _station.in_use():
		_near.speak("lib_walls/they_" + line)
	await get_tree().create_timer(3.6, false).timeout
	if not is_inside_tree():
		return
	_busy = false
	if _station.in_use():
		Captions.offer(self, ASKED)


## The hall says it again, when the player stands in it.
func _give_back() -> void:
	var memory := LibWallsKit.memory(self)
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or not memory.has(KEPT) or String(memory[KEPT]).is_empty() or _station.in_use():
		return
	var at := player.global_position
	if at.z > 3.0 and absf(at.x) < 13.0 and at.distance_to(_far.global_position) < 8.5:
		_far.speak("lib_walls/you_" + String(memory[KEPT]))
		memory[KEPT] = ""
