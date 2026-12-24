extends Prop
## Cups and a ball, worked by a pair of gloves. The shuffle is real and gets
## faster. Once, and only once, the gloves cheat.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const APART := 0.17
const PRIZE := 7

enum Mode { IDLE, BUSY, CHOOSE }

var best := 0
var streak := 0
var mode := Mode.IDLE
## The place, from the left, whose cup hides the ball. For tests too.
var ball_place := 1

var _cheated := false
var _prized := false
var _station: PropStation
var _cups: Array[Node3D] = [] # By place, from the left.
var _ball: MeshInstance3D
var _gloves: Array[MeshInstance3D] = []
var _score: Label3D
var _run := 0


func _ready() -> void:
	remember()
	var cup := Kit.Join.new().lathe([Vector2(0.043, 0.0), Vector2(0.047, 0.004), Vector2(0.044, 0.012), Vector2(0.037, 0.05), Vector2(0.0385, 0.054), Vector2(0.036, 0.058), Vector2(0.03, 0.098), Vector2(0.026, 0.102), Vector2(0.0, 0.1)], Vector3.ZERO, "brass", 28)\
			.lathe([Vector2(0.03, 0.092), Vector2(0.041, 0.002)], Vector3.ZERO, "#3a2410 r0.8").done()
	for i: int in 3:
		var holder := pivot(Vector3((i - 1) * APART, 0.012, 0))
		part(cup, Vector3.ZERO, holder)
		_cups.append(holder)
	_ball = ball(0.017, Vector3(0, 0.029, 0), "#d02c34 r0.6")
	_ball.visible = false
	for side: float in [-1.0, 1.0]:
		var glove := part(Kit.glove(), Vector3(side * 0.2, 0.03, -0.17))
		glove.scale = Vector3(side, 1, 1) # Its thumb is on the other side.
		glove.rotation.y = PI - side * 0.3
		_gloves.append(glove)
	_score = words("", 0.024, Vector3(0, 0.024, 0.15), Color("ffe0a0"), "sign")
	_score.rotation.x = -1.1
	_station = station("Find the ball", "", Vector3(0.66, 0.26, 0.4), Vector3(0, 0.13, 0), Vector3(0, 0.55, 0.52), Vector3(0, 0.05, -0.03))
	_station.field_of_view = 52.0
	_station.pressed.connect(_pressed)
	_station.began.connect(func() -> void: _station.say_hint("[Space]  Start      [Esc]  Step away" if mode == Mode.IDLE else ""))
	_station.finished.connect(_stop)
	_show_score()


func capture() -> Variant:
	return {"best": best, "cheated": _cheated, "prized": _prized}


func restore(state: Variant) -> void:
	best = int(state.get("best", 0))
	_cheated = bool(state.get("cheated", false))
	_prized = bool(state.get("prized", false))
	_show_score()


func _show_score() -> void:
	_score.text = "IN A ROW  %d      BEST  %d" % [streak, best]


func _pressed(event: InputEvent) -> void:
	if mode == Mode.IDLE and event.is_action_pressed(&"fire"):
		_play_round()
	elif mode == Mode.CHOOSE:
		var place := Kit.one_of_three(event)
		if place >= 0:
			_choose(place)


func _play_round() -> void:
	_run += 1
	var run := _run
	mode = Mode.BUSY
	_station.say_hint("Watch the ball")
	ball_place = randi() % 3
	_place_ball()
	await _lift(ball_place, 0.13, 0.25)
	if run != _run:
		return
	await _wait(0.6)
	if run != _run:
		return
	await _lift(ball_place, 0.0, 0.2)
	_ball.visible = false
	var each := maxf(0.13, 0.46 - streak * 0.05)
	for i: int in 4 + mini(streak, 7):
		if run != _run:
			return
		var a := randi() % 3
		await _swap(a, (a + 1 + randi() % 2) % 3, each)
	if run != _run:
		return
	_rest_gloves()
	mode = Mode.CHOOSE
	_station.say_hint("[1] [2] [3]  Lift a cup")


func _swap(a: int, b: int, seconds: float) -> void:
	var one := _cups[a]
	var two := _cups[b]
	var from := one.position
	var to := two.position
	sound("mall_magic_slide", Vector3.ZERO, -16.0, clampf(0.4 / seconds, 0.9, 1.8))
	var tween := create_tween()
	tween.tween_method(func(done: float) -> void:
		var angle := PI * smoothstep(0.0, 1.0, done)
		var middle := (from + to) / 2.0
		var reach := (from - to) / 2.0
		var bulge := sin(angle) * 0.075
		one.position = middle + reach * cos(angle) + Vector3(0, 0, bulge)
		two.position = middle - reach * cos(angle) - Vector3(0, 0, bulge)
		var ends := [one.position, two.position]
		ends.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.x < q.x)
		for i: int in 2:
			_gloves[i].position = (ends[i] as Vector3) + Vector3(0, 0.11, -0.1), 0.0, 1.0, seconds)
	await tween.finished
	_cups[a] = two
	_cups[b] = one
	if ball_place == a:
		ball_place = b
	elif ball_place == b:
		ball_place = a


func _choose(place: int) -> void:
	var run := _run
	mode = Mode.BUSY
	_station.say_hint("")
	_rest_gloves()
	if streak == 3 and not _cheated:
		_cheat(run)
		return
	_place_ball()
	await _lift(place, 0.13, 0.22)
	if run != _run:
		return
	if place == ball_place:
		streak += 1
		best = maxi(best, streak)
		sound("right", Vector3.ZERO, -10.0)
		Kit.sparkle(self, _ball.position + Vector3.UP * 0.03, Color("ffd27a"), 14, 0.5)
		if streak == PRIZE and not _prized:
			_award()
			return
	else:
		await _wait(0.35)
		sound("mall_magic_cup", Vector3.ZERO, -10.0)
		await _lift(ball_place, 0.13, 0.22)
		if run != _run:
			return
		if streak > 2:
			Captions.say(self, "The gloves look a little sorry.")
		streak = 0
	_show_score()
	await _wait(0.9)
	if run == _run:
		await _settle()


## All three cups are empty. The ball is somewhere better.
func _cheat(run: int) -> void:
	_cheated = true
	_ball.visible = false
	for i: int in 3:
		_lift(i, 0.13, 0.25)
		sound("mall_magic_cup", Vector3.ZERO, -10.0, 0.9 + i * 0.1)
		await _wait(0.45)
		if run != _run:
			return
	for i: int in 2: # A shrug.
		var glove := _gloves[i]
		create_tween().tween_property(glove, "rotation:x", 1.1, 0.3).set_trans(Tween.TRANS_BACK)
		create_tween().tween_property(glove, "position:y", 0.12, 0.3)
	Captions.say(self, "Not there. Not there. Not there either.")
	await _wait(1.9)
	if run != _run:
		return
	streak += 1
	best = maxi(best, streak)
	_show_score()
	_rest_gloves()
	await _settle()
	var player := _station.player
	if player == null:
		return
	_station.leave()
	var found := Held.new(&"mall_ball", "Red ball", Vector3.ONE * 0.04)
	ball(0.017, Vector3(0, 0.017, 0), "#d02c34 r0.6", found)
	found.pose.origin = Vector3(0.12, -0.15, -0.38)
	Hands.of(player).take(found)
	sound("pop", Vector3.ZERO, -10.0)
	Captions.say(self, "You had it all along.")


func _award() -> void:
	_prized = true
	_show_score()
	sound("mall_magic_tada", Vector3.ZERO, -8.0)
	for i: int in 6:
		for side: int in 2:
			_gloves[side].position = Vector3((side * 2 - 1) * (0.05 if i % 2 == 0 else 0.13), 0.2, -0.12)
		if i % 2 == 0:
			sound("mall_magic_card", Vector3.ZERO, -8.0, 0.7)
		await _wait(0.16)
	_rest_gloves()
	await _settle()
	if _station.player == null:
		return
	var player := _station.player
	_station.leave()
	Hands.of(player).take(preload("res://game/props/mall/magic/novelty.gd").make("good_wand"))
	Captions.say(self, "Seven in a row. The gloves would like you to have the good one.", 5.0)


func _settle() -> void:
	for i: int in 3:
		_lift(i, 0.0, 0.2)
	await _wait(0.25)
	_ball.visible = false
	mode = Mode.IDLE
	if _station.in_use():
		_station.say_hint("[Space]  Again      [Esc]  Step away")


## Leaving in the middle puts everything back.
func _stop() -> void:
	_run += 1
	mode = Mode.IDLE
	_ball.visible = false
	if not is_inside_tree():
		return
	for i: int in 3:
		_cups[i].position = Vector3((i - 1) * APART, 0.012, 0)
	_rest_gloves()


func _place_ball() -> void:
	_ball.position = Vector3((ball_place - 1) * APART, 0.029, 0)
	_ball.visible = true


func _rest_gloves() -> void:
	for i: int in 2:
		_gloves[i].position = Vector3((i * 2 - 1) * 0.2, 0.03, -0.17)
		_gloves[i].rotation = Vector3(0, PI - (i * 2 - 1) * 0.3, 0)


func _lift(place: int, height: float, seconds: float) -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(_cups[place], "position:y", 0.012 + height, seconds).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_cups[place], "rotation:x", -0.35 if height > 0.0 else 0.0, seconds)
	if height == 0.0 and _cups[place].position.y > 0.05:
		sound("mall_magic_cup", Vector3.ZERO, -14.0)
	await tween.finished


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
