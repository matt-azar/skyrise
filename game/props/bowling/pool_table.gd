class_name PoolTable
extends TableGame
## A nine-foot pool table. The guest plays the house, which plays by itself.
##
## `TableSim` moves the balls, `PoolRules` judges the shots and `PoolHouse`
## picks the house's. This shows it all and takes the player's aim.

enum Phase { IDLE, MENU, PLACE, AIM, PULL, STROKE, ROLL, THINK, WALK_UP, STEADY, PAUSE }

const BED := 0.8
const RADIUS := TableSim.BALL_RADIUS
const UNSTEADY := 0.0055 # The house's hand, in radians.
const HARDEST := 9.2
const FULL_PULL := 1.5 # Seconds of holding for the hardest shot.
const PULL_BACK := 0.3
const LINE := 1.15
const RACK_MIDDLE := 0.133 # From the front ball to the middle of the rack.
const TRAY := Vector3(-0.96, 0.627, 0.7)
const STEP_AHEAD := 0.3 # Seconds of a trial shot worked out in each frame.
const TRIALS := 5
const HINT_AIM := "[Mouse]  Aim     [W] [S]  View     [Q] + mouse  Spin     Hold [Space] longer  Shoot harder"
const HINT_PLACE := "[Mouse]  Move the cue ball     [Space]  Set it down"

## "racked" for a fresh game, or "left" for one that is nearly over.
@export_enum("racked", "left") var starts := "racked"

var sim := TableSim.pool()
var rules := PoolRules.new()
var phase := Phase.IDLE
var wins := 0
var losses := 0
var playing := false
var in_hand := false

var _balls: Dictionary[int, MeshInstance3D] = {}
var _cues: Array[Node3D] = []
var _rests: Array[Transform3D] = []
var _triangle: Node3D
var _line: MeshInstance3D
var _ring: MeshInstance3D
var _onward: MeshInstance3D
var _tip_mark: MeshInstance3D
var _dice := RandomNumberGenerator.new()
var _tray: Array[int] = []
var _racked := true
var _house_breaks := false
var _found := false # The game on the table is the one it started with.

var _clock := 0.0
var _aim := 0.0 # The angle of the shot about the upright axis; 0 is along +x.
var _height := 0.25
var _tip := Vector2.ZERO
var _power := 0.0
var _speed := 0.0
var _before: Array[int] = []
var _first := -1
var _shot_from := {}
var _potted: Array[int] = []
var _scratched := false
var _plans: Array[PoolHouse.Shot] = []
var _plan: PoolHouse.Shot
var _trial: TableSim
var _tried := 0
var _slide_from := Vector3.ZERO
var _menu: Array[Callable] = []


func _ready() -> void:
	remember()
	_dice.randomize()
	for id: int in 16:
		_balls[id] = PoolKit.ball(id)
		add_child(_balls[id])
		_balls[id].basis = Basis(Vector3.UP, id * 1.7) * Basis(Vector3.RIGHT, -0.6 - 0.3 * (id % 3))
	_make_cues()
	_make_marks()
	_triangle = PoolKit.triangle()
	add_child(_triangle)
	_triangle.position = Vector3(PoolRack.FOOT.x + RACK_MIDDLE, BED, 0)
	PoolKit.chalk(self, Vector3(-0.42, BED + 0.0575, 0.735)).rotation.y = 0.4
	PoolKit.chalk(self, Vector3(1.37, BED + 0.0575, -0.22)).rotation.y = 1.1
	open_desk("Play pool", Vector3(3.0, 0.32, 1.72), Vector3(0, 0.82, 0))
	desk.field_of_view = 58.0
	desk.began.connect(_sit_down)
	desk.finished.connect(_walk_away)
	desk.pressed.connect(_on_pressed)
	if starts == "left":
		_leave_unfinished()
	else:
		PoolRack.fill(sim, PoolRules.EIGHT, 62)
	_show_balls()
	set_process(false)


## While balls roll, this is the table as it was before the shot.
func capture() -> Dictionary:
	if phase == Phase.ROLL:
		return _shot_from
	return {
		"balls": sim.capture(), "rules": rules.capture(), "playing": playing, "in_hand": in_hand,
		"tray": _tray.duplicate(), "racked": _racked, "wins": wins, "losses": losses,
		"house_breaks": _house_breaks, "found": _found,
	}


func restore(state: Dictionary) -> void:
	sim.restore(state.balls)
	rules.restore(state.rules)
	playing = state.playing
	in_hand = state.in_hand
	_tray.assign((state.tray as Array).map(func(id: float) -> int: return int(id)))
	_racked = state.racked
	wins = int(state.wins)
	losses = int(state.losses)
	_house_breaks = state.house_breaks
	_found = state.found
	_show_balls()


## Starts a game. `kind` is one of PoolRules' three.
func start(kind: String) -> void:
	rules = PoolRules.new()
	rules.game = kind
	rules.turn = 1 if _house_breaks and kind != PoolRules.PRACTICE else 0
	if kind != PoolRules.PRACTICE:
		_house_breaks = not _house_breaks
	playing = true
	_found = false
	in_hand = true
	_tray.clear()
	PoolRack.fill(sim, kind, _dice.randi())
	_racked = false
	_show_balls()
	_lift_triangle()
	sound("bowling_rack", _triangle.position)
	if rules.turn == 1:
		Captions.say(self, "The house breaks.")
	elif kind != PoolRules.PRACTICE:
		Captions.say(self, "You break.")
	_next_turn()


func _leave_unfinished() -> void:
	PoolRack.leave(sim)
	rules = PoolRules.new()
	rules.is_break = false
	rules.groups = [0, 1]
	playing = true
	_found = true
	in_hand = false
	_racked = false
	_tray = [3, 11, 7, 14, 1, 9, 5, 12, 2, 15, 6, 10, 4, 13]


# Coming and going

func _sit_down() -> void:
	set_process(true)
	var from := player_place()
	_watch_from(Vector3(from.x, 0, from.z), true)
	if phase in [Phase.IDLE, Phase.MENU]:
		_offer()


func _walk_away() -> void:
	Captions.offer(self, [])
	_hide_marks()
	if phase in [Phase.MENU, Phase.PLACE, Phase.AIM, Phase.PULL]:
		phase = Phase.IDLE
		_show_balls()


func _offer() -> void:
	phase = Phase.MENU
	_rest_cue(0)
	var answers: Array[String] = []
	_menu.clear()
	if playing:
		answers.append("Finish this game" if _found else "Go on with this game")
		_menu.append(_next_turn)
	answers.append_array(["Eight-ball against the house", "Nine-ball against the house", "Practice"])
	for kind: String in [PoolRules.EIGHT, PoolRules.NINE, PoolRules.PRACTICE]:
		_menu.append(start.bind(kind))
	Captions.offer(self, answers)
	desk.say_hint("[1]-[%d]  Choose     [Esc]  Leave the table" % answers.size())


func _next_turn() -> void:
	Captions.offer(self, [])
	_clock = 0.0
	if rules.turn == 1:
		_begin_thinking()
		return
	_rest_cue(1)
	if not desk.in_use():
		phase = Phase.IDLE
	elif in_hand:
		phase = Phase.PLACE
		desk.say_hint(HINT_PLACE)
		disarm()
	else:
		_line_up()


func _aim_hint() -> String:
	return rules.duty(sim.left()) + "     " + HINT_AIM


func _line_up() -> void:
	phase = Phase.AIM
	_tip = Vector2.ZERO
	_power = 0.0
	disarm()
	desk.say_hint(_aim_hint())
	# Start facing something the player may shoot at.
	var cue := sim.ball(0).at
	var nearest := INF
	for id: int in rules.targets(sim.left()):
		var way := sim.ball(id).at - cue
		if way.length() < nearest and sim.is_clear(cue, sim.ball(id).at, [0, id]):
			nearest = way.length()
			_aim = atan2(-way.z, way.x)


func _on_pressed(event: InputEvent) -> void:
	match phase:
		Phase.MENU:
			var pick := Captions.picked(event)
			if pick >= 0 and pick < _menu.size():
				_menu[pick].call()
		Phase.PLACE:
			var motion := event as InputEventMouseMotion
			if motion != null:
				_move_cue_ball(motion.relative * 0.0011 * Settings.mouse_sensitivity)
		Phase.AIM:
			var turned := TableGame.steady(event)
			if Input.is_action_pressed(&"extra"):
				_tip = (_tip + Vector2(turned.x, -turned.y) * 3.0).limit_length(TableSim.MAX_TIP)
			else:
				_aim = wrapf(_aim - turned.x, -PI, PI)
				_height = clampf(_height + turned.y * 0.6 + TableGame.wheel(event) * 0.08, 0.0, 1.0)
		Phase.PULL:
			if event.is_action_pressed(&"extra"): # Thought better of it.
				phase = Phase.AIM
				desk.say_hint(_aim_hint())
				_power = 0.0
				disarm()


# Every frame while something goes on

func _process(delta: float) -> void:
	_clock += delta
	match phase:
		Phase.IDLE, Phase.MENU:
			if not desk.in_use():
				set_process(false)
		Phase.PLACE:
			_place(delta)
		Phase.AIM, Phase.PULL:
			_take_aim(delta)
		Phase.STROKE:
			_stroke()
		Phase.ROLL:
			sim.advance(minf(delta, 0.05))
			_listen()
			_turn_balls(minf(delta, 0.05))
			_ease_cue_away(delta)
			if not sim.is_moving():
				_judge()
		Phase.THINK:
			_think()
		Phase.WALK_UP:
			_walk_up()
		Phase.STEADY:
			_steady_up()
		Phase.PAUSE:
			_ease_cue_away(delta)
			if _clock > 0.9:
				_after_shot()
	move_camera(delta)


func _place(delta: float) -> void:
	_move_cue_ball(desk.stick() * 0.5 * delta)
	var at := sim.ball(0).at
	look_from(at + Vector3(-0.95, BED + 0.72, 0), at + Vector3(0.25, BED, 0), 6.0)
	if is_firing() and sim.is_free(at, [0]):
		in_hand = false
		sound("bowling_ball_click", _on_table(at), -20.0, 0.8)
		_show_balls()
		_line_up()
	else:
		var lift := 0.0 if sim.is_free(at, [0]) else RADIUS
		_balls[0].position = _on_table(at) + Vector3.UP * (0.006 + lift)


## The camera looks along +x, so moving the mouse up moves the ball that way.
func _move_cue_ball(by: Vector2) -> void:
	var room := TableSim.HALF - Vector2.ONE * (RADIUS + 0.002)
	var at := sim.ball(0).at + Vector3(-by.y, 0, by.x)
	var far := PoolRack.HEAD.x if rules.is_break else room.x
	sim.put(0, Vector3(clampf(at.x, -room.x, far), 0, clampf(at.z, -room.y, room.y)))


func _take_aim(delta: float) -> void:
	var stick := desk.stick()
	_height = clampf(_height - stick.y * 0.7 * delta, 0.0, 1.0)
	_aim = wrapf(_aim - stick.x * 0.05 * delta, -PI, PI)
	if phase == Phase.AIM and is_firing():
		phase = Phase.PULL
		_clock = 0.0
		desk.say_hint("Let go to shoot     [Q]  Start over")
	if phase == Phase.PULL:
		_power = clampf(_clock / FULL_PULL, 0.0, 1.0)
		if not is_firing():
			if _power < 0.03:
				phase = Phase.AIM
				_power = 0.0
				desk.say_hint(_aim_hint())
			else:
				_shoot(lerpf(0.35, HARDEST, pow(_power, 1.7)))
				return
	var way := _way()
	var cue := sim.ball(0).at
	_hold_cue(0, cue, way, _tip, 0.012 + PULL_BACK * _power)
	_show_marks(cue, way)
	var closer := 0.72 if Input.is_action_pressed(&"extra") else 1.0
	var back := lerpf(0.5, 1.0, _height) * closer
	var eye := _on_table(cue) - way * back + Vector3.UP * lerpf(0.15, 0.72, _height) * closer
	look_from(eye, _on_table(cue) + way * lerpf(0.42, 0.55, _height) - Vector3.UP * 0.01, 14.0)


func _way() -> Vector3:
	return Vector3(cos(_aim), 0, -sin(_aim))


func _shoot(speed: float) -> void:
	_speed = speed
	_hide_marks()
	desk.say_hint("")
	_start_stroke()


func _start_stroke() -> void:
	phase = Phase.STROKE
	_clock = 0.0


func _stroke() -> void:
	var pulled := 0.012 + PULL_BACK * _power
	var seconds := clampf(pulled * 1.6 / _speed, 0.03, 0.22)
	var along := clampf(_clock / seconds, 0.0, 1.0)
	_hold_cue(rules.turn, sim.ball(0).at, _way(), _tip, lerpf(pulled, 0.0, along * along))
	if along < 1.0:
		return
	_before = sim.left()
	_first = -1
	_potted = []
	_scratched = false
	_shot_from = capture()
	sim.take_events()
	sim.strike(0, _way(), _speed, _tip)
	phase = Phase.ROLL
	_clock = 0.0
	if desk.in_use() and rules.turn == 0:
		_watch_from(-_way())


## From just outside the table, on the side that `from` points to.
func _watch_from(from: Vector3, at_once := false) -> void:
	var out := Vector2(from.x / 1.4, from.z / 0.8).normalized()
	if out == Vector2.ZERO:
		out = Vector2(0, 1)
	var eye := Vector3(out.x * 2.0, BED + 0.72, out.y * 1.6)
	look_from(eye, Vector3(out.x * 0.25, BED - 0.05, out.y * 0.12), 1.8, at_once)


## Turns what happened on the table into sounds and into what the rules need.
func _listen() -> void:
	var clicks := 0
	for event: TableSim.Event in sim.take_events():
		var at := _on_table(event.at)
		match event.kind:
			TableSim.STRIKE:
				knock("bowling_cue_strike", at, event.force, 6.0, -2.0)
			TableSim.HIT:
				if _first < 0 and 0 in [event.ball, event.other]:
					_first = event.other if event.ball == 0 else event.ball
				clicks += 1
				if clicks <= 4:
					knock("bowling_ball_click", at, event.force, 5.0)
			TableSim.CUSHION:
				knock("bowling_cushion", at, event.force, 5.0, -3.0)
			TableSim.DROP:
				sound("bowling_pocket", at, -4.0)
				if event.ball == 0:
					_scratched = true
				else:
					_potted.append(event.ball)
			TableSim.LANDED:
				_send_to_tray(event.ball)


func _send_to_tray(id: int) -> void:
	_balls[id].hide()
	sound("bowling_ball_return", Vector3(0, 0.6, 0.4), -8.0)
	if id == 0:
		return
	_tray.append(id)
	var spot := _tray_spot(_tray.size() - 1)
	var ball := _balls[id]
	var tween := create_tween()
	tween.tween_interval(1.2)
	tween.tween_callback(func() -> void:
		ball.position = Vector3(-TRAY.x, spot.y, spot.z)
		ball.show())
	var far := -TRAY.x - spot.x
	var from := ball.basis
	tween.tween_method(func(gone: float) -> void:
		ball.position.x = -TRAY.x - gone
		ball.basis = Basis(Vector3.BACK, gone / RADIUS) * from, 0.0, far, 0.35 + far * 0.7)
	tween.tween_callback(func() -> void: sound("bowling_ball_click", spot, -16.0))


func _tray_spot(place: int) -> Vector3:
	return TRAY + Vector3(place * RADIUS * 2.02, RADIUS, 0)


func _turn_balls(delta: float) -> void:
	for ball: TableSim.Ball in sim.balls:
		if ball.state == TableSim.GONE:
			continue
		var shown := _balls[ball.id]
		shown.position = _on_table(ball.at)
		var turning := ball.spin.length()
		if turning > 0.01:
			shown.basis = (Basis(ball.spin / turning, turning * delta) * shown.basis).orthonormalized()


# After a shot

func _judge() -> void:
	phase = Phase.PAUSE
	_clock = 0.0
	var by := rules.turn
	var outcome := rules.judge(_before, _first, _potted, _scratched)
	if outcome.respot >= 0:
		_tray.erase(outcome.respot)
		sim.put(outcome.respot, PoolRack.free_spot(sim, PoolRack.FOOT, outcome.respot))
	if _scratched:
		sim.put(0, PoolRack.free_spot(sim, PoolRack.HEAD, 0))
	in_hand = outcome.foul and (rules.game != PoolRules.PRACTICE or _scratched)
	_show_balls()
	if rules.winner >= 0:
		_end_game(outcome.text)
	elif not outcome.text.is_empty():
		Captions.say(self, outcome.text)
	elif by != rules.turn:
		Captions.say(self, "Your shot." if rules.turn == 0 else "The house's shot.", 1.6)
	if sim.left().is_empty():
		playing = false


func _end_game(text: String) -> void:
	if _found and rules.winner == 1:
		# Set up again for another try.
		_leave_unfinished()
		sound("bowling_ball_return", Vector3(0, 0.6, 0.4), -8.0)
		_show_balls()
		Captions.say(self, text + " You can try the shot again. Aim lower on the cue ball.", 5.0)
		return
	playing = false
	if rules.winner == 0:
		wins += 1
		fact("bowling.pool_won")
	else:
		losses += 1
	var score := "You %d, the house %d." % [wins, losses]
	text = ("%s You win. " if rules.winner == 0 else "%s The house wins. ") % text + score
	_found = false
	Captions.say(self, text, 5.0)
	ScoreBeads.count_near(self, rules.winner)


func _after_shot() -> void:
	if not playing:
		_rest_cue(1)
		if desk.in_use():
			_offer()
		else:
			phase = Phase.IDLE
		return
	_next_turn()


# The house

func _begin_thinking() -> void:
	phase = Phase.THINK
	_rest_cue(0)
	desk.say_hint("")
	_tip = Vector2.ZERO
	_plan = null
	_trial = null
	_tried = 0
	if rules.is_break:
		var plan := PoolHouse.Shot.new()
		plan.place = PoolRack.HEAD + Vector3(0, 0, _dice.randf_range(-0.2, 0.2))
		plan.direction = PoolRack.FOOT - plan.place
		plan.speed = 8.6
		_plans = [plan]
		_plan = plan
	else:
		_plans = PoolHouse.shots(sim, rules.targets(sim.left()), in_hand)


## Plays the best few shots in its head, a little each frame.
func _think() -> void:
	if _plan == null:
		var shot := _plans[_tried]
		if _trial == null:
			_trial = sim.clone()
			if shot.place != Vector3.INF:
				_trial.put(0, shot.place)
			_trial.strike(0, shot.direction, shot.speed, shot.tip)
		_trial.advance(STEP_AHEAD)
		if _trial.is_moving():
			return
		if _goes_well(shot):
			_plan = shot
		else:
			_trial = null
			_tried += 1
			if _tried >= mini(_plans.size(), TRIALS):
				_plan = _plans[0]
	if _clock < 1.0:
		return
	PoolHouse.fumble(_plan, _dice, UNSTEADY if not rules.is_break else 0.004)
	_aim = atan2(-_plan.direction.z, _plan.direction.x)
	_tip = _plan.tip
	_speed = _plan.speed
	_power = clampf(sqrt(_speed / HARDEST), 0.25, 1.0)
	_slide_from = sim.ball(0).at
	if in_hand and _plan.place != Vector3.INF:
		sim.put(0, _plan.place)
	in_hand = false
	phase = Phase.WALK_UP
	_clock = 0.0
	if _dice.randf() < 0.45 or rules.is_break:
		sound("bowling_chalk", _cues[1].position, -6.0)
		_clock = -0.7


func _goes_well(shot: PoolHouse.Shot) -> bool:
	var first := -1
	for event: TableSim.Event in _trial.take_events():
		if event.kind == TableSim.HIT:
			first = event.other if event.ball == 0 else event.ball
			break
	return first in rules.targets(sim.left()) and _trial.is_up(0) and (first == 8 or _trial.is_up(8) or rules.game == PoolRules.NINE) \
			and (shot.difficulty >= 10.0 or not _trial.is_up(shot.target))


## The cue leaves the rail and comes round, and the cue ball slides to where it
## is wanted. Nobody is holding either.
func _walk_up() -> void:
	var along := smoothstep(0.0, 1.0, clampf(_clock / 1.3, 0.0, 1.0))
	if _clock <= 0.0:
		_cues[1].rotation.z = _rests[1].basis.get_euler().z + sin(_clock * 40.0) * 0.01
		return
	var ball := sim.ball(0).at
	_balls[0].position = _on_table(_slide_from.lerp(ball, along))
	var goal := _cue_place(ball, _way(), _tip, 0.02)
	var there := _rests[1].interpolate_with(goal, along)
	there.origin += Vector3.UP * sin(along * PI) * 0.45
	_cues[1].transform = there
	if along >= 1.0:
		phase = Phase.STEADY
		_clock = 0.0


## Two practice strokes and a third that means it.
func _steady_up() -> void:
	var back := (0.5 - 0.5 * cos(_clock * TAU / 0.75)) * 0.09
	if _clock > 1.5:
		back = PULL_BACK * _power * smoothstep(1.5, 2.1, _clock)
	_hold_cue(1, sim.ball(0).at, _way(), _tip, 0.012 + back)
	if _clock > 2.2:
		_start_stroke()


# Showing things

func _on_table(at: Vector3) -> Vector3:
	return at + Vector3.UP * (BED + RADIUS)


func _show_balls() -> void:
	for id: int in _balls:
		var ball := sim.ball(id)
		var slot := _tray.find(id)
		_balls[id].visible = slot >= 0 or (ball != null and ball.state == TableSim.ON_TABLE)
		if slot >= 0:
			_balls[id].position = _tray_spot(slot)
		elif _balls[id].visible:
			_balls[id].position = _on_table(ball.at)
	_triangle.visible = _racked


func _lift_triangle() -> void:
	_triangle.show()
	var from := Vector3(PoolRack.FOOT.x + RACK_MIDDLE, BED, 0)
	_triangle.position = from
	var tween := create_tween()
	tween.tween_property(_triangle, "position", from + Vector3(0.05, 0.16, 0), 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_triangle, "position", Vector3(1.05, 0.5, 0), 0.6).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_triangle.hide)


## A cue with its tip `gap` behind the ball, raised enough to clear the rail.
func _cue_place(ball: Vector3, way: Vector3, tip: Vector2, gap: float) -> Transform3D:
	var right := way.cross(Vector3.UP)
	var rail := INF
	for axis: int in [0, 2]:
		var edge: float = TableSim.HALF.x if axis == 0 else TableSim.HALF.y
		if absf(way[axis]) > 0.01:
			rail = minf(rail, (edge + signf(way[axis]) * ball[axis]) / absf(way[axis]))
	var lift := atan2(0.032 - tip.y * RADIUS, maxf(rail, 0.02)) if rail < PoolKit.CUE_LENGTH else 0.0
	# A ball close behind is in the way as well.
	var behind := sim.look_along(ball, -way, [0])
	if behind.ball >= 0 and behind.distance < 0.6:
		lift = maxf(lift, atan2(0.055, behind.distance + 0.02))
	var pitched := way.rotated(right, -clampf(lift, 0.035, 0.6))
	var face := sqrt(1.0 - minf(tip.length_squared(), 0.9)) * RADIUS
	var spot := _on_table(ball) + right * tip.x * RADIUS + Vector3.UP * tip.y * RADIUS - way * face
	return Transform3D(Basis.looking_at(pitched, Vector3.UP), spot - pitched * gap)


func _hold_cue(which: int, ball: Vector3, way: Vector3, tip: Vector2, gap: float) -> void:
	_cues[which].transform = _cue_place(ball, way, tip, gap)


func _rest_cue(which: int) -> void:
	if _cues[which].transform.is_equal_approx(_rests[which]):
		return
	var tween := create_tween()
	tween.tween_property(_cues[which], "transform", _rests[which], 0.5).set_trans(Tween.TRANS_SINE)


## Lifts the cue out of the way of the rolling balls.
func _ease_cue_away(delta: float) -> void:
	if _clock > 0.35:
		var by := 1 if desk.player == null or rules.turn == 1 else 0
		for i: int in 2:
			if i == by or not _cues[i].transform.is_equal_approx(_rests[i]):
				_cues[i].transform = _cues[i].transform.interpolate_with(_rests[i], 1.0 - exp(-5.0 * delta))


func _show_marks(cue: Vector3, way: Vector3) -> void:
	var seen := sim.look_along(cue, way, [0])
	var length := minf(seen.distance, LINE)
	var ground := Vector3.UP * (BED + 0.0015)
	_line.visible = length > RADIUS
	_line.transform = Transform3D(Basis.looking_at(way, Vector3.UP).scaled_local(Vector3(1, 1, maxf(length - RADIUS, 0.001))),
			cue + ground + way * (length + RADIUS) / 2.0)
	var hits: bool = seen.ball >= 0 and seen.distance < LINE
	_ring.visible = hits
	_onward.visible = hits
	if hits:
		var ghost := cue + way * float(seen.distance)
		_ring.position = ghost + ground
		var on := (sim.ball(seen.ball).at - ghost).normalized()
		_onward.transform = Transform3D(Basis.looking_at(on, Vector3.UP).scaled_local(Vector3(1, 1, 0.13 * maxf(on.dot(way), 0.1))),
				sim.ball(seen.ball).at + ground + on * (RADIUS + 0.065 * maxf(on.dot(way), 0.1)))
	_tip_mark.visible = _tip != Vector2.ZERO or Input.is_action_pressed(&"extra")
	var face := sqrt(1.0 - _tip.length_squared()) * RADIUS
	_tip_mark.position = _on_table(cue) + way.cross(Vector3.UP) * _tip.x * RADIUS + Vector3.UP * _tip.y * RADIUS - way * face


func _hide_marks() -> void:
	for mark: Node3D in [_line, _ring, _onward, _tip_mark]:
		mark.hide()


func _make_marks() -> void:
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color("f4ead2", 0.5)
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var stroke := BoxMesh.new()
	stroke.size = Vector3(0.0028, 0.0004, 1.0)
	stroke.material = pale
	_line = part(stroke, Vector3.ZERO)
	_onward = part(stroke, Vector3.ZERO)
	var hoop := TorusMesh.new()
	hoop.outer_radius = RADIUS
	hoop.inner_radius = RADIUS - 0.0024
	hoop.rings = 40
	hoop.ring_segments = 4
	hoop.material = pale
	_ring = part(hoop, Vector3.ZERO)
	_ring.scale.y = 0.2
	var dot := SphereMesh.new()
	dot.radius = 0.0034
	dot.height = 0.0068
	dot.material = Blocks.material("#2f86b8 r0.9 g0.6")
	_tip_mark = part(dot, Vector3.ZERO)
	for mark: MeshInstance3D in [_line, _ring, _onward, _tip_mark]:
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hide_marks()


## Both cues lean on the table's back corner, where nobody has to walk.
func _make_cues() -> void:
	for i: int in 2:
		var cue := PoolKit.cue()
		add_child(cue)
		_cues.append(cue)
		var foot := Vector3(-1.05 + i * 0.16, 0.004, -1.06 - i * 0.03)
		var rail := Vector3(-0.95 + i * 0.2, 0.862, -0.79)
		var up := (rail - foot).normalized()
		_rests.append(Transform3D(Basis.looking_at(up, Vector3.RIGHT), foot + up * PoolKit.CUE_LENGTH))
		cue.transform = _rests[i]
