extends ArcadeGame
## A pinball table. The city has lost its power: knock down both banks of
## breakers to bring a district back, then feed the substation for more balls.
##
## The ball is a circle rolled in small steps against lines, posts and moving
## flippers. Lengths are in table dots and the table slopes towards +y.

const BALL := 9.0
const STEPS := 8
const DT := TICK / STEPS
const SLOPE := 620.0
const FASTEST := 1500.0
const MIDDLE := 187.0 # The playfield's own center. The plunger lane is beside it.
const LANE_X := 375.0
const REST := 718.0
const FLIPPER := 58.0
const FLIPPER_WIDTH := 6.5
const FLIPPER_DOWN := 0.5
const FLIPPER_UP := -0.5
const DISTRICTS := 8
const SAUCER := Vector2(187, 408)
const SAVE_SECONDS := 12.0

class Rail:
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var bounce := 0.45
	var kick := 0.0
	var one_way := Vector2.ZERO # Only stops balls moving against this.
	var flash := 0.0

class Post:
	var at := Vector2.ZERO
	var radius := 4.0
	var kick := 0.0
	var flash := 0.0

class Target:
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var bank := 0
	var down := false
	var flash := 0.0

class Ball:
	var at := Vector2.ZERO
	var motion := Vector2.ZERO
	var still := 0.0
	var held := 0.0 # Seconds left in the substation.
	var launched := false
	var trail: Array[Vector2] = []

class Flipper:
	var pivot := Vector2.ZERO
	var side := 1.0 # 1 points right, -1 left.
	var swing := FLIPPER_DOWN
	var spin := 0.0

	func tip() -> Vector2:
		return pivot + Vector2(side * cos(swing), sin(swing)) * FLIPPER

var _rails: Array[Rail] = []
var _posts: Array[Post] = []
var _targets: Array[Target] = []
var _slings: Array[Rail] = []
var _balls: Array[Ball] = []
var _flippers: Array[Flipper] = []
var _lanes: Array[bool] = [false, false, false]
var _ball_number := 1
var _charge := 0.0
var _charging := false
var _districts := 0
var _multiplier := 1
var _bonus := 0
var _ready_for_more := false
var _to_serve := 0
var _serve_in := 0.0
var _save := 0.0
var _notice := ""
var _notice_for := 0.0
var _next_notice := "" # Follows the one on the display.
var _ending := 0.0
var _nudges := 0.0
var _tilted := false
var _shake := Vector2.ZERO
var _was_left := false
var _was_right := false
var _blocks: Array[Array] = [] # City blocks painted on the table: [rect, district]


func _setup() -> void:
	size = Vector2i(400, 800)
	detail = 2
	title = "BLACKOUT"
	controls = ["SPACE  HOLD AND LET GO TO LAUNCH", "A  LEFT FLIPPER   D  RIGHT", "Q  NUDGE"]
	ink = Color("ffd24a")
	paper = Color("070b1c")
	par = 150000
	_build_table()
	_build_city()


func _build_table() -> void:
	# The arch over the top, then the sides and the plunger lane.
	var center := Vector2(200, 200)
	var before := center + Vector2(-188, 0)
	for i: int in range(1, 33):
		var next := center + Vector2.from_angle(PI + PI * i / 32.0) * 188.0
		_rail(before, next, 0.2)
		before = next
	_rail(Vector2(12, 200), Vector2(12, 800))
	_rail(Vector2(388, 200), Vector2(388, 800))
	_rail(Vector2(362, 212), Vector2(362, 800))
	_post(Vector2(362, 212), 3)
	var gate := _rail(Vector2(362, 212), Vector2(392, 166), 0.2)
	gate.one_way = Vector2(-46, -30).normalized()
	for side: float in [-1.0, 1.0]:
		# Outlane, inlane and the slope down to the flipper.
		_rail(_mirror(44, 566, side), _mirror(44, 642, side), 0.3)
		_rail(_mirror(44, 642, side), _mirror(114, 686, side), 0.1)
		_post(_mirror(44, 566, side), 3)
		# Slingshot: a kicking face and two dull ones.
		var top := _mirror(76, 560, side)
		var bottom := _mirror(120, 648, side)
		var corner := _mirror(76, 622, side)
		var face := _rail(top, bottom, 0.4)
		face.kick = 430.0
		_slings.append(face)
		_rail(top, corner, 0.4)
		_rail(corner, bottom, 0.4)
		for place: Vector2 in [top, bottom, corner]:
			_post(place, 4)
		var flipper := Flipper.new()
		flipper.pivot = _mirror(118, 692, side)
		flipper.side = -side
		_flippers.append(flipper)
		# A bank of three breakers, on an angled shelf.
		var high := _mirror(16, 330, side)
		var low := _mirror(46, 450, side)
		_rail(_mirror(12, 318, side), high)
		_rail(high, low)
		_rail(low, _mirror(12, 480, side))
		_post(low, 3)
		for i: int in 3:
			var target := Target.new()
			var out := Vector2(-side * 6, -1.5)
			target.from = high.lerp(low, 0.08 + i * 0.3) + out
			target.to = high.lerp(low, 0.32 + i * 0.3) + out
			target.bank = 0 if side < 0 else 1
			_targets.append(target)
	for i: int in 4: # Dividers between the three lanes at the top.
		var x := MIDDLE - 54 + i * 36
		_rail(Vector2(x, 112), Vector2(x, 146), 0.3)
		_post(Vector2(x, 112), 3)
		_post(Vector2(x, 146), 3)
	for place: Vector2 in [Vector2(136, 226), Vector2(238, 226), Vector2(187, 300)]:
		_post(place, 23).kick = 460.0
	_post(Vector2(98, 500), 5)
	_post(Vector2(276, 500), 5)


func _rail(from: Vector2, to: Vector2, bounce := 0.45) -> Rail:
	var rail := Rail.new()
	rail.from = from
	rail.to = to
	rail.bounce = bounce
	_rails.append(rail)
	return rail


func _post(at: Vector2, radius: float) -> Post:
	var post := Post.new()
	post.at = at
	post.radius = radius
	_posts.append(post)
	return post


## Side -1 gives the place itself, 1 its reflection across the playfield.
func _mirror(x: float, y: float, side: float) -> Vector2:
	return Vector2(x if side < 0 else MIDDLE * 2 - x, y)


func _build_city() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for row: int in 16:
		for column: int in 8:
			var spot := Rect2(30 + column * 40, 60 + row * 40, 32, 32)
			_blocks.append([spot, row / 4 * 2 + column / 4, random.randf()])


func _start() -> void:
	_ball_number = 1
	_districts = 0
	_multiplier = 1
	_bonus = 0
	_ready_for_more = false
	_tilted = false
	_ending = 0.0
	_nudges = 0.0
	_lanes = [false, false, false]
	_balls.clear()
	_serve_in = 0.0
	for target: Target in _targets:
		target.down = false
	_to_serve = 1
	_say("RESTORE THE POWER")
	_next_notice = "HIT 6 YELLOW BREAKERS"


func _say(words: String, seconds := 2.2) -> void:
	_notice = words
	_notice_for = seconds
	_next_notice = ""


func _serve() -> void:
	var ball := Ball.new()
	ball.at = Vector2(LANE_X, REST)
	_balls.append(ball)
	_charge = 0.0


func _tick() -> void:
	_notice_for -= TICK
	if _notice_for <= 0.0 and not _next_notice.is_empty():
		_say(_next_notice, 2.6)
	_save = maxf(_save - TICK, 0.0)
	_nudges = maxf(_nudges - TICK * 0.5, 0.0)
	_shake = _shake.lerp(Vector2.ZERO, 0.2)
	for thing: RefCounted in _posts + _rails + _targets:
		thing.set(&"flash", maxf(thing.get(&"flash") - TICK * 5.0, 0.0))
	if _ending > 0.0:
		_ending -= TICK
		if _ending <= 0.0:
			_after_drain()
		return
	if _to_serve > 0:
		_serve_in -= TICK
		if _serve_in <= 0.0 and not _balls.any(func(ball: Ball) -> bool: return ball.at.x > 362 and ball.at.y > 300):
			_to_serve -= 1
			_serve_in = 1.0
			_serve()
	_plunge()
	if extra_tapped:
		_nudge()
	if not _tilted and (left_held and not _was_left or right_held and not _was_right):
		sound(ArcadeSound.tone(180, 90, 0.05, ArcadeSound.Wave.SQUARE, 0.4))
		if right_held and not _was_right:
			_lanes.push_front(_lanes.pop_back()) # Flippers move the lane lights along.
		else:
			_lanes.push_back(_lanes.pop_front())
	_was_left = left_held
	_was_right = right_held
	for i: int in STEPS:
		_swing()
		for ball: Ball in _balls:
			_roll(ball)
		if _balls.size() > 1:
			_knock_together()
	for i: int in range(_balls.size() - 1, -1, -1):
		var ball := _balls[i]
		ball.trail.push_front(ball.at)
		if ball.trail.size() > 6:
			ball.trail.pop_back()
		_free_if_stuck(ball)
		if ball.at.y > 790 and ball.at.x < 362 or not is_finite(ball.at.x + ball.at.y):
			_balls.remove_at(i)
			_drain()


func _waiting_ball() -> Ball:
	for ball: Ball in _balls:
		if ball.at.x > 362 and ball.at.y > REST - 4 and absf(ball.motion.y) < 40:
			return ball
	return null


func _plunge() -> void:
	var ball := _waiting_ball()
	if ball == null:
		_charging = false
		_charge = 0.0
		return
	var pulling := fire or stick.y > 0.5
	# Extra balls launch themselves.
	if _balls.size() > 1:
		_charge = 0.8
		_charging = true
		pulling = false
	if pulling:
		_charging = true
		_charge = minf(_charge + TICK * 0.8, 1.0)
	elif _charging:
		ball.motion.y = -(720.0 + 730.0 * _charge)
		if not ball.launched:
			ball.launched = true
			_save = maxf(_save, SAVE_SECONDS)
		_charging = false
		_charge = 0.0
		sound(ArcadeSound.tone(90, 420, 0.2, ArcadeSound.Wave.SAW, 0.5))


func _nudge() -> void:
	if _tilted:
		return
	_nudges += 1.0
	var push := Vector2(randf_range(-70, 70), -130)
	_shake = Vector2(push.x, push.y) * 0.05
	for ball: Ball in _balls:
		if ball.held <= 0.0 and ball.at.x < 362:
			ball.motion += push
	sound(ArcadeSound.tone(60, 40, 0.15, ArcadeSound.Wave.TRIANGLE, 0.9))
	if _nudges > 2.6:
		_tilted = true
		_say("TILT", 4.0)
		sound(ArcadeSound.tone(300, 60, 0.9, ArcadeSound.Wave.SAW, 0.6))
	elif _nudges > 1.7:
		_say("CAREFUL", 1.0)


func _swing() -> void:
	for flipper: Flipper in _flippers:
		var up := (left_held if flipper.side > 0 else right_held) and not _tilted
		var goal := FLIPPER_UP if up else FLIPPER_DOWN
		var before := flipper.swing
		flipper.swing = move_toward(before, goal, (21.0 if up else 11.0) * DT)
		flipper.spin = (flipper.swing - before) / DT


func _roll(ball: Ball) -> void:
	if ball.held > 0.0:
		ball.held -= DT
		ball.at = SAUCER
		if ball.held <= 0.0:
			ball.motion = Vector2(randf_range(-90, 90), 260)
			ball.at = SAUCER + Vector2(0, 16)
			sound(ArcadeSound.tone(120, 500, 0.12, ArcadeSound.Wave.SQUARE, 0.5))
		return
	ball.motion.y += SLOPE * DT
	ball.motion = (ball.motion * (1.0 - 0.12 * DT)).limit_length(FASTEST)
	var before := ball.at
	ball.at += ball.motion * DT
	if ball.at.x > 362 and ball.at.y > REST and ball.motion.y > 0.0:
		ball.at.y = REST
		ball.motion = Vector2(0, -ball.motion.y * 0.25 if ball.motion.y > 60 else 0.0)
	for rail: Rail in _rails:
		var close := Geometry2D.get_closest_point_to_segment(ball.at, rail.from, rail.to)
		var gap := ball.at - close
		if gap.length_squared() >= BALL * BALL:
			continue
		if rail.one_way != Vector2.ZERO:
			# Let the ball through from below, and until it has cleared the gate.
			if ball.motion.dot(rail.one_way) > 0.0 or (ball.at - rail.from).dot(rail.one_way) < 0.0:
				continue
		var speed := _push_out(ball, gap, BALL, rail.bounce)
		if rail.kick > 0.0 and speed > 60.0:
			ball.motion += gap.normalized() * rail.kick
			rail.flash = 1.0
			_add(110)
			sound(ArcadeSound.tone(420, 180, 0.08, ArcadeSound.Wave.SQUARE, 0.5))
	for post: Post in _posts:
		var gap := ball.at - post.at
		if gap.length_squared() >= (BALL + post.radius) ** 2:
			continue
		_push_out(ball, gap, BALL + post.radius, 0.5)
		if post.kick > 0.0:
			ball.motion = gap.normalized() * maxf(ball.motion.length(), post.kick)
			post.flash = 1.0
			_add(250)
			sound(ArcadeSound.tone(700, 350, 0.1, ArcadeSound.Wave.TRIANGLE, 0.9))
	for target: Target in _targets:
		if target.down:
			continue
		var gap := ball.at - Geometry2D.get_closest_point_to_segment(ball.at, target.from, target.to)
		if gap.length_squared() < (BALL + 2) ** 2:
			_push_out(ball, gap, BALL + 2, 0.5)
			_trip(target)
	for flipper: Flipper in _flippers:
		_strike(ball, flipper)
	_cross_lanes(ball, before)
	if ball.at.distance_squared_to(SAUCER) < 100 and ball.motion.length() < 700:
		_feed_substation(ball)


## Moves the ball clear of something and turns it back. Returns how hard it hit.
func _push_out(ball: Ball, gap: Vector2, reach: float, bounce: float, moving := Vector2.ZERO) -> float:
	var out := gap.normalized() if gap != Vector2.ZERO else Vector2.UP
	ball.at += out * (reach - gap.length())
	var speed := (ball.motion - moving).dot(out)
	if speed < 0.0:
		ball.motion -= out * speed * (1.0 + (bounce if speed < -30.0 else 0.0))
	return -speed


func _strike(ball: Ball, flipper: Flipper) -> void:
	var close := Geometry2D.get_closest_point_to_segment(ball.at, flipper.pivot, flipper.tip())
	var gap := ball.at - close
	if gap.length_squared() >= (BALL + FLIPPER_WIDTH) ** 2:
		return
	var arm := close - flipper.pivot
	var moving := Vector2(-arm.y, arm.x) * flipper.spin * flipper.side
	_push_out(ball, gap, BALL + FLIPPER_WIDTH, 0.3, moving)


func _knock_together() -> void:
	for i: int in _balls.size():
		for j: int in range(i + 1, _balls.size()):
			var a := _balls[i]
			var b := _balls[j]
			var gap := a.at - b.at
			if gap.length_squared() >= 4 * BALL * BALL or a.held > 0.0 or b.held > 0.0 or gap == Vector2.ZERO:
				continue
			var out := gap.normalized()
			var apart := out * (2 * BALL - gap.length()) / 2.0
			a.at += apart
			b.at -= apart
			var speed := (a.motion - b.motion).dot(out)
			if speed < 0.0:
				a.motion -= out * speed * 0.9
				b.motion += out * speed * 0.9


func _cross_lanes(ball: Ball, before: Vector2) -> void:
	if before.y < 130 and ball.at.y >= 130:
		var lane := floori((ball.at.x - (MIDDLE - 54)) / 36.0)
		if lane >= 0 and lane < 3:
			_add(500)
			sound(ArcadeSound.tone(880, 990, 0.1, ArcadeSound.Wave.TRIANGLE, 0.7))
			_lanes[lane] = true
			if false not in _lanes:
				_lanes = [false, false, false]
				_multiplier = mini(_multiplier + 1, 8)
				_say("BONUS X%d" % _multiplier)
				_add(2500)


func _trip(target: Target) -> void:
	target.down = true
	target.flash = 1.0
	_add(1000)
	sound(ArcadeSound.tone(240, 120, 0.12, ArcadeSound.Wave.SQUARE, 0.6))
	var bank := _targets.filter(func(other: Target) -> bool: return other.bank == target.bank)
	if not bank.all(func(other: Target) -> bool: return other.down):
		return
	_add(3000)
	if not _targets.all(func(other: Target) -> bool: return other.down):
		_say("UPTOWN BREAKERS SET" if target.bank == 0 else "DOWNTOWN BREAKERS SET")
		return
	for other: Target in _targets:
		other.down = false
	_districts += 1
	_ready_for_more = true
	_add(10000)
	if _districts % DISTRICTS == 0:
		_say("THE WHOLE CITY IS LIT", 4.0)
		_add(100000)
	else:
		_say("DISTRICT %d RESTORED" % _districts)
	_next_notice = "HIT THE SUBSTATION"
	sound(ArcadeSound.tune([[262, 262, 0.1], [330, 330, 0.1], [392, 392, 0.1], [523, 523, 0.1], [659, 659, 0.35]],
			ArcadeSound.Wave.SQUARE, 0.5))


func _feed_substation(ball: Ball) -> void:
	ball.held = 1.0
	ball.motion = Vector2.ZERO
	if _ready_for_more and not _tilted:
		_ready_for_more = false
		_to_serve += 2 if _districts > 2 else 1
		_serve_in = 1.0
		_save = maxf(_save, SAVE_SECONDS)
		_say("MORE POWER", 2.5)
		_add(5000)
		sound(ArcadeSound.tone(100, 1600, 0.9, ArcadeSound.Wave.SAW, 0.5))
	else:
		_add(1500)
		sound(ArcadeSound.tone(200, 500, 0.4, ArcadeSound.Wave.SAW, 0.4))


func _add(points: int) -> void:
	if _tilted:
		return
	score += points
	_bonus += points / 20


func _free_if_stuck(ball: Ball) -> void:
	var resting := ball.motion.length() < 12 and ball.held <= 0.0 and ball.at.x < 362 \
			and not (left_held or right_held)
	ball.still = ball.still + TICK if resting else 0.0
	if ball.still > 1.5:
		ball.still = 0.0
		ball.motion = Vector2(randf_range(-160, 160), -220)


func _drain() -> void:
	if not _balls.is_empty() or _to_serve > 0:
		return
	if _save > 0.0 and not _tilted:
		_to_serve = 1
		_serve_in = 0.6
		_say("BALL SAVED")
		return
	_ending = 2.6
	_say("BONUS %d" % (_bonus * _multiplier), 2.6)
	if not _tilted:
		score += _bonus * _multiplier
	sound(ArcadeSound.tune([[392, 392, 0.15], [330, 330, 0.15], [262, 262, 0.15], [196, 180, 0.5]],
			ArcadeSound.Wave.TRIANGLE, 0.7))


func _after_drain() -> void:
	_bonus = 0
	_multiplier = 1
	_tilted = false
	_nudges = 0.0
	_lanes = [false, false, false]
	_ball_number += 1
	if _ball_number > 3:
		finish_game()
		return
	_to_serve = 1
	_serve_in = 0.0
	_say("BALL %d" % _ball_number)


func _paint() -> void:
	draw_set_transform(_shake)
	_paint_table()
	for ball: Ball in _balls:
		for i: int in ball.trail.size():
			draw_circle(ball.trail[i], BALL * (0.8 - i * 0.1), Color(0.7, 0.8, 1.0, 0.08))
		draw_circle(ball.at + Vector2(2, 3), BALL, Color(0, 0, 0, 0.4))
		draw_circle(ball.at, BALL, Color("aeb8cc"), true, -1.0, true)
		draw_circle(ball.at - Vector2(2, 2), BALL * 0.6, Color("dfe6f2"), true, -1.0, true)
		draw_circle(ball.at - Vector2(3.2, 3.2), BALL * 0.22, Color.WHITE, true, -1.0, true)
	_paint_lane_and_apron()
	draw_set_transform(Vector2.ZERO)


func _paint_table() -> void:
	var lit := _districts % DISTRICTS
	if _districts > 0 and lit == 0:
		lit = DISTRICTS
	for block: Array in _blocks:
		var on: bool = block[1] < lit
		draw_rect(block[0], Color("3a3216") if on else Color("121b42"))
		var spot: Rect2 = block[0]
		for i: int in 4:
			var window := spot.position + Vector2(6 + (i % 2) * 14, 6 + (i / 2) * 14)
			draw_rect(Rect2(window, Vector2(6, 6)), Color("ffd24a") if on else Color("1e2c62"))
	# Cover the corners outside the arch.
	var arch := PackedVector2Array([Vector2(0, 0), Vector2(0, 200)])
	for i: int in 17:
		arch.append(Vector2(200, 200) + Vector2.from_angle(PI + PI / 2 * i / 16.0) * 188.0)
	arch.append(Vector2(200, 0))
	draw_colored_polygon(arch, Color("04060f"))
	draw_colored_polygon(PackedVector2Array(Array(arch).map(func(at: Vector2) -> Vector2: return Vector2(400 - at.x, at.y))),
			Color("04060f"))
	var pulse := 0.5 + 0.5 * sin(clock * 6.0)
	_paint_ring(SAUCER, 15, Color("5ff2e6") if _ready_for_more else Color("2c4a78"), pulse if _ready_for_more else 0.2)
	text("SUBSTATION", SAUCER + Vector2(0, 22), Color("5ff2e6") if _ready_for_more else Color("4a639c"), 1, 0.5)
	for i: int in 3:
		var at := Vector2(MIDDLE - 36 + i * 36, 164)
		draw_circle(at, 6, Color("ff6fd0") if _lanes[i] else Color("3a2150"), true, -1.0, true)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		draw_colored_polygon(PackedVector2Array([_mirror(76, 560, side), _mirror(120, 648, side), _mirror(76, 622, side)]),
				Color("ff4d5e").lerp(Color.WHITE, _slings[i].flash) if _slings[i].flash > 0 else Color("7a2440"))
		draw_colored_polygon(PackedVector2Array([_mirror(12, 318, side), _mirror(16, 330, side), _mirror(46, 450, side), _mirror(12, 480, side)]),
				Color("1c2750"))
	for rail: Rail in _rails:
		var color := Color("7f8fc0") if rail.one_way == Vector2.ZERO else Color("ff9a3c")
		draw_line(rail.from, rail.to, color, 3.0, true)
	for target: Target in _targets:
		if target.down:
			draw_line(target.from, target.to, Color("6bea7a"), 2.0, true)
		else:
			draw_line(target.from, target.to, Color("ffd24a"), 6.0, true)
	for post: Post in _posts:
		if post.kick > 0.0:
			draw_circle(post.at + Vector2(2, 4), post.radius, Color(0, 0, 0, 0.4), true, -1.0, true)
			draw_circle(post.at, post.radius, Color("e8ecf6"), true, -1.0, true)
			draw_circle(post.at, post.radius - 4, Color("c8285a").lerp(Color("fff3b0"), post.flash), true, -1.0, true)
			draw_circle(post.at, post.radius - 13, Color("ffd24a").lerp(Color.WHITE, post.flash), true, -1.0, true)
		else:
			draw_circle(post.at, post.radius, Color("c9d2ea"), true, -1.0, true)
	for flipper: Flipper in _flippers:
		draw_line(flipper.pivot, flipper.tip(), Color("ff9a3c"), FLIPPER_WIDTH * 2, true)
		draw_circle(flipper.tip(), FLIPPER_WIDTH, Color("ff9a3c"), true, -1.0, true)
		draw_circle(flipper.pivot, FLIPPER_WIDTH + 1.5, Color("ffd9a0"), true, -1.0, true)


func _paint_ring(at: Vector2, radius: float, color: Color, glow: float) -> void:
	draw_circle(at, radius + 8, Color(color, 0.25 * glow), true, -1.0, true)
	draw_circle(at, radius, Color("02040a"), true, -1.0, true)
	draw_arc(at, radius, 0, TAU, 32, color, 3.0, true)


func _paint_lane_and_apron() -> void:
	draw_rect(Rect2(LANE_X - 5, REST + BALL + _charge * 26, 10, 60), Color("a9b0c0"))
	draw_rect(Rect2(LANE_X - 8, REST + BALL + _charge * 26, 16, 5), Color("ff4d5e"))
	# The apron covers the drain and carries the display.
	draw_colored_polygon(PackedVector2Array([Vector2(12, 742), Vector2(130, 748), Vector2(244, 748), Vector2(360, 742),
			Vector2(360, 800), Vector2(12, 800)]), Color("131a38"))
	draw_rect(Rect2(28, 755, 318, 38), Color("1a0f06"))
	var amber := Color("ffa63c")
	if _notice_for > 0.0 and fmod(_notice_for, 0.3) < 0.24:
		text(_notice, Vector2(MIDDLE, 767), amber, 2, 0.5)
	elif _notice_for <= 0.0 and _waiting_ball() != null and _balls.size() == 1 and fmod(clock, 3.0) < 1.5:
		text("LET GO TO LAUNCH" if _charging else "HOLD SPACE", Vector2(MIDDLE, 767), amber, 2, 0.5)
	elif _notice_for <= 0.0:
		text(str(score), Vector2(338, 764), amber, 3, 1.0)
		text("BALL %d" % mini(_ball_number, 3), Vector2(36, 762), amber, 1)
		text("X%d%s" % [_multiplier, "  SAVE" if _save > 0.0 else ""], Vector2(36, 777), amber, 1)


func _paint_title() -> void:
	_paint_table()
	draw_rect(Rect2(0, 0, 400, 800), Color(0.02, 0.03, 0.08, 0.78))
