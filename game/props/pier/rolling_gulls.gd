class_name PierRollingGulls
extends PierRollingGame
## Whack-a-gull. Gulls come up through a slope of pier planks and go down again
## when a padded mallet lands on them. They get quicker for as long as it lasts.

const LENGTH := 32.0 # Seconds in a round.
const DECK := Vector3(0, 0.9, 0.02)
const TILT := 0.21 # Radians the planks slope toward the player.
const HOLES: Array[Vector2] = [
	Vector2(-0.45, -0.18), Vector2(-0.15, -0.18), Vector2(0.15, -0.18), Vector2(0.45, -0.18),
	Vector2(-0.3, 0.12), Vector2(0.0, 0.12), Vector2(0.3, 0.12),
]
const DOWN := -0.24
const HIT_RADIUS := 0.125
const RAISED := 0.95 # Radians.
const SWING := 0.075 # Seconds from the top to the planks.
const HINT := "[Mouse]  Aim     [Click] or [Space]  Whack"

class Bird:
	var node: MeshInstance3D
	var left := 0.0 # Seconds it still means to stay.
	var height := DOWN
	var speed := 0.0
	var is_up := false
	var is_hit := false
	var has_fry := false
	var squash := 0.0

var birds: Array[Bird] = []
var score := 0
var clock := -1.0 # Seconds into the round, or below 0 between rounds.
var aim := Vector2(0, 0.0)

var _deck: Node3D
var _mallet: Node3D
var _meshes: Array[ArrayMesh] = [] # Plain, with a chip, and hit.
var _reels: PierRollingReels
var _swing := -1.0
var _landed := false
var _follow := Vector2.ZERO
var _next := 0.0
var _rest := 0.0
var _hums := 0.0


func _ready() -> void:
	remember()
	_deck = pivot(DECK)
	_deck.rotation.x = TILT
	_meshes = [_make_gull(false, false), _make_gull(true, false), _make_gull(false, true)]
	for hole: Vector2 in HOLES:
		var bird := Bird.new()
		bird.node = part(_meshes[0], Vector3(hole.x, DOWN, hole.y), _deck)
		bird.node.rotation.y = -hole.x * 0.5
		bird.node.hide()
		birds.append(bird)
	_make_mallet()
	picture("gulls", Vector2(1.34, 0.62), Vector3(0, 1.62, -0.335))
	PierBulbs.along(self, PackedVector3Array([Vector3(-0.7, 1.29, -0.325), Vector3(-0.7, 1.95, -0.325), Vector3(0.7, 1.95, -0.325), Vector3(0.7, 1.29, -0.325)]), 0.11, Color("ffb860"), 3.0, 0.017, true)
	_reels = PierRollingReels.add(self, 2, Vector3(0.0, 1.195, -0.352), 0.095)
	_reels.clicked.connect(func() -> void: sound("pier_rolling_reel", _reels.position, -14.0, randf_range(0.95, 1.05)))
	add_voice(Vector3(0.62, 2.1, -0.3))
	open_desk("Play whack-a-gull", Vector3(1.4, 0.7, 0.9), Vector3(0, 1.1, 0.1))
	desk.hint = HINT + "     The first whack starts it"
	desk.began.connect(_begin)
	desk.finished.connect(_stop)
	desk.pressed.connect(_on_pressed)
	set_process(false)


## Straight above a hole's gull, in the planks' own space.
func up_count() -> int:
	return birds.filter(func(bird: Bird) -> bool: return bird.is_up and not bird.is_hit).size()


func _begin() -> void:
	look_from(Vector3(0, 1.72, 0.86), Vector3(0, 1.06, -0.12), 3.0, true)
	desk.field_of_view = 62.0
	_reels.turn_to(0)
	set_process(true)


## Leaving halfway sends every gull home. The next round starts clean.
func _stop() -> void:
	clock = -1.0
	for bird: Bird in birds:
		bird.is_up = false


func _on_pressed(event: InputEvent) -> void:
	var moved := dots(event)
	if moved != Vector2.ZERO:
		_aim_at(aim + moved * 0.00115)
	elif is_press(event) and _swing < 0.0 and _rest <= 0.0:
		_swing = 0.0
		_landed = false
		if clock < 0.0:
			_start()


func _start() -> void:
	clock = 0.0
	score = 0
	_next = 0.5
	_reels.turn_to(0)
	sound("pier_rolling_buzzer", Vector3(0, 1.3, -0.3), -8.0)
	desk.say_hint(HINT)
	if best == 0:
		say("gull_start")


func _aim_at(at: Vector2) -> void:
	aim = Vector2(clampf(at.x, -0.6, 0.6), clampf(at.y, -0.3, 0.27))


func _process(delta: float) -> void:
	if desk.in_use():
		var stick := desk.stick()
		if stick != Vector2.ZERO:
			_aim_at(aim + stick * 1.1 * delta)
	_rest = maxf(_rest - delta, 0.0)
	if clock >= 0.0:
		_play(delta)
	var moving := _swing >= 0.0
	for bird: Bird in birds:
		moving = _move(bird, delta) or moving
	_move_mallet(delta)
	move_camera(delta)
	if not moving and not desk.in_use():
		set_process(false)


func _play(delta: float) -> void:
	clock += delta
	if clock >= LENGTH:
		_finish_round()
		return
	var haste := clock / LENGTH
	_next -= delta
	if _next > 0.0 or up_count() >= 1 + int(haste * 3.2):
		return
	_next = lerpf(0.75, 0.28, haste) * randf_range(0.7, 1.3)
	var free := birds.filter(func(bird: Bird) -> bool: return not bird.is_up and bird.height < DOWN + 0.02)
	if free.is_empty():
		return
	pop(birds.find(free.pick_random()), lerpf(1.5, 0.62, haste), randf() < 0.16)


## Sends one gull up for some seconds.
func pop(hole: int, stay: float, with_fry := false) -> void:
	var bird := birds[hole]
	bird.is_up = true
	bird.is_hit = false
	bird.has_fry = with_fry
	bird.left = stay
	bird.node.mesh = _meshes[1 if with_fry else 0]
	bird.node.show()
	sound("pier_rolling_pop", _over(hole), -9.0, randf_range(0.92, 1.1))
	if randf() < 0.3:
		sound("pier_rolling_gull", _over(hole), -12.0, randf_range(0.95, 1.2))


func _move(bird: Bird, delta: float) -> bool:
	if bird.is_up:
		bird.left -= delta
		if bird.left <= 0.0:
			bird.is_up = false
	# A stiff spring on the way up, which overshoots, and a quick pull down.
	var goal := 0.0 if bird.is_up and not bird.is_hit else DOWN
	bird.speed += ((goal - bird.height) * (900.0 if goal == 0.0 else 420.0) - bird.speed * 36.0) * minf(delta, 0.02)
	bird.height = maxf(bird.height + bird.speed * minf(delta, 0.02), DOWN)
	bird.squash = move_toward(bird.squash, 0.0, delta * 5.0)
	if bird.height <= DOWN + 0.004 and goal == DOWN:
		bird.height = DOWN
		bird.speed = 0.0
		bird.node.hide()
		return false
	bird.node.position.y = bird.height
	bird.node.rotation.z = sin(bird.left * 9.0) * 0.06
	var flat := 1.0 - 0.45 * bird.squash
	bird.node.scale = Vector3(2.0 - flat, flat, 2.0 - flat)
	return true


func _move_mallet(delta: float) -> void:
	_follow = _follow.lerp(aim, 1.0 - exp(-24.0 * delta))
	var raised := RAISED
	if _swing >= 0.0:
		_swing += delta
		if _swing < SWING:
			raised = RAISED * (1.0 - pow(_swing / SWING, 2.0))
		else:
			if not _landed:
				_landed = true
				_land()
			var back := (_swing - SWING) / 0.19
			raised = RAISED * (1.0 - pow(1.0 - minf(back, 1.0), 2.0))
			if back >= 1.0:
				_swing = -1.0
	var hinge := Vector3(0, 0.06, 0.42) # The player's fist.
	var turned := Basis(Vector3.RIGHT, raised) * Basis(Vector3.UP, 0.32)
	var lift := 0.09 * raised / RAISED
	_mallet.transform = Transform3D(turned, Vector3(_follow.x, lift, _follow.y) + hinge + turned * -hinge)
	_mallet.visible = desk.in_use()


func _land() -> void:
	var struck := false
	for i: int in birds.size():
		var bird := birds[i]
		if bird.is_up and not bird.is_hit and bird.height > DOWN * 0.6 and aim.distance_to(HOLES[i]) < HIT_RADIUS:
			struck = true
			bird.is_hit = true
			bird.left = 0.12
			bird.squash = 1.0
			bird.node.mesh = _meshes[2]
			if clock >= 0.0:
				score += 3 if bird.has_fry else 1
				_reels.turn_to(score)
			sound("pier_rolling_squawk", _over(i), -4.0, randf_range(0.88, 1.16))
			if bird.has_fry:
				sound("pier_rolling_chime", _over(i), -10.0)
	sound("pier_rolling_thump" if struck else "pier_rolling_thud", _over_point(aim), -2.0, randf_range(0.94, 1.06))
	if desk.in_use():
		desk.view.global_position += Vector3.DOWN * 0.012


func _finish_round() -> void:
	clock = -1.0
	_rest = 0.9 # So the last swing does not start another round.
	for bird: Bird in birds:
		bird.is_up = false
	sound("pier_rolling_buzzer", Vector3(0, 1.3, -0.3), -8.0, 0.8)
	var tickets := 0
	for step: Vector2i in [Vector2i(1, 1), Vector2i(9, 2), Vector2i(15, 3), Vector2i(21, 5), Vector2i(28, 7), Vector2i(35, 9), Vector2i(43, 12)]:
		if score >= step.x:
			tickets = step.y
	var words := pay_out("gulls", score, tickets)
	desk.say_hint("Gulls sent home: %s.     [Click]  Again     [Esc]  Leave" % words)
	if score >= 28:
		say("gull_good")


func _over(hole: int) -> Vector3:
	return _over_point(HOLES[hole])


func _over_point(at: Vector2) -> Vector3:
	return _deck.transform * Vector3(at.x, 0.1, at.y)


func _make_mallet() -> void:
	var mold := PierRollingMold.new()
	mold.lathe([Vector2(0, 0), Vector2(0.05, 0.004), Vector2(0.058, 0.018), Vector2(0.056, 0.03), Vector2(0.056, 0.1), Vector2(0.058, 0.112), Vector2(0.05, 0.126), Vector2(0, 0.13)], Vector3.ZERO, "#8f3d31 r0.75")
	mold.ring(0.057, 0.004, Vector3(0, 0.03, 0), "#c9a05a r0.6")
	mold.ring(0.057, 0.004, Vector3(0, 0.1, 0), "#c9a05a r0.6")
	mold.tube([Vector3(0, 0.065, -0.03), Vector3(0, 0.064, 0.2), Vector3(0, 0.06, 0.44)], 0.013, "#8a6a48 r0.7", 9)
	for i: int in 6: # String wound round the grip.
		mold.ring(0.0145, 0.0035, Vector3(0, 0.0615, 0.32 + i * 0.017), "#cfc0a0 r0.95", Vector3(90, 0, 0), 9)
	_mallet = part(mold.mesh(), Vector3.ZERO, _deck)
	_mallet.hide()


static func _make_gull(with_fry: bool, hit: bool) -> ArrayMesh:
	const WHITE := "#d8d2c2 r0.55"
	const GRAY := "#7f888b r0.6"
	const BEAK := "#c98a35 r0.5"
	var mold := PierRollingMold.new()
	mold.lathe([Vector2(0.03, -0.2), Vector2(0.052, -0.18), Vector2(0.064, -0.08), Vector2(0.062, 0.0), Vector2(0.05, 0.05), Vector2(0.036, 0.085), Vector2(0.03, 0.12)], Vector3.ZERO, WHITE)
	for side: float in [-1.0, 1.0]: # Folded wings.
		mold.ball(Vector3(0.03, 0.17, 0.09), Vector3(0.056 * side, -0.02, -0.018), GRAY, Vector3(10, 0, 4 * side), 10)
		mold.ball(Vector3(0.022, 0.07, 0.05), Vector3(0.056 * side, -0.09, -0.04), "#2f3235 r0.6", Vector3(20, 0, 0), 8)
	mold.ball(Vector3(0.088, 0.08, 0.094), Vector3(0, 0.142, 0.008), WHITE)
	for side: float in [-1.0, 1.0]:
		if hit: # Two little crosses.
			for turn: float in [45.0, -45.0]:
				mold.box(Vector3(0.026, 0.006, 0.004), Vector3(0.026 * side, 0.155, 0.05), "#1d1a18", Vector3(-15, 25 * side, turn), 0.001)
		else:
			mold.ball(Vector3(0.024, 0.024, 0.014), Vector3(0.027 * side, 0.154, 0.043), "#dcb53e r0.3", Vector3(-10, 30 * side, 0), 10)
			mold.ball(Vector3(0.011, 0.012, 0.008), Vector3(0.0285 * side, 0.154, 0.0495), "#17120f r0.2", Vector3.ZERO, 8)
			mold.box(Vector3(0.036, 0.007, 0.012), Vector3(0.027 * side, 0.168, 0.046), GRAY, Vector3(0, 25 * side, 24 * side), 0.002)
	mold.lathe([Vector2(0.018, 0), Vector2(0.014, 0.035), Vector2(0.009, 0.06), Vector2(0, 0.07)], Vector3(0, 0.139, 0.046), BEAK, Vector3(96, 0, 0), 10)
	if hit: # The beak hangs open.
		mold.lathe([Vector2(0.013, 0), Vector2(0.009, 0.034), Vector2(0, 0.046)], Vector3(0, 0.122, 0.044), BEAK, Vector3(140, 0, 0), 8)
	else:
		mold.lathe([Vector2(0.013, 0), Vector2(0.009, 0.034), Vector2(0, 0.05)], Vector3(0, 0.127, 0.046), BEAK, Vector3(104, 0, 0), 8)
	mold.ball(Vector3(0.008, 0.008, 0.008), Vector3(0, 0.122, 0.092), "#a8382a", Vector3.ZERO, 6)
	if with_fry:
		for i: int in 2:
			mold.box(Vector3(0.095, 0.01, 0.01), Vector3(0.005 * i, 0.128 - i * 0.008, 0.088 - i * 0.014), "#d9a84e r0.7", Vector3(0, 9 - 21 * i, 4), 0.002)
	return mold.mesh()
