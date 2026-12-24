extends Prop
## Pocket billiards for one. Every ball counts a point, a scratch takes one
## away, and the last ball stays for the next rack. The table, the lamp's cord
## and the score are remembered, so a game can be left for years.

const GROUP := &"penthouse_billiards"
const BOARD := &"penthouse_scoreboard"
const BALL_SHADER: Shader = preload("res://game/props/penthouse/billiard_ball.gdshader")
const CLOTH := 0.79 # The height of the cloth.
const CUE := 1.45
const FULL_PULL := 1.25 # Seconds of holding for the hardest shot.
const TIPS: Array[String] = ["low, to draw back", "a little low", "center", "a little high", "high, to follow"]
const PAINTS: Array[String] = ["dcd4bc", "d9a21c", "1d3f8c", "b3261c", "4b2a6b", "cf5f1d", "17603c", "6e1d22", "101012"]

enum Doing { AIMING, PULLING, STRIKING, WATCHING }

var rules := PenthouseBilliards.new()
var score := 0
var run := 0
var best := 0
## Ivy's best run. Beat it, leave, and come back: it is one more than yours.
var ivys := 14
var doing := Doing.AIMING
## The way the cue points, in radians from the table's long axis.
var bearing := 0.0

var _station: PropStation
var _balls: Array[MeshInstance3D] = []
var _cue: Node3D
var _resting: Node3D
var _guide: Array[MeshInstance3D] = []
var _ghost: MeshInstance3D
var _tip := 0
var _power := 0.0
var _slide := 0.0 # How far the cue is drawn back.
var _height := 0.38 # Of the eyes, from 0 to 1.
var _from_top := false
var _turning := 0.0
var _mouse_held := false
var _asked_to_rack := 0
var _tray: Array[int] = [] # Potted balls in the order they fell.
var _watch := Vector3.ZERO
var _fell := 0 # How many balls this shot has potted.
var _eyes := Transform3D.IDENTITY


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_make_balls()
	_make_cue()
	_make_guide()
	_leave_unfinished()
	_station = station("Play billiards", "", Vector3(2.96, 0.34, 1.7), Vector3(0, 0.76, 0), Vector3(-1.9, 1.5, 0), Vector3(0, CLOTH, 0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	handle("Rack the balls", Vector3(0.36, 0.1, 0.12), Vector3(-0.62, 0.62, 0.8), func(_player: Player) -> void: _rack(true))
	set_process(false)
	FloorManager.when_complete(_tell)


func capture() -> Variant:
	var balls := []
	for ball: int in 16:
		if rules.on[ball] == 1:
			balls.append([ball, snappedf(rules.at[ball].x, 0.0001), snappedf(rules.at[ball].y, 0.0001)])
	return {"balls": balls, "tray": _tray, "score": score, "run": run, "best": best, "ivys": ivys}


func restore(state: Variant) -> void:
	_lay_out((state as Dictionary).balls)
	_tray.assign((state.tray as Array).map(func(ball: Variant) -> int: return int(ball)))
	score = int(state.score)
	run = int(state.run)
	best = int(state.best)
	ivys = int(state.ivys)
	if best >= ivys:
		ivys = best + 1
	_show_balls(0.0)
	FloorManager.when_complete(_tell)


## The game somebody walked away from.
func _leave_unfinished() -> void:
	_lay_out([[0, -0.52, 0.17], [2, 0.93, -0.41], [5, 0.31, 0.36], [6, 0.74, 0.08], [8, 1.02, 0.33],
			[11, -0.86, -0.38], [12, 0.12, -0.22], [13, 0.63, 0.02], [15, -0.2, 0.5]])
	_tray.assign([7, 1, 14, 3, 9, 10, 4])
	score = 7
	run = 3
	best = 9
	_show_balls(0.0)


func _lay_out(balls: Array) -> void:
	for ball: int in 16:
		rules.on[ball] = 0
		rules.going[ball] = Vector2.ZERO
		rules.spin[ball] = Vector3.ZERO
	for ball: Array in balls:
		rules.on[int(ball[0])] = 1
		rules.at[int(ball[0])] = Vector2(ball[1], ball[2])
	if rules.on[0] == 0: # Left while it was in a pocket.
		rules.put_cue_ball_back()


func _make_balls() -> void:
	var sheet := SubViewport.new()
	sheet.size = Vector2i(512, 512)
	sheet.transparent_bg = true
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sheet)
	for number: int in range(1, 16):
		var label := Label.new()
		label.text = str(number)
		label.position = Vector2(number % 4, number / 4) * 128.0
		label.size = Vector2(128, 128)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Lettering.apply(label, "serif_bold", 84, Color.BLACK)
		sheet.add_child(label)
	var shape := Shapes.sphere(Vector3.ONE * PenthouseBilliards.RADIUS * 2.0, null, 20)
	for ball: int in 16:
		var paint := ShaderMaterial.new()
		paint.shader = BALL_SHADER
		paint.set_shader_parameter(&"numbers", sheet.get_texture())
		paint.set_shader_parameter(&"number", ball)
		paint.set_shader_parameter(&"paint", Color(PAINTS[ball if ball < 9 else ball - 8]))
		var node := part(shape, Vector3.ZERO)
		node.material_override = paint
		node.basis = Basis(Vector3(0.3, 1.0, 0.6 - ball * 0.13).normalized(), ball * 2.4)
		node.visibility_range_end = 28.0
		_balls.append(node)


func _make_cue() -> void:
	_cue = _cue_stick()
	_cue.hide()
	_resting = _cue_stick() # Left lying across the corner of the table.
	_resting.position = Vector3(-0.29, 0.843, 0.78)
	_resting.rotation = Vector3(-0.0055, -2.228, 0)


## A cue whose tip is at the origin and points toward -Z.
func _cue_stick() -> Node3D:
	var stick := pivot(Vector3.ZERO)
	var wood := pivot(Vector3(0, 0, CUE), stick)
	wood.rotation.x = -PI / 2.0
	lathe([Vector2(0, 0), Vector2(0.013, 0), Vector2(0.0145, 0.01), Vector2(0.0135, 0.42)], Vector3.ZERO, "pent_walnut", wood)
	lathe([Vector2(0.0137, 0.42), Vector2(0.0137, 0.436)], Vector3.ZERO, "pent_brass", wood)
	lathe([Vector2(0.0134, 0.436), Vector2(0.0066, CUE - 0.03)], Vector3.ZERO, "#b98d58 r0.35", wood)
	lathe([Vector2(0.0066, CUE - 0.03), Vector2(0.0063, CUE - 0.008)], Vector3.ZERO, "#e8e0cc r0.4", wood)
	lathe([Vector2(0.0063, CUE - 0.008), Vector2(0.0055, CUE - 0.001), Vector2(0, CUE)], Vector3.ZERO, "#31566e r0.95", wood)
	return stick


func _make_guide() -> void:
	for i: int in 3:
		var line := box(Vector3(1, 0.0006, 0.0022), Vector3.ZERO, "#efe6cc g0.35 a%s" % [0.5, 0.42, 0.3][i])
		line.hide()
		_guide.append(line)
	var ring: Array[Vector3] = []
	for i: int in 25:
		ring.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * PenthouseBilliards.RADIUS)
	_ghost = tube(ring, 0.0008, "#efe6cc g0.35 a0.5")
	_ghost.hide()


func _spot(at: Vector2, up := PenthouseBilliards.RADIUS) -> Vector3:
	return Vector3(at.x, CLOTH + up, at.y)


func _begin() -> void:
	_from_top = false
	_mouse_held = false
	_power = 0.0
	_slide = 0.0
	if doing != Doing.WATCHING:
		doing = Doing.AIMING
	_resting.hide()
	_eyes = _wanted_eyes()
	_station.aim(global_transform * _eyes)
	_describe()
	set_process(true)


func _end() -> void:
	_cue.hide()
	_resting.show()
	_show_guide(false)
	if doing == Doing.PULLING:
		doing = Doing.AIMING


func _describe() -> void:
	_station.say_hint("[A] [D]  Aim   [W] [S]  Strike %s   hold [Space]  Shoot   [Q]  %s   [R]  Rack   [Esc]  Leave" % [
			TIPS[_tip + 2], "Behind the cue" if _from_top else "From above"])


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		if doing == Doing.AIMING:
			bearing = wrapf(bearing + motion.x * 0.45, -PI, PI)
		_height = clampf(_height + motion.y * 0.8, 0.0, 1.0)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_mouse_held = event.is_pressed()
	elif event.is_action_pressed(&"extra"):
		_from_top = not _from_top
		_describe()
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		_tip = clampi(_tip + (1 if event.is_action_pressed(&"forward") else -1), -2, 2)
		_describe()
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_R:
		_rack()


## Racking ends the game on the table, so it takes two presses.
func _rack(sure := false) -> void:
	if doing == Doing.WATCHING or doing == Doing.STRIKING:
		return
	var now := Time.get_ticks_msec()
	if not sure and now - _asked_to_rack > 3000 and rules.left() < 15:
		_asked_to_rack = now
		Captions.say(self, "Press R again to clear the table and rack all fifteen.")
		return
	rules.rack()
	_tray.clear()
	score = 0
	run = 0
	bearing = 0.0
	sound("penthouse_rack", Vector3(0.7, CLOTH, 0), -8.0)
	_show_balls(0.0)
	_tell()


func _process(delta: float) -> void:
	if doing == Doing.WATCHING:
		_roll(delta)
	elif not _station.in_use() and doing == Doing.AIMING:
		set_process(false)
		return
	if not _station.in_use():
		return
	match doing:
		Doing.AIMING, Doing.PULLING:
			_aim(delta)
	_place_cue()
	_show_guide(doing == Doing.AIMING or doing == Doing.PULLING)
	_eyes = _eyes.interpolate_with(_wanted_eyes(), 1.0 - exp(-(14.0 if doing == Doing.AIMING else 4.0) * delta))
	_station.aim(global_transform * _eyes)


func _aim(delta: float) -> void:
	var held := _station.is_held() or _mouse_held
	if doing == Doing.AIMING:
		var stick := _station.stick().x
		# A tap nudges, holding sweeps.
		_turning = move_toward(_turning, 1.0, delta * 0.8) if stick != 0.0 else 0.0
		bearing = wrapf(bearing + stick * lerpf(0.06, 1.3, _turning * _turning) * delta, -PI, PI)
		if held:
			doing = Doing.PULLING
			_power = 0.0
	if doing == Doing.PULLING:
		_power = minf(_power + delta / FULL_PULL, 1.0)
		_slide = 0.03 + 0.27 * _power
		if not held:
			_shoot()
	elif doing == Doing.AIMING:
		_slide = lerpf(_slide, 0.012, 1.0 - exp(-10.0 * delta))


func _shoot() -> void:
	doing = Doing.STRIKING
	var speed := speed_of(_power)
	var tween := create_tween()
	tween.tween_property(self, "_slide", -0.01, clampf(_slide / speed * 1.5, 0.03, 0.18)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		rules.hits.clear()
		rules.potted.clear()
		rules.strike(Vector2.from_angle(bearing), speed, _tip / 2.0)
		doing = Doing.WATCHING
		_watch = _spot(rules.at[0]) + Vector3(cos(bearing), 0, sin(bearing)) * 0.8
		sound("penthouse_cue", _spot(rules.at[0]), lerpf(-20.0, -4.0, _power), randf_range(0.96, 1.04))
		fact("penthouse.billiards"))


## A soft touch at first, then quickly harder.
static func speed_of(power: float) -> float:
	return lerpf(0.35, PenthouseBilliards.MAX_SPEED, pow(power, 1.7))


func _roll(delta: float) -> void:
	rules.advance(delta)
	var loudest: Array = []
	for hit: Array in rules.hits:
		if loudest.is_empty() or float(hit[2]) > float(loudest[2]):
			loudest = hit
	if not loudest.is_empty():
		var hard := clampf(float(loudest[2]) / 5.0, 0.0, 1.0)
		sound("penthouse_ball" if loudest[0] == "ball" else "penthouse_cushion", _spot(loudest[1]),
				lerpf(-28.0, 0.0, sqrt(hard)), lerpf(0.9, 1.08, hard) * randf_range(0.98, 1.02))
	rules.hits.clear()
	for ball: int in rules.potted:
		sound("penthouse_pocket", _spot(rules.at[ball]), -6.0, randf_range(0.95, 1.05))
		if ball > 0:
			_tray.append(ball)
			score += 1
			run += 1
			best = maxi(best, run)
			_tell()
	var was_scratch := rules.on[0] == 0
	_fell += rules.potted.size() - rules.potted.count(0)
	rules.potted.clear()
	_show_balls(delta)
	if not rules.is_moving():
		_settle(was_scratch)


func _settle(scratch: bool) -> void:
	doing = Doing.AIMING
	var potted := _fell
	_fell = 0
	if scratch:
		rules.put_cue_ball_back()
		score = maxi(score - 1, 0)
		run = 0
		Captions.say(self, "Scratch. One off the score, and the cue ball back on its spot.")
	elif potted == 0:
		run = 0
	if rules.left() <= 1:
		var keep := rules.on.slice(1).find(1) + 1
		rules.rack(keep if keep > 0 else -1)
		_tray.clear()
		sound("penthouse_rack", Vector3(0.7, CLOTH, 0), -8.0)
		Captions.say(self, "Racked again. The run goes on." if run > 0 else "Racked again.")
	_show_balls(0.0)
	_tell()
	# Start by pointing at something worth hitting.
	if not scratch or potted > 0:
		bearing = _toward_nearest()
	if run > 0 and run == ivys + 1:
		Captions.say(self, "That beats Ivy's best run. It would be polite not to mention it.")


func _toward_nearest() -> float:
	var nearest := 9.0
	var way := bearing
	for ball: int in range(1, 16):
		if rules.on[ball] == 1 and rules.at[ball].distance_to(rules.at[0]) < nearest:
			nearest = rules.at[ball].distance_to(rules.at[0])
			way = (rules.at[ball] - rules.at[0]).angle()
	return way


func _show_balls(delta: float) -> void:
	for ball: int in 16:
		var node := _balls[ball]
		if rules.on[ball] == 1:
			node.position = _spot(rules.at[ball])
			var turn := rules.spin[ball]
			if delta > 0.0 and turn != Vector3.ZERO:
				node.basis = (Basis(turn.normalized(), turn.length() * delta) * node.basis).orthonormalized()
			node.show()
		else:
			var order := _tray.find(ball)
			node.visible = order >= 0
			node.position = Vector3(-0.32 + order * 0.0582, 0.597, 0.722)


func _place_cue() -> void:
	_cue.visible = doing != Doing.WATCHING
	if not _cue.visible:
		return
	var way := Vector3(cos(bearing), 0, sin(bearing))
	var tilt := 0.07
	# Higher when a ball or cushion is close behind.
	var behind := rules.at[0] - Vector2(way.x, way.z) * 0.2
	if absf(behind.x) > PenthouseBilliards.LONG or absf(behind.y) > PenthouseBilliards.WIDE:
		tilt = 0.16
	var along := (way * cos(tilt) - Vector3.UP * sin(tilt)).normalized()
	var touch := _spot(rules.at[0]) + Vector3.UP * _tip * 0.0062 - way * PenthouseBilliards.RADIUS
	_cue.transform = Transform3D(Basis.looking_at(along), touch - along * _slide)


func _show_guide(now: bool) -> void:
	_ghost.visible = now
	for line: MeshInstance3D in _guide:
		line.visible = now
	if not now:
		return
	var way := Vector2.from_angle(bearing)
	var seen := rules.foresee(way)
	var stop: Vector2 = seen[0]
	_ghost.position = _spot(stop, 0.0012)
	_lay_line(_guide[0], rules.at[0] + way * PenthouseBilliards.RADIUS, stop - way * PenthouseBilliards.RADIUS)
	if int(seen[1]) < 0:
		_guide[1].hide()
		_guide[2].hide()
		return
	var met := rules.at[int(seen[1])]
	var out := (met - stop).normalized()
	var straight := maxf(way.dot(out), 0.0)
	_lay_line(_guide[1], met + out * PenthouseBilliards.RADIUS, met + out * (0.05 + 0.3 * straight))
	var side := way - out * straight
	_guide[2].visible = side.length() > 0.05
	_lay_line(_guide[2], stop, stop + side * 0.3)


func _lay_line(line: MeshInstance3D, from: Vector2, to: Vector2) -> void:
	var along := to - from
	line.position = _spot((from + to) / 2.0, 0.001)
	line.basis = Basis(Vector3.UP, -along.angle()) * Basis.from_scale(Vector3(maxf(along.length(), 0.001), 1, 1))


func _wanted_eyes() -> Transform3D:
	if _from_top:
		return Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(0, 1.95, 0.02))
	var cue_ball := _spot(rules.at[0])
	var way := Vector3(cos(bearing), 0, sin(bearing))
	if doing == Doing.WATCHING:
		var center := Vector3(0, CLOTH, 0).lerp(_watch, 0.3)
		var from := _watch - way * 2.1
		from.y = CLOTH + 0.95
		return Transform3D(Basis.looking_at(center - from), from)
	var eye := cue_ball - way * lerpf(0.62, 0.8, _height) + Vector3.UP * lerpf(0.13, 0.75, _height)
	var focus := cue_ball + way * lerpf(0.9, 0.45, _height) + Vector3.UP * 0.02
	return Transform3D(Basis.looking_at(focus - eye), eye)


func _tell() -> void:
	if is_inside_tree():
		get_tree().call_group(BOARD, &"show_score", score, run, best, ivys)
