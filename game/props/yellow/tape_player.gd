extends YellowProp
## A cassette player with a recorded tour of the suite for prospective tenants. It can be
## carried along, and it is sure of itself.

const LINES := 9
const GAP := 3.2

var line := 0
var playing := false

var _model: Node3D
var _handle: Interactable
var _item: Held
var _voice: Voice
var _hiss: AudioStreamPlayer3D
var _wheels: Array[Node3D] = []
var _wait := 0.0


func _ready() -> void:
	remember()
	_model = pivot(Vector3.ZERO)
	_build(_model)
	_handle = handle("Take the tour", Vector3(0.24, 0.1, 0.16), Vector3(0, 0.04, 0), _take)
	every(3.0, _tidy)


func _build(to: Node3D) -> void:
	rounded(Vector3(0.21, 0.042, 0.13), 0.008, Vector3(0, 0.021, 0), "#2b2a27 r0.45", to)
	rounded(Vector3(0.12, 0.004, 0.066), 0.002, Vector3(-0.035, 0.0435, -0.012), "#8c8570 r0.25 m0.3", to)
	box(Vector3(0.1, 0.002, 0.038), Vector3(-0.035, 0.046, -0.012), "#e2d2a0 r0.6", to)
	for i: int in 2:
		var wheel := pivot(Vector3(-0.057 + i * 0.044, 0.0475, -0.012), to)
		for spoke: int in 3:
			box(Vector3(0.012, 0.001, 0.0025), Vector3.ZERO, "#1a1916 r0.6", wheel).rotation.y = spoke * PI / 3.0
		_wheels.append(wheel)
	for i: int in 4:
		rounded(Vector3(0.022, 0.01, 0.016), 0.002, Vector3(-0.075 + i * 0.026, 0.045, 0.045), "#b9b194 r0.4" if i != 1 else "#a02a18 r0.4", to)
	for i: int in 18:
		cylinder(0.0028, 0.001, Vector3(0.056 + (i % 6) * 0.0075, 0.0424, -0.03 + floori(i / 6.0) * 0.011), "#0c0b0a r0.9", to)
	var title := label("WELCOME TO THIRTEEN", 0.0075, Vector3(-0.035, 0.0472, -0.024), Color("3a2c1c"), "sign", to)
	title.rotation.x = -PI / 2.0


func _take(by: Player) -> void:
	_model.hide()
	_handle.enabled = false
	_wheels.clear()
	_item = held(&"yellow_tour", "Recorded tour", Vector3(0.21, 0.05, 0.13), "Play", func(_who: Player) -> void: toggle())
	_build(_item)
	_voice = Voice.add_to(_item, Vector3(0, 0.05, 0), -3.0)
	_voice.earshot = 6.0
	_voice.said.connect(func(_id: String) -> void: _next())
	_hiss = loop("loop_yellow_tape", Vector3.ZERO, -20.0, 7.0, _item)
	_item.pose = Transform3D(Basis(Vector3.RIGHT, 0.85), Vector3(0.2, -0.24, -0.42))
	sound("yellow_foam", Vector3.ZERO, -14.0)
	give(by, _item)


func toggle() -> void:
	playing = not playing
	Sounds.play(_item, "yellow_key", Vector3.ZERO, -8.0, 0.7)
	if playing:
		_wait = 0.9
		_hiss.play()
	else:
		_voice.quiet()
		_hiss.stop()
	_describe()


func _describe() -> void:
	_item.verb = "Stop" if playing else ("Play" if line > 0 else "Play")
	var hands := _item.get_parent() as Hands
	if hands != null:
		hands.describe()


func _next() -> void:
	if not playing:
		return
	line += 1
	_wait = GAP
	if line >= LINES: # The end of the side.
		line = 0
		toggle()


func _process(delta: float) -> void:
	if not playing or not is_instance_valid(_item) or not _item.is_inside_tree():
		return
	for wheel: Node3D in _wheels:
		wheel.rotation.y += delta * 2.2
	if not _hiss.playing: # Putting it down stops every sound in it.
		_hiss.play()
		if _voice.is_speaking():
			_voice.quiet()
			_wait = 0.6
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_voice.speak("yellow/tour_%d" % (line + 1))


func _tidy() -> void:
	if _model.visible or playing:
		return
	if is_instance_valid(_item) and _item.is_inside_tree():
		var lost := _item.get_parent() as Hands.Dropped
		if lost == null or player_distance() < 3.0 or not is_unseen(Vector3(0, 0.04, 0)) or yellow().is_seen(lost.global_position + Vector3.UP * 0.05):
			return
		lost.queue_free()
	_model.show()
	_handle.enabled = true


func capture() -> Variant:
	return line


func restore(state: Variant) -> void:
	line = int(state)
