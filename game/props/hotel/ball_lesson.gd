class_name HotelBallLesson
extends Prop
## Six numbered footprints for the waltz. They light in turn, a beat each, and
## the pupil dances by walking to them.

const STEPS: Array[Vector3] = [ # x, z and turn in degrees.
	Vector3(-0.35, -0.6, -6), Vector3(0.6, -0.75, 12), Vector3(0.35, -0.42, 4),
	Vector3(0.38, 0.5, 6), Vector3(-0.6, 0.65, -14), Vector3(-0.32, 0.36, -2),
]
const BEAT := 60.0 / 88.0
const LAPS := 7
const NEAR := 0.55

var dancing := false
var score := 0
var best := 0

var _soles: Array[MeshInstance3D] = []
var _partner: Array[MeshInstance3D] = []
var _clock := 0.0
var _step := -4
var _button: Interactable


func _ready() -> void:
	remember()
	for i: int in STEPS.size():
		var left := i % 2 == 0
		_soles.append(_sole(STEPS[i], left, 1.0))
		_partner.append(_sole(Vector3(-STEPS[i].x * 0.8, STEPS[i].z * 0.55 - 0.05, 180 - STEPS[i].z), not left, 0.8))
		_partner[i].visible = false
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
	_button.prompt = "End the lesson"
	var music := HotelBallGramophone.near(self)
	if music != null:
		music.wind()
		music.play_record(0)
	Captions.say(self, "Step onto each print as it lights.", 3.0)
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
	if _step >= 0 and _near(_step % 6):
		score += 1
		sound("step_hard_%d" % randi_range(0, 7), _soles[_step % 6].position, -12.0, 0.9)
	_step += 1
	if _step >= LAPS * 6:
		_judge()
		return
	if _step >= 0:
		_show(_step % 6)
		if _step >= 18: # The other half of the couple.
			sound("step_hard_%d" % randi_range(0, 7), _partner[_step % 6].position, -20.0, 1.25)


func _near(which: int) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var at := to_local(player.global_position)
	return Vector2(at.x - STEPS[which].x, at.z - STEPS[which].y).length() < NEAR


func _judge() -> void:
	var part_ := float(score) / (LAPS * 6)
	var line := "Thank you for the dance. It is harder than it looks."
	if part_ > 0.9:
		line = "Beautiful. You have done this before, and not alone."
	elif part_ > 0.7:
		line = "Very good. Hardly any toes."
	elif part_ > 0.45:
		line = "Coming along nicely. The floor is slippery tonight."
	Captions.say(self, "%s  %d of %d." % [line, score, LAPS * 6], 6.0)
	best = maxi(best, score)
	fact("hotel_waltz_lesson")
	end()


func _show(lit: int) -> void:
	for i: int in STEPS.size():
		_soles[i].material_override = Blocks.material("#ffd070 g3" if i == lit else "#ffc860 g1.1" if lit >= 0 and i == (lit + 1) % 6 else "#6a4320 r0.5")
		_partner[i].visible = dancing and _step >= 18 and i == lit
		_partner[i].material_override = Blocks.material("#b8c8e8 g1")


func _sole(at: Vector3, left: bool, scale_by: float) -> MeshInstance3D:
	var outline := PackedVector2Array()
	for point: Vector2 in [Vector2(-0.035, -0.14), Vector2(0.03, -0.14), Vector2(0.036, -0.08), Vector2(0.03, -0.02), Vector2(0.05, 0.05), Vector2(0.045, 0.11), Vector2(0.015, 0.15), Vector2(-0.02, 0.145), Vector2(-0.045, 0.09), Vector2(-0.042, 0.02), Vector2(-0.036, -0.06)]:
		outline.append(Vector2(point.x * (-1.0 if left else 1.0), point.y) * scale_by * 1.12)
	var sole := part(Shapes.prism(outline, 0.004, Blocks.material("#e8bc68 r0.4 g0.45")), Vector3(at.x, 0.004, at.y))
	sole.basis = Basis(Vector3.UP, deg_to_rad(-at.z)) * Basis(Vector3.RIGHT, -PI / 2.0)
	return sole
