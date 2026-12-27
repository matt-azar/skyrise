class_name HotelBallLesson
extends Prop
## Six numbered footprints for the waltz. They light in turn, a beat each, and
## the pupil dances by walking to them. The print just left turns green if it was danced and red if not.

const STEPS: Array[Vector3] = [ # x, z and turn in degrees.
	Vector3(-0.35, -0.6, -6), Vector3(0.6, -0.75, 12), Vector3(0.35, -0.42, 4),
	Vector3(0.38, 0.5, 6), Vector3(-0.6, 0.65, -14), Vector3(-0.32, 0.36, -2),
]
const BEAT := 60.0 / 88.0
const LAPS := 7
const NEAR := 0.55
const AWAY := 5.0 # The lesson ends if the pupil walks off this far.

var dancing := false
var score := 0
var best := 0

var _soles: Array[MeshInstance3D] = []
var _clock := 0.0
var _step := -4
var _button: Interactable
var _judged := "" # The paint of the print just danced or missed.


func _ready() -> void:
	remember()
	for i: int in STEPS.size():
		var left := i % 2 == 0
		_soles.append(_sole(STEPS[i], left))
		var number := words(str(i + 1), 0.07, Vector3(STEPS[i].x + (-0.17 if left else 0.17), 0.006, STEPS[i].y), Color("e8c278"), "deco")
		number.rotation.x = -PI / 2.0
	_button = handle("Begin the waltz lesson", Vector3(0.4, 0.45, 0.2), Vector3(0, 1.1, -1.55), func(_player: Player) -> void: _toggle())
	_show(-1)
	set_process(false)


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	best = int(state)


func begin() -> void:
	dancing = true
	score = 0
	_step = -4
	_clock = 0.0
	_judged = ""
	_button.prompt = "End the lesson"
	var music := HotelBallGramophone.near(self)
	if music != null:
		music.wind()
		music.play_record(0)
	Captions.say(self, "Step onto each print as it lights." + (" Your best is %d of %d." % [best, LAPS * 6] if best > 0 else ""), 3.0)
	set_process(true)


func end() -> void:
	dancing = false
	_button.prompt = "Begin the waltz lesson"
	_show(-1)
	set_process(false)


func _toggle() -> void:
	if dancing:
		end()
	else:
		begin()


func _process(delta: float) -> void:
	_clock += delta
	if _clock < BEAT:
		return
	_clock -= BEAT
	if _step >= 0:
		if _distance(_step % 6) > AWAY:
			end()
			return
		_judged = "#7a2a1e r0.5 g0.4"
		if _near(_step % 6):
			score += 1
			_judged = "#3fae58 r0.5 g0.6"
			sound("step_hard_%d" % randi_range(0, 7), _soles[_step % 6].position, -12.0, 0.9)
	_step += 1
	if _step > 0 and _step % 6 == 0 and _step < LAPS * 6:
		Captions.say(self, "%d of %d steps." % [score, _step], 2.0)
	if _step >= LAPS * 6:
		_judge()
		return
	if _step >= 0:
		_show(_step % 6)


func _near(which: int) -> bool:
	return _distance(which) < NEAR


func _distance(which: int) -> float:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var at := to_local(player.global_position)
	return Vector2(at.x - STEPS[which].x, at.z - STEPS[which].y).length()


func _judge() -> void:
	var part_ := float(score) / (LAPS * 6)
	var line := "Try again, and follow the prints more closely."
	if part_ > 0.9:
		line = "Excellent."
	elif part_ > 0.7:
		line = "Very good."
	elif part_ > 0.45:
		line = "Good. Watch for the turn at step four."
	Captions.say(self, "%s  %d of %d.%s" % [line, score, LAPS * 6, "  Your best." if score > best else ""], 6.0)
	best = maxi(best, score)
	fact("hotel_waltz_lesson")
	end()


func _show(lit: int) -> void:
	for i: int in STEPS.size():
		if lit >= 0 and i == (lit + 5) % 6 and not _judged.is_empty():
			_soles[i].material_override = Blocks.material(_judged)
			continue
		_soles[i].material_override = Blocks.material("#ffd070 g3" if i == lit else "#ffc860 g1.1" if lit >= 0 and i == (lit + 1) % 6 else "#6a4320 r0.5")


func _sole(at: Vector3, left: bool) -> MeshInstance3D:
	var outline := PackedVector2Array()
	for point: Vector2 in [Vector2(-0.035, -0.14), Vector2(0.03, -0.14), Vector2(0.036, -0.08), Vector2(0.03, -0.02), Vector2(0.05, 0.05), Vector2(0.045, 0.11), Vector2(0.015, 0.15), Vector2(-0.02, 0.145), Vector2(-0.045, 0.09), Vector2(-0.042, 0.02), Vector2(-0.036, -0.06)]:
		outline.append(Vector2(point.x * (-1.0 if left else 1.0), point.y) * 1.12)
	var sole := part(Shapes.prism(outline, 0.004, Blocks.material("#e8bc68 r0.4 g0.45")), Vector3(at.x, 0.004, at.y))
	sole.basis = Basis(Vector3.UP, deg_to_rad(-at.z)) * Basis(Vector3.RIGHT, -PI / 2.0)
	return sole
