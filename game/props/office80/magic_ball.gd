extends Prop
## THE LAST WORD, an executive decision paperweight. Ask it anything.

const WINDOW_TILT := 0.62

var _station: PropStation
var _ball: Node3D
var _die: Node3D
var _answer: Label3D
var _deck: Array = []
var _busy := false


func _ready() -> void:
	_ball = pivot(Vector3(0, 0.058, 0))
	var tilted := pivot(Vector3.ZERO, _ball)
	tilted.rotation.x = WINDOW_TILT
	var outline: Array[Vector2] = []
	for i: int in 19:
		var angle := lerpf(-PI / 2.0, acos(0.0235 / 0.048), i / 18.0)
		outline.append(Vector2(maxf(cos(angle), 0.0) * 0.048, sin(angle) * 0.048))
	outline.append_array([Vector2(0.0225, 0.0425), Vector2(0.0222, 0.030), Vector2(0, 0.030)])
	lathe(outline, Vector3.ZERO, "#0c0c10 r0.08", tilted)
	lathe([Vector2(0.0232, 0.0405), Vector2(0.0262, 0.0405), Vector2(0.0258, 0.0435), Vector2(0.0232, 0.0435)], Vector3.ZERO, Office80Brandt.BRASS, tilted)
	Office80Brandt.fuse(tilted)
	_die = pivot(Vector3(0, 0.0315, 0), tilted)
	_die.rotation.x = -PI / 2.0
	var corners := PackedVector2Array()
	for i: int in 3:
		corners.append(Vector2.from_angle(PI / 2.0 + TAU * i / 3.0) * 0.0225)
	part(Shapes.prism(corners, 0.002, Blocks.material("#2a4fa8 r0.5 g0.25")), Vector3.ZERO, _die)
	_answer = words("", 0.0046, Vector3(0, -0.0035, 0.0014), Color("eef2ff"), "bold", _die)
	_answer.width = 0.026 / _answer.pixel_size
	_answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_answer.line_spacing = -10.0
	cylinder(0.0226, 0.0004, Vector3(0, 0.0418, 0), "#203050 r0.02 a0.16", tilted)
	_station = station("Ask the paperweight", "Think of a question. [Space]  Shake", Vector3(0.12, 0.13, 0.12), Vector3(0, 0.06, 0), Vector3(0, 0.215, 0.155), Vector3(0, 0.08, 0.016))
	_station.field_of_view = 31.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if Office80Brandt.acts(event):
			shake())
	_answer.text = "THAT IS COVERED"


func shake() -> void:
	if _busy:
		return
	_busy = true
	sound("office80_slosh", _ball.position, -4.0, randf_range(0.92, 1.08))
	var home := _ball.position
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_ball, "position", home + Vector3(0, 0.035, 0.0), 0.12)
	tween.parallel().tween_property(_die, "position:y", 0.018, 0.1)
	for i: int in 6:
		tween.tween_property(_ball, "position:x", home.x + (0.014 if i % 2 else -0.014), 0.07)
		tween.parallel().tween_property(_ball, "rotation:z", 0.16 if i % 2 else -0.16, 0.07)
	tween.tween_callback(func() -> void: _answer.text = next_answer())
	tween.tween_property(_ball, "position", home, 0.2)
	tween.parallel().tween_property(_ball, "rotation:z", 0.0, 0.2)
	tween.tween_callback(sound.bind("click", home, -14.0, 0.6))
	_die.rotation.z = 0.0
	tween.tween_property(_die, "rotation:z", TAU + randf_range(-0.14, 0.14), 1.0).from(randf_range(3.0, 5.0)).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_die, "position:y", 0.0315, 1.0).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: _busy = false)


## Goes through all of them before saying anything twice.
func next_answer() -> String:
	if _deck.is_empty():
		_deck = (Office80Brandt.data().answers as Array).duplicate()
		_deck.shuffle()
	return _deck.pop_back()
