extends Prop
## The prize wheel. Pegs on the rim push a leather flapper aside, which slows the
## wheel and, near the end, may push it back.

const MIDDLE := Vector3(0, 1.72, 0.2)
const RADIUS := 1.12
const SLICE := TAU / 16.0
const TOUCH := 0.62 # How far a peg gets toward the flapper before touching it.
const PUSH := 2.6
const DRAG := 0.2
const RUB := 0.32
const SNAP := 0.10 # Lost each time a peg slips past.
const FASTEST := 11.0
const TINTS: Array[String] = ["#d06a28 r0.25", "#14213d r0.25", "#c79a3a r0.35", "#2f6f73 r0.35"]

var angle := 0.4 * SLICE
var speed := 0.0

var _disc: Node3D
var _flapper: Node3D
var _voice: Voice
var _quiet := 0.0


func _ready() -> void:
	QuizSet.join(self, &"quiz_wheel")
	remember()
	_disc = pivot(MIDDLE)
	var prizes: Array = QuizSet.data().wheel
	for i: int in 16:
		var outline := PackedVector2Array([Vector2.ZERO])
		for step: int in 5:
			var turn := (i + step / 4.0) * SLICE
			outline.append(Vector2(sin(turn), cos(turn)) * RADIUS)
		part(Shapes.prism(outline, 0.05, Blocks.material(TINTS[i % 4])), Vector3.ZERO, _disc)
		var middle := (i + 0.5) * SLICE
		var label := words(prizes[i].name, 0.105, Vector3(sin(middle), cos(middle), 0) * 0.99 + Vector3(0, 0, 0.029), QuizSet.CREAM if i % 4 != 2 else QuizSet.NAVY, "bold", _disc)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.rotation.z = PI / 2.0 - middle
		if label.text.length() > 9:
			label.pixel_size *= 9.6 / label.text.length()
		var edge := i * SLICE
		cylinder(0.016, 0.1, Vector3(sin(edge), cos(edge), 0) * (RADIUS - 0.035) + Vector3(0, 0, 0.06), "#b08a45 r0.3 m1", _disc).rotation.x = PI / 2.0
	var rim: Array[Vector2] = [Vector2(RADIUS - 0.01, -0.035), Vector2(RADIUS + 0.03, -0.035), Vector2(RADIUS + 0.03, 0.035), Vector2(RADIUS - 0.01, 0.035), Vector2(RADIUS - 0.01, -0.035)]
	part(Shapes.lathe(PackedVector2Array(rim), Blocks.material("#b08a45 r0.3 m1"), 64), Vector3.ZERO, _disc).rotation.x = PI / 2.0
	lathe([Vector2(0.001, 0.07), Vector2(0.1, 0.06), Vector2(0.16, 0.03), Vector2(0.17, 0.0)] as Array[Vector2], Vector3(0, 0, 0.022), "#e2d8c2 r0.3", _disc).rotation.x = PI / 2.0
	ball(0.055, Vector3(0, 0, 0.075), "#d06a28 r0.25", _disc)
	_flapper = pivot(MIDDLE + Vector3(0, RADIUS + 0.17, 0.075))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.04, 0.03), Vector2(0.04, 0.03), Vector2(0.03, -0.12), Vector2(0, -0.225), Vector2(-0.03, -0.12)]), 0.022, Blocks.material("#c03020 r0.4")), Vector3.ZERO, _flapper)
	cylinder(0.022, 0.05, Vector3(0, 0, 0.01), "#b08a45 r0.3 m1", _flapper).rotation.x = PI / 2.0
	var ring := PackedVector3Array()
	for i: int in 40:
		var turn := TAU * i / 40.0
		if absf(wrapf(turn, -PI, PI)) > 0.12:
			ring.append(MIDDLE + Vector3(sin(turn) * (RADIUS + 0.13), cos(turn) * (RADIUS + 0.13), -0.02))
	QuizSet.bulbs(self, ring, Color("#ffd9a0"), 0.07)
	handle("Spin the wheel", Vector3(2.1, 2.1, 0.16), MIDDLE + Vector3(0, 0, 0.05), func(_player: Player) -> void: spin(randf_range(6.5, 9.5)))
	_voice = Voice.add_to(self, MIDDLE)
	_voice.earshot = 12.0
	_turn()
	set_process(false)


func capture() -> Variant:
	return angle


func restore(state: Variant) -> void:
	angle = float(state)
	_turn()


func spin(push: float) -> void:
	speed = minf(maxf(speed, 0.0) + push, FASTEST)
	sound("tv_quiz_clack", MIDDLE, -4.0, 0.7)
	set_process(true)


## Which prize is under the flapper.
func landed() -> int:
	return floori(fposmod(-angle, TAU) / SLICE) % 16


func _process(delta: float) -> void:
	var step := minf(delta, 0.05) / 4.0
	_quiet = maxf(_quiet - delta, 0.0)
	for i: int in 4:
		_advance(step)
	_turn()
	if speed == 0.0:
		set_process(false)
		_announce()


func _bend() -> float:
	return maxf(fposmod(angle / SLICE, 1.0) - TOUCH, 0.0) / (1.0 - TOUCH)


func _advance(step: float) -> void:
	var bend := _bend()
	speed -= (PUSH * bend + DRAG * speed) * step
	speed = move_toward(speed, 0.0, RUB * step)
	if absf(speed) < 0.012 and PUSH * bend <= RUB:
		speed = 0.0
		return
	var peg := floori(angle / SLICE)
	angle += speed * step
	var now := floori(angle / SLICE)
	if now > peg: # The peg slips past and the flapper snaps back.
		speed = sqrt(maxf(speed * speed - SNAP, 0.0001))
		if _quiet <= 0.0:
			sound("tv_quiz_clack", _flapper.position, -8.0, randf_range(0.92, 1.08))
			_quiet = 0.045
	elif now < peg: # The last peg is behind the flapper, so it cannot go back.
		angle = peg * SLICE + 0.0001
		speed = -speed * 0.3
	angle = fposmod(angle, TAU)


func _turn() -> void:
	_disc.rotation.z = -angle
	var bend := _bend()
	_flapper.rotation.z = bend * 0.55 if speed < 5.0 else 0.3 + 0.12 * sin(angle * 40.0)


func _announce() -> void:
	var prize: Dictionary = QuizSet.data().wheel[landed()]
	Facts.put("tv_quiz.wheel", prize.id)
	_voice.speak("tv_quiz/wheel_" + String(prize.id))
	QuizSet.tell(self, &"quiz_crowd", "laugh" if prize.id in ["nothing", "melon", "again"] else "applause")
