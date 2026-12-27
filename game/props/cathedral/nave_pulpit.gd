class_name CathedralNavePulpit
extends Prop
## The pulpit. Its sounding board carries every step and word down the nave, and the nave gives
## them back a little later. There is an hourglass, for the sermon.

const DECK := 1.3
const GLASS := Vector3(0.42, DECK + 1.075, -0.40)
const RUNS := 60.0 ## Seconds for the sand.
const BACK: Array[Vector3] = [Vector3(-7.0, 1.5, -2.0), Vector3(-15.0, 2.5, -1.0)] ## Where the echoes come from.
const SAY: Array[String] = ["“In the beginning was the Word.”", "“The Lord is my shepherd.”", "“Glory to God in the highest.”"] ## John 1:1, Psalm 23:1, Luke 2:14
const ANSWER: Array[String] = ["echo_word", "echo_shepherd", "echo_highest"]

var _preacher: Player
var _asking := false
var _voice: Voice
var _glass: Node3D
var _sand: MeshInstance3D
var _fallen: MeshInstance3D
var _stream: MeshInstance3D
var _run: Tween


func _ready() -> void:
	var inside := Area3D.new()
	inside.collision_layer = 0
	inside.collision_mask = 4 # The player's
	inside.position = Vector3(-0.2, DECK + 0.6, 0)
	Blocks.add_shape(inside, "Shape", Vector3(1.8, 1.0, 1.1), Vector3.ZERO)
	add_child(inside)
	inside.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			_preacher = body as Player
			_preacher.stepped.connect(_step))
	inside.body_exited.connect(func(body: Node3D) -> void:
		if body == _preacher:
			_hush())
	_voice = Voice.add_to(self, BACK[1], 2.0)
	_voice.earshot = 40.0
	_voice.max_distance = 45.0
	handle("Read aloud", Vector3(0.40, 0.16, 0.30), Vector3(0, DECK + 1.14, -0.60), func(_player: Player) -> void:
		if _preacher != null:
			_asking = true
			Captions.offer(self, SAY))
	# The notes for a sermon
	var made := BowlingAssembly.new()
	for i: int in 3:
		made.box(Vector3(0.17, 0.002, 0.23), Vector3(0.006 * i, 0.003 * i, 0.004 * i), "#d8caa6 r0.9", Vector3(0, 3.0 * i, 0))
	var papers := pivot(Vector3(-0.06, DECK + 1.088, -0.62))
	papers.rotation_degrees = Vector3(-14, 180, 0)
	part(made.build(), Vector3.ZERO, papers)
	words("Christmas Day\n\nLuke 2\nv. 1 to 20", 0.022, Vector3(0.012, 0.0095, 0.008), Color("2c2a48"), "hand", papers).rotation.x = -PI / 2.0
	_build_glass()


func _build_glass() -> void:
	_glass = pivot(GLASS + Vector3(0, 0.10, 0))
	var made := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		made.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.012), Vector2(0, 0.012)], Vector3(0, side * 0.09 - 0.006, 0), "#33231a r0.6", Vector3.ZERO, 14)
	for i: int in 3:
		made.cylinder(0.004, 0.17, Vector3(sin(i * 2.1) * 0.036, 0, cos(i * 2.1) * 0.036), "#a8843f r0.32 m0.9", Vector3.ZERO, 6)
	made.lathe([Vector2(0.004, -0.004), Vector2(0.004, 0.004)], Vector3.ZERO, "#c8d4d8 r0.1", Vector3.ZERO, 8)
	part(made.build(), Vector3.ZERO, _glass)
	var bulb: Array[Vector2] = [Vector2(0.024, -0.082), Vector2(0.029, -0.055), Vector2(0.018, -0.018), Vector2(0.0045, 0), Vector2(0.018, 0.018), Vector2(0.029, 0.055), Vector2(0.024, 0.082)]
	lathe(bulb, Vector3.ZERO, "#cfe0e6 r0.05 a0.22", _glass)
	var heap: Array[Vector2] = [Vector2(0, 0), Vector2(0.025, 0), Vector2(0.027, 0.02), Vector2(0.010, 0.042), Vector2(0, 0.045)]
	_fallen = lathe(heap, Vector3(0, -0.081, 0), "#d8b98a r1", _glass)
	var full: Array[Vector2] = [Vector2(0, 0), Vector2(0.004, 0), Vector2(0.024, 0.035), Vector2(0, 0.038)]
	_sand = lathe(full, Vector3(0, 0.004, 0), "#d8b98a r1", _glass)
	_stream = tube([Vector3(0, 0, 0), Vector3(0, -0.075, 0)], 0.0008, "#d8b98a r1", _glass)
	_sand.hide()
	_stream.hide()
	handle("Turn the glass", Vector3(0.12, 0.24, 0.12), GLASS + Vector3(0, 0.10, 0), func(_player: Player) -> void: turn_glass())


func turn_glass() -> void:
	if _run != null:
		_run.kill()
	sound("cathedral_nave_tile", GLASS, -8.0, 0.8)
	_sand.show()
	_stream.show()
	_glass.rotation.x = -PI
	_run = create_tween()
	_run.tween_property(_glass, ^"rotation:x", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	_run.tween_method(func(part_run: float) -> void:
		_sand.scale = Vector3.ONE * maxf(1.0 - part_run, 0.05)
		_fallen.scale = Vector3(1, maxf(part_run, 0.05), 1), 0.0, 1.0, RUNS)
	_run.tween_callback(func() -> void:
		_sand.hide()
		_stream.hide()
		if _preacher != null:
			Captions.say(self, "The sand has run out.", 3.5))


## The nave gives each step back, twice.
func _step(speed: float) -> void:
	for i: int in BACK.size():
		get_tree().create_timer(0.28 + 0.34 * i, false).timeout.connect(func() -> void:
			sound("cathedral_nave_echo", BACK[i], linear_to_db(clampf(speed / 3.0, 0.2, 1.0)) - 5.0 * i, 0.96 - 0.05 * i))


func say(pick: int) -> void:
	_asking = false
	Captions.offer(self, [])
	Captions.say(self, SAY[pick], 2.2)
	sound("cathedral_nave_echo", BACK[0], -8.0, 1.4)
	get_tree().create_timer(2.0, false).timeout.connect(func() -> void:
		if is_inside_tree():
			_voice.speak("cathedral_nave/" + ANSWER[pick]))


func _unhandled_input(event: InputEvent) -> void:
	if not _asking:
		return
	var pick := Captions.picked(event)
	if pick >= 0 and pick < SAY.size():
		say(pick)
		get_viewport().set_input_as_handled()


func _hush() -> void:
	if _preacher != null and _preacher.stepped.is_connected(_step):
		_preacher.stepped.disconnect(_step)
	_preacher = null
	if _asking:
		_asking = false
		Captions.offer(self, [])


func _exit_tree() -> void:
	_hush()
