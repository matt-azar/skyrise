class_name CasinoPoolShuffle
extends Prop
## Deck shuffleboard against the house, four discs each. The player's end is +X and the
## triangle is at -X. A disc counts if its middle is in a space when everything has stopped.
## While a push builds, a lit strip runs up the edge of the court as far as the disc would slide.

const RADIUS := 0.085
const SLOW := 1.15 # Metres a second lost each second.
const START := 3.45
const GONE := -4.15
const HALF := 0.74
const STRIP := 0.84 # How far from the middle of the court the strip lies.
const BANDS: Array[Array] = [[-1.6, -2.2, 10], [-2.2, -2.8, 8], [-2.8, -3.4, 7], [-3.4, -3.95, -10]] # From, to, worth
const EACH := 4
const EYE := Vector3(4.75, 1.62, 0)
const WIDE := 62.0 # The view while aiming, and the closer one of the triangle for the push and the slide.
const CLOSE := 24.0
const RED := "#c8452f r0.3"
const NAVY := "#0f1830 r0.3"

var frame := 0 ## Discs played in this game, both sides.
var angle := 0.0
var power := 0.0
var wins := 0
var results: Array[int] = [0, 0]

var _station: PropStation
var _discs: Array[Dictionary] = [] # node, at, speed, side, out
var _aim: Node3D
var _meter: MeshInstance3D
var _last_push: MeshInstance3D ## Where the strip ended for the player's last push.
var _charging := false
var _charge_clock := 0.0
var _moving := false
var _house_waits := -1.0
var _over := false
var _closer := 0.0 ## 0 is the view for aiming, 1 the one of the triangle.


func _ready() -> void:
	_draw_court()
	_aim = pivot(Vector3(START, 0.012, 0))
	for i: int in 9:
		box(Vector3(0.09, 0.002, 0.012), Vector3(-0.3 - i * 0.19, 0, 0), "#ffd68a r0.4 g1.2", _aim)
	_meter = box(Vector3(1, 0.012, 0.05), Vector3.ZERO, "#ff8a3a r0.4 g1.6")
	_last_push = box(Vector3(0.04, 0.003, 0.2), Vector3.ZERO, "#ffd68a r0.4 g1.2")
	_last_push.hide()
	_aim.hide()
	_meter.hide()
	_station = station("Play shuffleboard", "", Vector3(0.7, 1.0, 1.2), Vector3(4.5, 0.55, 0), EYE, Vector3(0.6, 0.0, 0))
	_station.field_of_view = WIDE
	tube([Vector3(4.45, 0.95, 0.62), Vector3(4.0, 0.03, 0.62)] as Array[Vector3], 0.014, "#c79a52 r0.5") # The cue, on its rest
	tube([Vector3(4.02, 0.03, 0.54), Vector3(3.95, 0.02, 0.56), Vector3(3.95, 0.02, 0.68), Vector3(4.02, 0.03, 0.7)] as Array[Vector3], 0.012, "chrome")
	box(Vector3(0.04, 0.9, 0.04), Vector3(4.47, 0.45, 0.62), "pent_brass")
	for side: int in 2:
		for i: int in EACH:
			var node := lathe([Vector2(RADIUS * 0.94, 0), Vector2(RADIUS, 0.006), Vector2(RADIUS, 0.02), Vector2(RADIUS * 0.9, 0.026), Vector2(0, 0.026)] as Array[Vector2], Vector3.ZERO, RED if side == 0 else NAVY)
			_discs.append({"node": node, "at": Vector2.ZERO, "speed": Vector2.ZERO, "side": side, "state": 0}) # 0 waiting, 1 in play, 2 out
			cylinder(RADIUS * 0.5, 0.002, Vector3(0, 0.0265, 0), "#ecdcb6 r0.5", node)
	_home()
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void:
		_charging = false
		_aim.hide()
		_meter.hide()
		_last_push.hide())
	_station.pressed.connect(_on_pressed)
	remember()
	set_process(false)
	CasinoPoolWet.only_near(self, 12.0)


func _draw_court() -> void:
	var line := "#ecdcb6 r0.5"
	var tip := BANDS[0][0] as float
	var base := BANDS[3][0] as float
	for side: float in [-1.0, 1.0]:
		var stroke := box(Vector3(Vector2(base - tip, 0.68).length(), 0.002, 0.03), Vector3((tip + base) / 2.0, 0.006, side * 0.34), line)
		stroke.rotation.y = side * atan2(0.68, tip - base)
	for i: int in 4:
		var x := BANDS[i][0] as float
		if i > 0:
			box(Vector3(0.03, 0.002, 2.0 * _half_at(x)), Vector3(x, 0.006, 0), line)
	for z: float in [-0.68, 0.68]:
		box(Vector3(0.55, 0.002, 0.03), Vector3(-3.675, 0.006, z), line)
	box(Vector3(0.03, 0.002, 1.36), Vector3(-3.95, 0.006, 0), line)
	box(Vector3(0.03, 0.002, 1.46), Vector3(2.8, 0.006, 0), line)
	for band: Array in BANDS:
		var tag := words("10\nOFF" if band[2] < 0 else str(band[2]), 0.17 if band[2] < 0 else 0.28, Vector3((float(band[0]) + float(band[1])) / 2.0 - (0.04 if band[2] == 10 else 0.0), 0.0075, 0), Color("ecdcb6"), "sign")
		tag.basis = Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0)
		tag.shaded = true


static func _half_at(x: float) -> float:
	return clampf((-1.6 - x) / 1.8, 0.0, 1.0) * 0.68


static func worth(at: Vector2) -> int:
	for band: Array in BANDS:
		if at.x <= float(band[0]) and at.x > float(band[1]) and absf(at.y) < _half_at(at.x):
			return band[2]
	return 0


## Every disc back to the player's end: reds near, blacks far.
func _home() -> void:
	for i: int in _discs.size():
		var disc := _discs[i]
		disc.state = 0
		disc.speed = Vector2.ZERO
		disc.at = Vector2(3.05 + (i % EACH) * 0.22, (0.6 if disc.side == 0 else -0.6))
		_put(disc)
	frame = 0
	_over = false
	_house_waits = -1.0


func _put(disc: Dictionary) -> void:
	var at: Vector2 = disc.at
	(disc.node as Node3D).position = Vector3(at.x, 0.007 if disc.state != 2 else 0.002, at.y)


func _begin() -> void:
	if _over:
		_home()
	_ready_disc()
	set_process(true)


## Sets up whoever's turn it is.
func _ready_disc() -> void:
	if frame >= EACH * 2:
		_score()
		return
	var disc := _discs[(frame % 2) * EACH + frame / 2]
	disc.at = Vector2(START, 0)
	_put(disc)
	var score := "" if frame == 0 else "     You %d, the house %d" % [tally(0), tally(1)]
	if frame % 2 == 0:
		_aim.visible = _station.in_use() # The player may have left while the house played.
		_turn(0.0)
		_station.say_hint("[A] [D]  Aim     Hold [Space] and let go to push     Disc %d of %d%s" % [frame / 2 + 1, EACH, score])
	else:
		_aim.hide()
		_station.say_hint("The house plays" + score)
		_house_waits = 1.1


func _turn(by: float) -> void:
	angle = clampf(angle + by, -0.16, 0.16)
	_aim.rotation.y = -angle


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and _over:
		_home()
		_ready_disc()
	elif event.is_action_pressed(&"fire") and _my_turn() and not _charging:
		_charging = true
		_charge_clock = 0.0
		power = 0.0
		_show_strip()
		_meter.show()
	elif event.is_action_released(&"fire") and _charging:
		_charging = false
		_meter.hide()
		_last_push.position = Vector3(_reach_of(power), 0.004, STRIP)
		_last_push.show()
		push(angle, power)


func _my_turn() -> bool:
	return not _over and not _moving and _house_waits < 0.0 and frame % 2 == 0


## Sends the next disc off. `strength` runs from 0 to 1.
func push(way: float, strength: float) -> void:
	var disc := _discs[(frame % 2) * EACH + frame / 2]
	disc.state = 1
	disc.at = Vector2(START, 0)
	var speed := lerpf(2.4, 4.5, strength)
	disc.speed = Vector2(-cos(way), sin(way)) * speed
	frame += 1
	_moving = true
	_aim.hide()
	sound("casino_pool_push", Vector3(START, 0, 0), -8.0, 0.9 + strength * 0.2)
	set_process(true)


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_look(delta)
	if _moving:
		for step: int in 4:
			_slide(delta / 4.0)
		if not _moving:
			_ready_disc()
	elif _house_waits >= 0.0:
		_house_waits -= delta
		if _house_waits < 0.0:
			# It aims for the 8, and is no better than a good guest.
			push(randf_range(-0.045, 0.045), clampf(_strength_for(-2.5) + randf_range(-0.13, 0.13), 0.0, 1.0))
	elif not _station.in_use():
		set_process(false)
	elif _charging:
		_charge_clock += delta
		power = 0.5 - 0.5 * cos(_charge_clock * 2.1)
		_show_strip()
	elif _my_turn():
		_turn(_station.stick().x * -0.16 * delta)


## Leans in to the triangle once the aim is set, and stays until the discs have stopped.
func _look(delta: float) -> void:
	var to := move_toward(_closer, 1.0 if _charging or _moving or _over or _house_waits >= 0.0 else 0.0, delta / 0.6)
	if to == _closer:
		return
	_closer = to
	var part_ := smoothstep(0.0, 1.0, _closer)
	_station.field_of_view = lerpf(WIDE, CLOSE, part_)
	_station.view.basis = _station.basis.inverse() * Basis.looking_at(Vector3(lerpf(0.6, -2.0, part_), 0, 0) - EYE)


func _show_strip() -> void:
	var end := _reach_of(power)
	_meter.scale.x = START - end
	_meter.position = Vector3((START + end) / 2.0, 0.008, STRIP)


## Where a disc pushed this hard stops, if nothing is in its way.
static func _reach_of(strength: float) -> float:
	return maxf(START - pow(lerpf(2.4, 4.5, strength), 2.0) / (2.0 * SLOW), GONE)


## How hard to push for a disc to stop at x.
static func _strength_for(x: float) -> float:
	return inverse_lerp(2.4, 4.5, sqrt(2.0 * SLOW * (START - x)))


func _slide(delta: float) -> void:
	var busy := false
	for disc: Dictionary in _discs:
		var speed: Vector2 = disc.speed
		if disc.state != 1 or speed == Vector2.ZERO:
			continue
		disc.at += speed * delta
		disc.speed = speed.move_toward(Vector2.ZERO, SLOW * delta)
		busy = true
		for other: Dictionary in _discs:
			if other == disc or other.state != 1:
				continue
			var way: Vector2 = other.at - disc.at
			if way.length() < RADIUS * 2.0 and way.length() > 0.001:
				var normal := way.normalized()
				var closing: float = ((disc.speed as Vector2) - (other.speed as Vector2)).dot(normal)
				other.at = disc.at + normal * RADIUS * 2.0
				if closing > 0.0:
					disc.speed -= normal * closing * 0.95
					other.speed += normal * closing * 0.95
					sound("casino_pool_clack", Vector3(disc.at.x, 0, disc.at.y), lerpf(-20.0, -4.0, clampf(closing / 3.0, 0.0, 1.0)), randf_range(0.95, 1.05))
					_put(other)
		var at: Vector2 = disc.at
		if at.x < GONE or absf(at.y) > HALF:
			disc.state = 2
			disc.speed = Vector2.ZERO
			disc.at = Vector2(at.x, clampf(at.y, -HALF - 0.06, HALF + 0.06))
		_put(disc)
	if not busy:
		_moving = false


func tally(side: int) -> int:
	var sum := 0
	for disc: Dictionary in _discs:
		if disc.side == side and disc.state == 1:
			sum += worth(disc.at)
	return sum


func _score() -> void:
	_over = true
	_aim.hide()
	results = [tally(0), tally(1)]
	var line := "You %d, the house %d. " % results
	if results[0] > results[1]:
		wins += 1
		Casino.pay(self, 20)
		line += "You win.  +20"
		sound("hotel_chips", Vector3(4.0, 0.5, 0), -8.0)
		var casino := Casino.of(self)
		if casino != null:
			casino.tell(&"won", {"id": "shuffleboard", "by": 20})
	else:
		line += "A tie." if results[0] == results[1] else "The house wins."
	Captions.say(self, line, 5.0)
	_station.say_hint("[Space]  Again     [Esc]  Leave")


func capture() -> Dictionary:
	return {"wins": wins}


func restore(state: Dictionary) -> void:
	wins = int(state.get("wins", wins))
