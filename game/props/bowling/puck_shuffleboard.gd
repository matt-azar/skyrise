class_name PuckShuffleboard
extends TableGame
## Table shuffleboard against the house. Four pucks each, slid from the -X end.
## Only the side with the farthest puck scores: one for each puck that lies past
## the other side's best, by the zone it stopped in.

enum Phase { IDLE, MENU, AIM, PULL, SLIDE, HOUSE, COUNT }

const TOP := 0.79
const RADIUS := TableSim.PUCK_RADIUS
const THREE := 2.0 # Where the zone worth three begins.
const TWO := 1.8
const GOAL := 15
const START := -1.86
const FULL_PULL := 2.2 # Seconds.
const PULL_BACK := 0.2
const LINE := Vector2(0.4, 1.5) # The aiming line with no pull and with a full one.
const YOURS := "#b3261e r0.3"
const THEIRS := "#2456a0 r0.3"
const HINT := "[A] [D]  Move     [Mouse]  Aim     Hold [Space] longer  Push harder"

var sim := TableSim.shuffleboard()
var phase := Phase.IDLE
var scores: Array[int] = [0, 0]
var wins := 0
var losses := 0

var _pucks: Dictionary[int, Node3D] = {} # 1 to 4 are the player's, 5 to 8 the house's.
var _cards: Array[Label3D] = []
var _line: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _dice := RandomNumberGenerator.new()
var _clock := 0.0
var _aim := 0.0
var _side := 0.0
var _power := 0.0
var _sent := 0
var _first := 0 # Who starts the round.
var _shot := Vector3.ZERO # The house's: speed, angle and place.


func _ready() -> void:
	remember()
	_dice.randomize()
	for id: int in range(1, 9):
		var puck := pivot(Vector3.ZERO)
		var paint := YOURS if id < 5 else THEIRS
		lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.029, 0.003), Vector2(0.029, 0.015), Vector2(0.025, 0.02), Vector2(0.021, 0.02), Vector2(0.021, 0.017), Vector2(0, 0.017)],
				Vector3.ZERO, "#c9ccce r0.22 m1", puck)
		cylinder(0.0195, 0.008, Vector3(0, 0.018, 0), paint, puck)
		cylinder(0.006, 0.003, Vector3(0, 0.0225, 0), "#efe2c6 r0.4", puck)
		_pucks[id] = puck
	for side: int in 2:
		_cards.append(words("0", 0.15, Vector3(2.292, 1.015, -0.13 + 0.26 * side), Color("26211c"), "bold"))
		_cards[side].rotation.y = -PI / 2.0
	_make_marks()
	_line = _make_line()
	_hiss = loop("loop_bowling_puck", Vector3.ZERO, -14.0, 9.0)
	open_desk("Play shuffleboard", Vector3(4.7, 0.3, 1.02), Vector3(0, 0.86, 0))
	desk.field_of_view = 52.0
	desk.began.connect(_sit_down)
	desk.finished.connect(_walk_away)
	desk.pressed.connect(_on_pressed)
	_line_up_pucks()
	set_process(false)


func capture() -> Dictionary:
	return {"scores": scores.duplicate(), "wins": wins, "losses": losses}


func restore(state: Dictionary) -> void:
	scores = [int(state.scores[0]), int(state.scores[1])]
	wins = int(state.wins)
	losses = int(state.losses)
	_show_scores()


## What a puck is worth where it lies: 0 if it fell or is short of the line.
static func worth(puck: TableSim.Ball) -> int:
	if puck == null or puck.state != TableSim.ON_TABLE or puck.at.x < 0.0:
		return 0
	if puck.at.x + RADIUS > TableSim.BOARD.x:
		return 4
	return 3 if puck.at.x - RADIUS >= THREE else 2 if puck.at.x - RADIUS >= TWO else 1


## Who scores at the end of a round, and how much: [side, points].
static func tally(from: TableSim) -> Array[int]:
	var best: Array[float] = [-1.0, -1.0]
	for puck: TableSim.Ball in from.balls:
		if worth(puck) > 0:
			var side := 0 if puck.id < 5 else 1
			best[side] = maxf(best[side], puck.at.x)
	if best[0] == best[1]:
		return [0, 0]
	var ahead := 0 if best[0] > best[1] else 1
	var points := 0
	for puck: TableSim.Ball in from.balls:
		if (0 if puck.id < 5 else 1) == ahead and puck.at.x > best[1 - ahead]:
			points += worth(puck)
	return [ahead, points]


func _sit_down() -> void:
	set_process(true)
	look_from(Vector3(-2.9, TOP + 0.62, 0.0), Vector3(-1.0, TOP - 0.05, 0), 3.0, true)
	phase = Phase.MENU
	var answers: Array[String] = ["New game to %d" % GOAL]
	if scores != ([0, 0] as Array[int]):
		answers.push_front("Go on: you %d, the house %d" % scores)
	Captions.offer(self, answers)
	desk.say_hint(("[1]-[2]" if answers.size() > 1 else "[1]") + "  Choose     [Esc]  Leave")


func _walk_away() -> void:
	Captions.offer(self, [])
	_line.hide()
	_hiss.stop()
	phase = Phase.IDLE
	_line_up_pucks()


func _on_pressed(event: InputEvent) -> void:
	if phase == Phase.MENU:
		var pick := Captions.picked(event)
		var going_on := scores != ([0, 0] as Array[int])
		if pick == 0 or (pick == 1 and going_on):
			if pick == 1 or not going_on:
				scores = [0, 0]
				_show_scores()
				Captions.say(self, "Only the side with the farthest puck scores. The deeper it lies, the more it is worth.", 6.0)
			_start_round()
	elif phase == Phase.AIM:
		_aim = clampf(_aim - TableGame.steady(event).x * 0.35, -0.14, 0.14)
	elif phase == Phase.PULL and event.is_action_pressed(&"extra"):
		_start_over()
		disarm()


## Puts the puck back where it was before the pull.
func _start_over() -> void:
	phase = Phase.AIM
	_power = 0.0
	desk.say_hint(_standing() + HINT)
	look_from(Vector3(START - 0.62, TOP + 0.42, 0), Vector3(START + 1.5, TOP, 0), 3.0)


func _start_round() -> void:
	Captions.offer(self, [])
	_sent = 0
	sim.clear()
	_line_up_pucks()
	_next()


func _next() -> void:
	_clock = 0.0
	_power = 0.0
	if _sent == 8:
		phase = Phase.COUNT
		_count()
		return
	var id := _puck()
	_side = 0.0 if id < 5 else _dice.randf_range(-0.2, 0.2)
	_pucks[id].position = Vector3(START, TOP, _side)
	sound("bowling_puck_hit", _pucks[id].position, -20.0, 0.8)
	look_from(Vector3(START - 0.62, TOP + 0.42, 0), Vector3(START + 1.5, TOP, 0), 3.0)
	if id < 5:
		phase = Phase.AIM
		disarm()
		desk.say_hint(_standing() + HINT)
	else:
		phase = Phase.HOUSE
		_shot = _choose()


## Who would score if the round ended now.
func _standing() -> String:
	var now := tally(sim)
	if now[1] == 0:
		return ""
	return ("You are ahead by %d.     " if now[0] == 0 else "The house is ahead by %d.     ") % now[1]


## Sides take turns, and whoever scored last goes first.
func _puck() -> int:
	var side := (_first + _sent) % 2
	return 1 + _sent / 2 + 4 * side


func _process(delta: float) -> void:
	_clock += delta
	match phase:
		Phase.IDLE:
			set_process(false)
		Phase.AIM, Phase.PULL:
			_take_aim(delta)
		Phase.HOUSE:
			var back := smoothstep(0.7, 1.5, _clock) * 0.14
			_pucks[_puck()].position = Vector3(START - back, TOP, lerpf(_side, _shot.z, smoothstep(0.0, 0.7, _clock)))
			if _clock > 1.6:
				_send(Vector3(START - back, 0, _shot.z), _shot.y, _shot.x)
		Phase.SLIDE:
			_slide(minf(delta, 0.05))
		Phase.COUNT:
			if _clock > 3.2:
				_after_count()
	move_camera(delta)


func _take_aim(delta: float) -> void:
	_side = clampf(_side + desk.stick().x * 0.3 * delta, -0.26, 0.26)
	if phase == Phase.AIM and is_firing():
		phase = Phase.PULL
		_clock = 0.0
		desk.say_hint("Let go to push     [Q]  Start over")
	if phase == Phase.PULL:
		_power = clampf(_clock / FULL_PULL, 0.0, 1.0)
		if not is_firing():
			if _power > 0.03:
				_send(Vector3(START - PULL_BACK * _power, 0, _side), _aim, push(_power))
				return
			_start_over()
	var at := Vector3(START - PULL_BACK * _power, TOP, _side)
	_pucks[_puck()].position = at
	if phase == Phase.PULL: # Back with the puck, or it leaves the view.
		look_from(Vector3(START - 0.62 - PULL_BACK * _power, TOP + 0.42, 0), Vector3(START + 1.5, TOP, 0), 8.0)
	var way := Vector3(cos(_aim), 0, -sin(_aim))
	_line.show()
	var long := lerpf(LINE.x, LINE.y, _power) # It grows with the pull.
	_line.transform = Transform3D(Basis.looking_at(way, Vector3.UP) * Basis.from_scale(Vector3(1, 1, long)), at + Vector3.UP * 0.0012 + way * (long / 2.0 + RADIUS))


## The middle of the pull changes the speed least, because that is where the
## shots worth making are.
static func push(power: float) -> float:
	var middle := power * 2.0 - 1.0
	return 1.62 + 0.4 * middle + 0.75 * pow(middle, 3.0)


func _send(from: Vector3, angle: float, speed: float) -> void:
	_line.hide()
	desk.say_hint("")
	sim.put(_puck(), from)
	sim.take_events()
	sim.strike(_puck(), Vector3(cos(angle), 0, -sin(angle)), speed)
	_hiss.play()
	phase = Phase.SLIDE


func _slide(delta: float) -> void:
	sim.advance(delta)
	var lead := 0.0
	for puck: TableSim.Ball in sim.balls:
		_pucks[puck.id].position = puck.at + Vector3.UP * TOP
		if puck.state != TableSim.ON_TABLE:
			_pucks[puck.id].position.y = maxf(TOP + puck.at.y, 0.718)
		_pucks[puck.id].rotation.y += puck.velocity.length() * delta * 1.7
		lead = maxf(lead, puck.velocity.length())
	for event: TableSim.Event in sim.take_events():
		match event.kind:
			TableSim.HIT:
				knock("bowling_puck_hit", event.at + Vector3.UP * TOP, event.force, 2.0)
			TableSim.DROP:
				sound("bowling_puck_fall", event.at + Vector3.UP * TOP, -4.0)
	var sent := sim.ball(_puck())
	_hiss.position = sent.at + Vector3.UP * TOP
	_hiss.volume_db = -14.0 + linear_to_db(clampf(lead / 1.4, 0.01, 1.0))
	_hiss.pitch_scale = lerpf(0.7, 1.15, clampf(lead / 2.0, 0.0, 1.0))
	var eye := clampf(sent.at.x - 0.75, START - 0.62, 1.05)
	look_from(Vector3(eye, TOP + 0.46, 0), Vector3(eye + 1.25, TOP - 0.02, 0), 3.5)
	if not sim.is_moving():
		_hiss.stop()
		if sent.state == TableSim.ON_TABLE and sent.at.x < 0.0:
			sent.state = TableSim.GONE # Short of the foul line.
			_pucks[sent.id].position = Vector3(sent.at.x, 0.718, 0.385)
			sound("bowling_puck_fall", _pucks[sent.id].position, -8.0)
			Captions.say(self, "Short of the line.", 1.6)
		elif worth(sent) == 4:
			Captions.say(self, "Hanging over the edge." if _puck() < 5 else "The house hangs one over the edge.", 2.0)
		_sent += 1
		_next()


## The house slides for the deep zones, or at the player's best puck.
func _choose() -> Vector3:
	var best: TableSim.Ball = null
	for id: int in range(1, 5):
		var puck := sim.ball(id)
		if worth(puck) > 0 and (best == null or puck.at.x > best.at.x):
			best = puck
	var from_x := START - 0.14
	var target := Vector3(_dice.randf_range(1.84, 2.1), 0, _dice.randf_range(-0.2, 0.2))
	var extra := 0.0
	if best != null and best.at.x > 1.5 and _dice.randf() < 0.65:
		target = best.at
		extra = 0.75
	var place := clampf(target.z + _dice.randf_range(-0.05, 0.05), -0.24, 0.24)
	var way := target - Vector3(from_x, 0, place)
	var speed := sqrt(2.0 * TableSim.PUCK_FRICTION * TableSim.GRAVITY * way.length()) + extra
	return Vector3(speed * (1.0 + _dice.randfn(0.0, 0.018)), atan2(-way.z, way.x) + _dice.randfn(0.0, 0.006), place)


func _count() -> void:
	look_from(Vector3(1.0, TOP + 0.62, 0), Vector3(2.15, TOP + 0.08, 0), 2.5)
	var result := tally(sim)
	if result[1] == 0:
		Captions.say(self, "Nobody scores.")
		return
	_first = result[0]
	scores[result[0]] += result[1]
	Captions.say(self, ("You score %d." if result[0] == 0 else "The house scores %d.") % result[1], 2.6)
	_show_scores()


func _after_count() -> void:
	if maxi(scores[0], scores[1]) < GOAL:
		_start_round()
		return
	if scores[0] > scores[1]:
		wins += 1
		fact("bowling.shuffleboard_won")
	else:
		losses += 1
	Captions.say(self, "%d to %d. %s Games: you %d, the house %d." % [
			scores[0], scores[1], "You win." if scores[0] > scores[1] else "The house wins.", wins, losses], 5.0)
	scores = [0, 0]
	desk.leave()


func _show_scores() -> void:
	for side: int in 2:
		if _cards[side].text != str(scores[side]):
			_cards[side].text = str(scores[side])
			if is_inside_tree() and desk != null and desk.in_use():
				sound("click", _cards[side].position, -6.0)


## Between games the pucks wait in two rows at the near end.
func _line_up_pucks() -> void:
	for id: int in _pucks:
		var place := (id - 1) % 4
		_pucks[id].position = Vector3(-2.09 + 0.066 * (place % 2), TOP, (-0.27 if id < 5 else 0.21) + 0.066 * (place / 2))
		_pucks[id].rotation.y = id * 1.3


func _make_marks() -> void:
	var ink := Color("3a1d10")
	var flat := Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0)
	for zone: Array in [["3", 2.075, 0.1], ["2", 1.9, 0.11], ["1", 1.55, 0.2]]:
		for z: float in ([-0.2, 0.0, 0.2] if zone[0] != "1" else [0.0]):
			words(zone[0], zone[2], Vector3(zone[1], TOP + 0.0008, z), ink, "bold").basis = flat
	words("Pin Pals", 0.12, Vector3(0.75, TOP + 0.0008, 0), Color("a8481c"), "script").basis = flat
	words("YOU", 0.032, Vector3(2.292, 1.128, -0.13), Color("b3261e"), "bold").rotation.y = -PI / 2.0
	words("HOUSE", 0.032, Vector3(2.292, 1.128, 0.13), Color("2456a0"), "bold").rotation.y = -PI / 2.0


func _make_line() -> MeshInstance3D:
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color("3a1d10", 0.75)
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var stroke := BoxMesh.new()
	stroke.size = Vector3(0.0045, 0.0004, 1.0)
	stroke.material = pale
	var line := part(stroke, Vector3.ZERO)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.hide()
	return line
