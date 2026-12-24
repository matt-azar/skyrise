class_name LullBandPiano
extends Piano
## Cornelius Vane's grand. Sitting down takes the piano's chair in the band, and Tab makes
## it a plain piano, for the mouse as well.

var chair_play: LullBandPlaying
var chair: PropStation


func _init() -> void:
	voice = "grand"
	player_piano = false


func _ready() -> void:
	super()
	seat.enabled = false
	seat.collision_layer = 0
	for node: Node in get_children():
		var bench := node as Interactable
		if bench != null and bench.prompt == "Sit down at the piano":
			bench.enabled = false
			bench.collision_layer = 0
	keys.struck.disconnect(strings.strike)
	keys.released.disconnect(strings.let_go)
	keys.struck.connect(_on_struck)
	keys.released.connect(_on_released)
	# The keys and the bench are one thing to use.
	chair = _make_chair("Sit in on piano")
	var sheet := LullBandSheet.new()
	sheet.position = Vector3(0.1, 1.085, 0.524)
	sheet.rotation.x = -0.32
	add_child(sheet)
	chair_play = LullBandPlaying.make(&"piano", chair, sheet)
	chair_play.sound_through = keys.press
	chair_play.stop_through = keys.release
	add_child(chair_play)
	chair.pressed.connect(_on_input)
	chair.finished.connect(func() -> void: seat.call(&"_move_mouse", -1))


func _make_chair(prompt: String) -> PropStation:
	var eye := seat.view.global_position
	var focus := eye - seat.view.global_basis.z
	var made := station(prompt, "", Vector3(1.26, 0.5, 0.78), Vector3(0, 0.62, 1.14), to_local(eye) + Vector3(0, 0.05, 0.02), to_local(focus) + Vector3(0, 0.16, 0))
	made.wants_mouse = true
	return made


func _on_struck(note: int, force: float) -> void:
	var band := LullBand.of(self)
	if band != null:
		band.sound_note(&"piano", note, force)
	else:
		strings.strike(note, force)


func _on_released(note: int) -> void:
	var band := LullBand.of(self)
	if band != null:
		band.let_go(&"piano", note)
	else:
		strings.let_go(note)


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		seat._station_input(event)
