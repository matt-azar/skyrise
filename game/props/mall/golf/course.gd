extends Prop
## Crater Nine: nine holes of golf on the moon, in the dark. It stands at the
## middle of the floor, so its numbers are plan coordinates.
##
## Lanes (lane.gd) do the rolling. This draws them, holds the camera behind the
## ball, keeps the card and looks after hole nine.

signal scored
signal swallowed

const Lane := preload("res://game/props/mall/golf/lane.gd")
const Greens := preload("res://game/props/mall/golf/greens.gd")
const Painter := preload("res://game/props/mall/golf/painter.gd")
const GolfScenery := preload("res://game/props/mall/golf/scenery.gd")
const FOLDER := "res://game/props/mall/golf/"
const GROUP := &"mall_golf"
const INSIDE := Rect2(-19.55, -14.7, 9.1, 29.3) # Where the camera may go.
const FULL := 1.15 # Seconds of holding for the hardest putt.
const MOST := 10 # Strokes that fit in a box on the card.
const HINT := "[Mouse] or [A] [D]  Aim   [W] [S]  Tilt   Hold [Space]  Putt   [Esc]  Step away"
const BALLS: Array[Array] = [["Green", "#8dff4a"], ["Pink", "#ff4fa8"], ["Blue", "#35f0e4"], ["Orange", "#ff9a2e"], ["White", "#f4f6ff"]]
## The best rounds. Nobody remembers the first one being put up.
const CREWS: Array[Array] = [["IVY", 8], ["GLENN W.", 19], ["COMET", 21], ["R. AND R.", 22], ["PETE", 26], ["MARIE", 25], ["KEV", 31]]
## Balls that were here before yours: x, z.
const OLD_STARS: Array[Vector2] = [Vector2(-13.2, -8.1), Vector2(-13.9, -8.9), Vector2(-14.9, -9.3), Vector2(-16.0, -9.2), Vector2(-16.9, -8.6), Vector2(-17.5, -7.7), Vector2(-17.6, -6.6), Vector2(-17.2, -5.6)]

enum Doing { NOTHING, AIMING, CHARGING, ROLLING, SUNK, GONE }

var lanes: Array[RefCounted] = []
## Strokes on each hole, or 0 where nobody has played.
var card: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0]
## Your finished rounds, best first.
var rounds: Array[int] = []
## Colors of the balls hole nine has kept.
var stars: Array[String] = []
var color := 0
var hole := -1
var strokes := 0
var doing := Doing.NOTHING
var playing: PropStation
var aim := 0.0
var power := 0.0

var _tilt := 0.25
var _handles: Array[Interactable] = []
var _ball: MeshInstance3D
var _ball_light: MeshInstance3D
var _arrow: MeshInstance3D
var _arrow_paint: ShaderMaterial
var _club: Node3D
var _blades: Node3D
var _moon: Node3D
var _rocket: Node3D
var _flame: Node3D
var _bridge: Node3D
var _mouse := false
var _wait := 0.0
var _eye := Transform3D.IDENTITY
var _look := Vector3.ZERO
var _roar: AudioStreamPlayer3D
var _swirl: AudioStreamPlayer3D
var _rolling: AudioStreamPlayer3D
var _pad: AudioStreamPlayer3D
var _was_up := false
var _sky_stars: Array[MeshInstance3D] = []


## The course a prop is on, or null.
static func of(from: Node) -> Node:
	return from.get_tree().get_first_node_in_group(GROUP)


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	for data: Dictionary in Building.read_json("res://data/mall_golf.json").holes:
		lanes.append(Lane.new(data))
	set_process(false) # Until everything is here.
	set_physics_process(false)
	await _paint_course()
	_paint_walls()
	await FloorManager.breathe(self)
	_make_moving()
	await FloorManager.breathe(self)
	_make_ball()
	playing = station_at(Vector3(lanes[0].tee.x, 0.3, lanes[0].tee.y))
	for i: int in lanes.size():
		var tee: Vector2 = lanes[i].tee
		var number := i
		_handles.append(handle("", Vector3(0.5, 0.32, 0.5), Vector3(tee.x, 0.2, tee.y), func(player: Player) -> void: play_hole(number, player)))
		_label_sign(i)
	_pad = loop("loop_mall_golf_space", Vector3(-15, 3, 0), -17.0, 30.0)
	_pad.unit_size = 12.0
	_pad.play()
	_name_handles()
	var old := Painter.new()
	for at: Vector2 in OLD_STARS:
		old.ball(Vector3.ONE * 0.068, Vector3(at.x, 3.69, at.y), "#ff8fd0", 1.3, 10)
	part(old.commit(Painter.material("paint", " always")), Vector3.ZERO)
	Painter.set_power(1.0)
	set_process(true)
	set_physics_process(true)


func capture() -> Variant:
	return {"card": card, "rounds": rounds, "stars": stars, "color": color, "hole": hole, "strokes": strokes,
			"at": [lanes[hole].at.x, lanes[hole].at.y] if hole >= 0 else []}


func restore(state: Variant) -> void:
	card.assign((state.card as Array).map(func(n: Variant) -> int: return int(n)))
	rounds.assign((state.rounds as Array).map(func(n: Variant) -> int: return int(n)))
	stars.assign(state.stars)
	color = int(state.color)
	strokes = int(state.strokes)
	hole = int(state.hole)
	if hole >= 0:
		var where := Vector2(state.at[0], state.at[1])
		lanes[hole].place(where if lanes[hole]._allowed(where) else lanes[hole].tee)
	_name_handles()
	_hang_stars()
	_show_ball()
	scored.emit()


# Playing.

## Steps up to a hole, or to the ball if it is out on that hole.
func play_hole(number: int, player: Player) -> void:
	if playing.in_use() or doing == Doing.GONE:
		return
	if not Hands.has(self, "golf_putter"):
		Captions.say(self, "You need a putter. They are at the counter.")
		return
	if hole != number:
		if not 0 in card:
			card.fill(0)
			Captions.say(self, "A new card.")
		hole = number
		strokes = 0
		lanes[hole].place(lanes[hole].tee)
	var lane := lanes[hole]
	if doing != Doing.ROLLING:
		doing = Doing.AIMING
		_aim_ball(lane)
	_mouse = false
	power = 0.0
	_show_ball()
	_place_eye(true)
	playing.position = _spot(lane.at) + Vector3.UP * 0.2
	playing.use(player)
	_say_stroke()
	_name_handles()
	if strokes == 0:
		Captions.say(self, "%d. %s. Par %d. %s" % [hole + 1, lane.data.name, int(lane.data.par), lane.data.tip])


## The keys, and the stroke that comes next.
func _say_stroke() -> void:
	playing.say_hint("Stroke %d, par %d   %s" % [strokes + 1, int(lanes[hole].data.par), HINT])


## Points from the ball at the cup, or along the lane from the tee.
func _aim_ball(lane: RefCounted) -> void:
	var way := Vector2(lane.data.aim[0], lane.data.aim[1])
	if lane.at.distance_to(lane.tee) > 0.3:
		way = lane.cup - lane.at
	aim = way.angle()


## Hits the ball. `way` is an angle on the plan, `hard` from 0 to 1.
func putt(way: float, hard: float) -> void:
	if hole < 0 or doing == Doing.ROLLING:
		return
	aim = way
	strokes += 1
	lanes[hole].putt(Vector2.from_angle(way), hard)
	doing = Doing.ROLLING
	sound("mall_golf_putt", _spot(lanes[hole].at), linear_to_db(0.25 + hard * 0.6), randf_range(0.96, 1.05))
	_rolling.play()


func total() -> int:
	var sum := 0
	for number: int in card:
		sum += number
	return sum


func par() -> int:
	var sum := 0
	for lane: RefCounted in lanes:
		sum += int(lane.data.par)
	return sum


func new_card() -> void:
	card.fill(0)
	hole = -1
	strokes = 0
	doing = Doing.NOTHING
	_show_ball()
	_name_handles()
	scored.emit()


## How fast something on the course goes: 1 is as built.
func set_rate(number: int, rate: float) -> void:
	lanes[number].rate = rate


func set_color(which: int) -> void:
	color = which
	var tint := StandardMaterial3D.new()
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.albedo_color = Color(String(BALLS[which][1]))
	_ball.material_override = tint
	(_ball_light.material_override as StandardMaterial3D).albedo_color = Color(String(BALLS[which][1])) * 0.8


## Names and scores for the board, best first.
func board() -> Array[Array]:
	var result: Array[Array] = CREWS.duplicate()
	for score: int in rounds.slice(0, 3):
		result.append(["YOU", score])
	result.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return result


## The card as lines of type.
func card_text() -> String:
	var lines := PackedStringArray(["CRATER NINE", "", "#  HOLE            PAR  YOU"])
	for i: int in lanes.size():
		lines.append("%d  %s %d   %s" % [i + 1, String(lanes[i].data.name).rpad(17), int(lanes[i].data.par), str(card[i]).lpad(2) if card[i] > 0 else " -"])
	lines.append("-".repeat(26))
	lines.append("=  TOTAL            %d   %s" % [par(), str(total()).lpad(2) if total() > 0 else " -"])
	return "\n".join(lines)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion and doing in [Doing.AIMING, Doing.CHARGING]:
		var motion := (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		aim += motion.x * (0.25 if doing == Doing.CHARGING else 0.7)
		_tilt = clampf(_tilt + motion.y * 0.4, 0.0, 1.0)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_mouse = event.is_pressed()


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var from := to_local(player.global_position)
	var near := absf(from.y) < 3.0 and from.x < -6.0
	if near != _pad.playing:
		_pad.playing = near
	if not near and doing != Doing.ROLLING:
		return
	for i: int in [2, 5, 6, 7]:
		if i != hole or doing != Doing.ROLLING:
			lanes[i].advance(delta)
	if doing == Doing.ROLLING:
		_roll(delta)


func _roll(delta: float) -> void:
	var lane := lanes[hole]
	lane.advance(delta)
	var at := _spot(lane.at)
	if not lane.hits.is_empty():
		var loud := linear_to_db(clampf(lane.hardest / 3.0, 0.08, 1.0))
		sound({"post": "mall_golf_star", "land": "mall_golf_land"}.get(lane.hits[0], "mall_golf_bank"), at, loud, randf_range(0.95, 1.08))
	_rolling.position = at
	_rolling.volume_db = linear_to_db(clampf(lane.speed.length() / 4.0, 0.001, 1.0)) - 8.0
	if hole == 8 and lane.at.distance_to(lane.cup) < 1.9:
		if not _swirl.playing:
			_swirl.play()
		_swirl.pitch_scale = lerpf(1.7, 0.7, lane.at.distance_to(lane.cup) / 1.9)
	match lane.state:
		Lane.Now.STILL:
			_rolling.stop()
			_swirl.stop()
			if strokes >= MOST:
				Captions.say(self, "Ten strokes is the limit for a hole.")
				_score(MOST)
			else:
				doing = Doing.AIMING if playing.in_use() else Doing.NOTHING
				if lane.at.distance_to(lane.tee) > 0.3:
					_aim_ball(lane)
				if playing.in_use():
					_say_stroke()
		Lane.Now.WET:
			_rolling.stop()
			sound("mall_golf_splash", at, -4.0)
			strokes += 1
			Captions.say(self, "In the water. One extra stroke.")
			lane.place(lane.last_putt())
			doing = Doing.AIMING if playing.in_use() else Doing.NOTHING
			_aim_ball(lane)
			if playing.in_use():
				_say_stroke()
		Lane.Now.SUNK:
			_rolling.stop()
			_swirl.stop()
			_sink(lane)
	_name_handles()


func _sink(lane: RefCounted) -> void:
	var at := _spot(lane.cup)
	doing = Doing.SUNK
	_wait = 1.9
	var drop := create_tween()
	drop.tween_property(_ball, "position", at + Vector3.DOWN * 0.08, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_ball_light.hide()
	if hole == 8:
		_score(strokes)
		_swallow()
		return
	sound("mall_golf_cup", at, -2.0)
	_score(strokes)


func _score(count: int) -> void:
	var lane := lanes[hole]
	var over := count - int(lane.data.par)
	card[hole] = mini(count, MOST)
	var says := "Hole in one."
	if count > 1:
		says = {-2: "Two under par.", -1: "One under par.", 0: "Par.", 1: "One over par."}.get(over, "%d over par." % over)
	if not 0 in card:
		var sum := total()
		rounds.append(sum)
		rounds.sort()
		says += "  Round complete: %d, against a par of %d." % [sum, par()]
		fact("golf_round")
	if hole != 8:
		Captions.say(self, "Hole %d in %d. %s" % [hole + 1, count, says] if count > 1 else says, 4.0)
		doing = Doing.SUNK
		_wait = 1.9
	fact("golf_hole_%d" % (hole + 1))
	scored.emit()


## Hole nine keeps the ball. The course goes dark, and then the ball is a star.
func _swallow() -> void:
	doing = Doing.GONE
	var kept := String(BALLS[color][1])
	sound("mall_golf_swallow", _spot(lanes[8].cup), 2.0)
	stars.append(kept)
	var dim := create_tween()
	dim.tween_method(Painter.set_power, 1.0, 0.0, 2.6).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(3.4, false).timeout
	_ball.hide()
	var star := _star(_star_spot(stars.size() - 1), kept)
	var home := star.position
	star.position = _spot(lanes[8].cup) + Vector3.UP * 0.1
	star.scale = Vector3.ONE * 1.6
	sound("mall_golf_rise", star.position, 0.0)
	var rise := create_tween().set_parallel()
	rise.tween_property(star, "position:y", home.y, 5.0).set_trans(Tween.TRANS_SINE)
	rise.tween_property(star, "position:x", home.x, 5.6).set_trans(Tween.TRANS_CUBIC)
	rise.tween_property(star, "position:z", home.z, 5.6).set_trans(Tween.TRANS_CUBIC)
	rise.tween_property(star, "scale", Vector3.ONE, 5.6)
	_look = star.position
	rise.tween_method(func(_part: float) -> void: _look = star.position, 0.0, 1.0, 5.6)
	await get_tree().create_timer(6.6, false).timeout
	if not 0 in card:
		Captions.say(self, "Round complete: %d, against a par of %d." % [total(), par()], 5.0)
	await get_tree().create_timer(2.2, false).timeout
	sound("mall_golf_lights", Vector3(-15, 2.5, -6), -2.0)
	create_tween().tween_method(Painter.set_power, 0.0, 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	hole = -1
	strokes = 0
	doing = Doing.NOTHING
	playing.leave()
	_show_ball()
	_name_handles()
	swallowed.emit()


func _process(delta: float) -> void:
	_move_things()
	_show_play(delta)
	if doing == Doing.SUNK:
		_wait -= delta
		if _wait <= 0.0:
			hole = -1
			strokes = 0
			doing = Doing.NOTHING
			playing.leave()
			_show_ball()
			_name_handles()
	if not playing.in_use():
		if doing in [Doing.AIMING, Doing.CHARGING]:
			doing = Doing.NOTHING
			_name_handles()
		return
	if doing in [Doing.AIMING, Doing.CHARGING]:
		var stick := playing.stick()
		aim += stick.x * delta * (0.25 if doing == Doing.CHARGING else 0.8)
		_tilt = clampf(_tilt + stick.y * -delta * 0.8, 0.0, 1.0)
		var held := playing.is_held() or _mouse
		if doing == Doing.AIMING and held:
			doing = Doing.CHARGING
			power = 0.0
			_wait = 0.0
		elif doing == Doing.CHARGING and held:
			_wait += delta
			power = pingpong(_wait / FULL, 1.0) # Too hard, and it starts coming back.
		elif doing == Doing.CHARGING:
			putt(aim, power)
	_place_eye(false, delta)


# Seeing.

## The station is started by the handles, so it can't be pointed at itself.
func station_at(at: Vector3) -> PropStation:
	var made := PropStation.new()
	made.name = "Station"
	made.prompt = "Putt"
	made.hint = HINT
	made.field_of_view = 62.0
	made.pressed.connect(_on_pressed)
	made.position = at
	made.collision_layer = 0
	add_child(made)
	made.view = Marker3D.new()
	made.add_child(made.view)
	return made


func _spot(p: Vector2) -> Vector3:
	return Vector3(p.x, (lanes[hole].ground(p) if hole >= 0 else Lane.BASE) + Lane.RADIUS, p.y)


func _place_eye(now: bool, delta := 0.0) -> void:
	var lane := lanes[hole]
	var way := Vector2.from_angle(aim)
	var at := Vector3(lane.at.x, lane.height + Lane.RADIUS, lane.at.y)
	var back := lerpf(1.45, 0.9, _tilt)
	var up := lerpf(0.55, 2.1, _tilt)
	var ahead := lerpf(1.3, 0.75, _tilt)
	var smooth := 14.0
	if doing in [Doing.ROLLING, Doing.SUNK]:
		up += 0.35
		ahead = 0.5
		smooth = 5.0
	if hole == 8 and doing == Doing.ROLLING and lane.at.distance_to(lane.cup) < 1.95: # Watch it go round.
		at = _spot(lane.cup)
		way = Vector2(-0.4, -0.9).normalized()
		back = 2.3
		up = 1.75
		ahead = 0.0
		smooth = 2.0
	var eye := at + Vector3(-way.x * back, up, -way.y * back)
	eye.x = clampf(eye.x, INSIDE.position.x, INSIDE.end.x)
	eye.z = clampf(eye.z, INSIDE.position.y, INSIDE.end.y)
	var look := at + Vector3(way.x * ahead, 0, way.y * ahead)
	if doing == Doing.GONE:
		eye = _eye.origin
		look = _look
		smooth = 1.6
	else:
		_look = look
	var goal := Transform3D(Basis.looking_at(look - eye), eye)
	if now:
		_eye = goal
	else:
		var part := 1.0 - exp(-smooth * delta)
		_eye = Transform3D(_eye.basis.slerp(goal.basis, part), _eye.origin.lerp(eye, part))
	playing.aim(global_transform * _eye)


func _show_ball() -> void:
	var out := hole >= 0
	_ball.visible = out
	_ball_light.visible = out
	set_color(color)


func _show_play(_delta: float) -> void:
	var aiming := doing in [Doing.AIMING, Doing.CHARGING] and playing.in_use()
	_arrow.visible = aiming
	_club.visible = aiming
	if hole < 0:
		return
	var lane := lanes[hole]
	if doing in [Doing.NOTHING, Doing.AIMING, Doing.CHARGING, Doing.ROLLING]:
		var at := Vector3(lane.at.x, lane.height + Lane.RADIUS, lane.at.y)
		var moved := at - _ball.position
		if moved.length() > 0.0005 and moved.length() < 0.5:
			_ball.basis = Basis(Vector3.UP.cross(moved).normalized() if Vector3.UP.cross(moved).length() > 0.0001 else Vector3.RIGHT, moved.length() / Lane.RADIUS) * _ball.basis.orthonormalized()
		_ball.position = at
		# Laid along the slope, so that a steep green does not cut through it.
		var east: float = lane.ground(lane.at + Vector2(0.03, 0)) - lane.ground(lane.at - Vector2(0.03, 0))
		var south: float = lane.ground(lane.at + Vector2(0, 0.03)) - lane.ground(lane.at - Vector2(0, 0.03))
		var up := Vector3(-east / 0.06, 1, -south / 0.06).limit_length(4.0).normalized()
		var lies := Basis(Quaternion(Vector3.UP, up))
		_ball_light.transform = Transform3D(lies, Vector3(at.x, lane.ground(lane.at), at.z) + up * 0.008)
	if aiming:
		var turn := Basis(Vector3.UP, -aim - PI / 2.0)
		_arrow.transform = Transform3D(turn, _ball.position + Vector3.DOWN * 0.012)
		_arrow_paint.set_shader_parameter(&"power_shown", power if doing == Doing.CHARGING else 0.0)
		_club.transform = Transform3D(turn, _ball.position + turn * Vector3(0, -0.018, 0.055 + 0.32 * (power if doing == Doing.CHARGING else 0.12)))


func _name_handles() -> void:
	for i: int in _handles.size():
		var here := i == hole
		var at: Vector2 = lanes[i].at if here else lanes[i].tee
		_handles[i].position = Vector3(at.x, 0.2, at.y)
		_handles[i].enabled = not (here and doing in [Doing.ROLLING, Doing.SUNK, Doing.GONE])
		_handles[i].prompt = "Putt (stroke %d)" % (strokes + 1) if here and strokes > 0 else "Play hole %d" % (i + 1)


# Things that move.

func _move_things() -> void:
	_blades.rotation.x = -lanes[2].clock * float(lanes[2].data.mill.speed)
	var moon: Dictionary = lanes[5].data.moon
	_moon.rotation.z = asin(sin(lanes[5].clock * TAU / float(moon.every)) * float(moon.reach) / 2.17)
	var up: float = lanes[7].rocket_height(lanes[7].clock)
	_rocket.position.y = 0.09 + up
	_flame.visible = up > 0.01
	_flame.scale = Vector3(1, clampf(up * 1.6, 0.3, 1.0) * randf_range(0.8, 1.15), 1)
	if (up > 0.01) != _was_up:
		_was_up = up > 0.01
		if _was_up:
			_roar.play()
		else:
			_roar.stop()
	_bridge.rotation.x = -lanes[6].bridge_angle()


func _make_moving() -> void:
	var paint := Painter.material("paint")
	var p := Painter.new()
	for i: int in 4: # The first blade points down at zero.
		var turn := Vector3(-90.0 * i, 0, 0)
		var spin := Basis.from_euler(turn * PI / 180.0)
		p.rounded(Vector3(0.03, 1.2, 0.05), 0.01, spin * Vector3(0, -0.62, 0), "#e8ecff", 0.9, turn)
		for j: int in 4:
			p.box(Vector3(0.012, 0.2, 0.17), spin * Vector3(0.0, -0.4 - j * 0.225, 0.0), ["#1c2c8a", "#2438b0"][j % 2], 1.0, turn)
			p.box(Vector3(0.016, 0.008, 0.17), spin * Vector3(0.0, -0.4 - j * 0.225, 0.0), "#7ab8ff", 1.0, turn)
	p.ball(Vector3.ONE * 0.16, Vector3.ZERO, "#ff4fa8", 1.0, 14)
	_blades = pivot(Vector3(-15.74, 1.45, 11.5))
	part(p.commit(paint), Vector3.ZERO, _blades)
	# The moon hangs from its gantry.
	_moon = pivot(Vector3(-18.77, 2.56, -1.9))
	p = Painter.new()
	p.rod(0.014, 1.95, Vector3(0, -1.0, 0), "#dfe4ff", 0.8, Vector3.ZERO, 6)
	part(p.commit(paint), Vector3.ZERO, _moon)
	var face := StandardMaterial3D.new()
	face.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	face.albedo_texture = load("res://art/textures/museum_moon/color.jpg")
	face.albedo_color = Color(1.25, 1.2, 1.0)
	var globe := SphereMesh.new()
	globe.radius = 0.21
	globe.height = 0.42
	globe.material = face
	part(globe, Vector3(0, -2.2, 0), _moon)
	_rocket = pivot(Vector3(-14.3, 0.09, -2.8))
	p = Painter.new()
	p.lathe([Vector2(0.0, 0.16), Vector2(0.11, 0.16), Vector2(0.165, 0.45), Vector2(0.17, 0.9)], Vector3.ZERO, "#f0f2ff", 0.85, 20)
	p.lathe([Vector2(0.171, 0.9), Vector2(0.16, 1.08)], Vector3.ZERO, "#ff4fa8", 1.0, 20)
	p.lathe([Vector2(0.16, 1.08), Vector2(0.11, 1.32), Vector2(0.04, 1.5), Vector2(0.0, 1.56)], Vector3.ZERO, "#f0f2ff", 0.85, 20)
	p.lathe([Vector2(0.05, 0.17), Vector2(0.1, 0.06), Vector2(0.09, 0.06), Vector2(0.04, 0.17)], Vector3.ZERO, "#8a90c8", 0.8, 14)
	for i: int in 3:
		var turn := Basis(Vector3.UP, TAU * i / 3.0)
		p.prism(PackedVector2Array([Vector2(0.1, 0.16), Vector2(0.2, 0.0), Vector2(0.205, 0.22), Vector2(0.155, 0.5)]), 0.025, Vector3.ZERO, "#ff4fa8", 1.0, Vector3(0, 120.0 * i + 30.0, 0))
		p.rod(0.055, 0.02, turn * Vector3(0, 0.78, 0.163), "#35f0e4", 1.0, Vector3(90, 120.0 * i, 0), 14)
	part(p.commit(paint), Vector3.ZERO, _rocket)
	p = Painter.new()
	p.lathe([Vector2(0.0, -0.55), Vector2(0.05, -0.3), Vector2(0.08, 0.0)], Vector3.ZERO, "#ffb52e", 1.4, 10)
	p.lathe([Vector2(0.0, -0.3), Vector2(0.03, -0.15), Vector2(0.085, 0.01)], Vector3.ZERO, "#ffffff", 1.4, 10)
	_flame = pivot(Vector3(0, 0.07, 0), _rocket)
	part(p.commit(paint), Vector3.ZERO, _flame)
	var bridge: Dictionary = lanes[6].data.bridge
	_bridge = pivot(Vector3(bridge.x, Lane.BASE, bridge.from))
	p = Painter.new()
	var long: float = bridge.to - bridge.from
	for i: int in 8:
		p.box(Vector3(bridge.wide, 0.024, long / 8.0 - 0.012), Vector3(0, -0.013, long * (i + 0.5) / 8.0), "#8a4a20" if i % 2 == 0 else "#a65c28", 0.9)
	for side: float in [-1.0, 1.0]:
		p.box(Vector3(0.02, 0.03, long), Vector3(side * float(bridge.wide) / 2.0, -0.008, long / 2.0), "#ffe45e", 1.0)
	part(p.commit(paint), Vector3.ZERO, _bridge)
	var pool := PlaneMesh.new()
	pool.size = Vector2(1.3, long)
	pool.subdivide_width = 1
	pool.material = Painter.material("water")
	part(pool, Vector3(bridge.x, Lane.BASE - 0.03, bridge.from + long / 2.0))
	_roar = loop("loop_mall_golf_rocket", Vector3(-14.3, 0.6, -2.8), -12.0, 14.0)


func _make_ball() -> void:
	var skin := SphereMesh.new()
	skin.radius = Lane.RADIUS
	skin.height = Lane.RADIUS * 2.0
	skin.radial_segments = 24
	skin.rings = 12
	_ball = part(skin, Vector3.ZERO)
	_ball.visibility_range_end = 0.0
	var spill := PlaneMesh.new()
	spill.size = Vector2.ONE * 0.4
	_ball_light = part(spill, Vector3.ZERO)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(0.5, 0.0)
	glow.albedo_texture = fade
	_ball_light.material_override = glow
	_arrow_paint = ShaderMaterial.new()
	_arrow_paint.shader = load(FOLDER + "arrow.gdshader")
	var strip := PlaneMesh.new()
	strip.size = Vector2(0.11, 1.5)
	strip.center_offset = Vector3(0, 0, -0.83)
	strip.material = _arrow_paint
	_arrow = part(strip, Vector3.ZERO)
	_club = pivot(Vector3.ZERO)
	var p := Painter.new()
	club(p)
	part(p.commit(Painter.material("paint")), Vector3.ZERO, _club)
	_rolling = loop("loop_mall_golf_roll", Vector3.ZERO, -10.0, 9.0)
	_swirl = loop("loop_mall_golf_swirl", Vector3(-15.9, 0.3, -11.9), -6.0, 16.0)
	_ball.hide()
	_ball_light.hide()
	_arrow.hide()
	_club.hide()


## A putter with its head on the ground, facing -Z.
static func club(p: RefCounted) -> void:
	p.rounded(Vector3(0.12, 0.026, 0.026), 0.008, Vector3(0.0, 0.016, 0.0), "#ff4fa8", 1.0)
	p.tube([Vector3(0.045, 0.025, 0.0), Vector3(0.05, 0.1, 0.01), Vector3(0.1, 0.62, 0.12)] as Array[Vector3], 0.006, "#dfe4ff", 0.8, 8)
	p.tube([Vector3(0.1, 0.62, 0.12), Vector3(0.124, 0.86, 0.175)] as Array[Vector3], 0.012, "#35f0e4", 0.9, 10)


# Paint.

func _paint_course() -> void:
	var greens := Greens.new()
	for lane: RefCounted in lanes:
		greens.add(lane)
		await FloorManager.breathe(self)
	part(greens.felt.commit(Painter.material("green")), Vector3.ZERO).name = "Greens"
	part(greens.spill.commit(Painter.material("halo")), Vector3.ZERO).name = "Spill"
	await GolfScenery.paint(greens.curbs, lanes, self)
	part(greens.curbs.commit(Painter.material("paint")), Vector3.ZERO).name = "Scenery"


func _paint_walls() -> void:
	var sky := Painter.material("sky")
	_hang(Vector3(-19.68, 3.735, 14.7), Vector3(0, 0, -29.5), Vector3(9.4, 0, 0), sky, Vector2(-14.7, 0))
	var west := Painter.material("mural", "0")
	var from := Vector3(-19.675, 0, 14.7)
	for piece: Rect2 in [Rect2(0, 0, 21.8, 3.74), Rect2(24.0, 0, 5.5, 3.74), Rect2(21.8, 0, 2.2, 0.6), Rect2(21.8, 2.8, 2.2, 0.94)]: # Around the round window.
		_hang(from + Vector3(0, piece.position.y, -piece.position.x), Vector3(0, 0, -piece.size.x), Vector3.UP * piece.size.y, west, Vector2(piece.position.x - 14.7, piece.position.y))
	_hang(Vector3(-19.7, 0, -14.83), Vector3(9.4, 0, 0), Vector3.UP * 3.74, Painter.material("mural", "1"), Vector2(-19.7, 0))
	_hang(Vector3(-10.92, 0, 14.71), Vector3(-8.8, 0, 0), Vector3.UP * 3.74, Painter.material("mural", "2"), Vector2(-19.7, 0))
	# The backs of the shop windows, and of the counter.
	_hang(Vector3(-10.915, 0, 7.2), Vector3(0, 0, 7.5), Vector3.UP * 3.74, west, Vector2(-14.7, 0))
	_hang(Vector3(-10.915, 0, -4.23), Vector3(0, 0, 3.26), Vector3.UP * 3.74, west, Vector2(3.4, 0))
	_hang(Vector3(-10.3, 0, 0.665), Vector3(-3.05, 0, 0), Vector3.UP * 3.1, west, Vector2(-5.6, 0))
	for scene: int in 3:
		Painter.material("mural", str(scene)).set_shader_parameter(&"scene", scene)


func _hang(corner: Vector3, along: Vector3, up: Vector3, paint: Material, from: Vector2) -> void:
	part(Painter.sheet(corner, along, up, paint, from), Vector3.ZERO)


func _label_sign(number: int) -> void:
	var lane := lanes[number]
	var at := GolfScenery.sign_spot(lane)
	var way := Vector2(lane.data.aim[0], lane.data.aim[1])
	var side := pivot(Vector3(at.x, 1.28, at.y) - Vector3(way.x, 0, way.y) * 0.024)
	side.rotation.y = atan2(-way.x, -way.y)
	var tint := Color(String(lane.data.color))
	for word: Array in [[str(number + 1), 0.19, Vector3(-0.165, 0.0, 0), "round", tint], [String(lane.data.name).replace(" ", "\n") if String(lane.data.name).length() > 9 else lane.data.name, 0.055, Vector3(0.065, 0.045, 0), "round", Color.WHITE], ["PAR %d" % int(lane.data.par), 0.045, Vector3(0.065, -0.1, 0), "bold", tint]]:
		var label := words(word[0], word[1], word[2], word[4], word[3], side)
		label.visibility_range_end = 11.0
		label.double_sided = false
		label.line_spacing = -8.0


# The ceiling.

func _star_spot(which: int) -> Vector2:
	var along := which * 2.399 + 0.7
	return Vector2(-16.0, -4.6) + Vector2(cos(along), sin(along) * 1.3) * sqrt(which + 0.5) * 0.62


func _star(at: Vector2, tint: String) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.034
	mesh.height = 0.068
	mesh.radial_segments = 12
	mesh.rings = 6
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(tint) * 1.3
	mesh.material = paint
	var star := part(mesh, Vector3(at.x, 3.69, at.y))
	star.visibility_range_end = 0.0
	_sky_stars.append(star)
	return star


func _hang_stars() -> void:
	for star: MeshInstance3D in _sky_stars:
		star.queue_free()
	_sky_stars.clear()
	for i: int in range(maxi(0, stars.size() - 40), stars.size()):
		_star(_star_spot(i), stars[i])
