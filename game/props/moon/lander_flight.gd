class_name MoonLanderFlight
extends RefCounted
## How Katydid flies. Only arithmetic: no nodes, so a test can fly her too.
##
## With `assist` on, the stick chooses a speed over the ground and the lift keys a rate of
## climb, and she tilts and throttles to hold them. Let go and she stands still in the
## sky. With it off, the stick turns her, she stays as she is put, and the throttle is
## set and held. Her front is +Z. `at` is the underside of her footpads.

const G := MoonBase.GRAVITY
const PUSH := 4.3 # Full thrust, in meters a second each second.
const HOVER_SECONDS := 240.0 # A full tank, standing still.
const RESERVE := 45.0 # Seconds more on what Ed doesn't mention.
const LOW := 15.0 # Percent
const TILT := 0.52 # As far as the assist leans, in radians.
const HAND_TILT := 1.0
const NUDGE := 0.5 # What the small thrusters add to the assist, sideways.
const LAND_REACH := 270.0 # Past this there is nothing solid to land on.
const FAR_REACH := 690.0
const CEILING := 820.0
const BASE_REACH := 31.0 # The station is not a landing pad.
const FEET := 3.42

var at := Vector3.ZERO
var speed := Vector3.ZERO
var yaw := 0.0
var lean := Vector2.ZERO ## Forward, and to the pilot's right, in radians.
var throttle := 0.0
var engine := false
var fuel := 100.0
var reserve := RESERVE
var assist := true
var climb := 0.0 ## The rate of climb the assist holds.
## What the pilot does: right and forward, up, and turning right. Each -1 to 1.
var stick := Vector2.ZERO
var lift := 0.0
var turn := 0.0
## Where the computer is taking her, if `guided`.
var guided := false
var goal := Vector3.ZERO
var gate := 0.0 ## How far above the goal it stops. 0 to land.
## Set for a moment when the small thrusters fire: forward, right and turn.
var puffs := Vector3.ZERO
var at_edge := false

var _since := 0.0


func height() -> float:
	return at.y - ground(at)


## The ground, and over the station a dome that keeps her off the roof.
static func ground(where: Vector3) -> float:
	var under := MoonGround.height(where)
	var off := Vector2(where.x - MoonBase.middle.x, where.z - MoonBase.middle.z).length()
	if off < BASE_REACH + 8.0:
		under = maxf(under, MoonBase.middle.y + 8.0 * smoothstep(BASE_REACH + 8.0, BASE_REACH - 6.0, off))
	return under


static func safe_sink(above: float) -> float:
	return minf(0.5 + 0.012 * above + 0.00028 * above * above, 14.0)


func basis() -> Basis:
	return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean.x) * Basis(Vector3.BACK, lean.y)


## Speed as the pilot sees it: to the right, up, and forward.
func felt() -> Vector3:
	var own := Basis(Vector3.UP, -yaw) * speed
	return Vector3(-own.x, own.y, own.z)


func light_up() -> void:
	engine = true
	throttle = G / PUSH
	climb = 0.0
	_since = 0.0


func step(delta: float) -> void:
	var left := minf(delta, 0.25)
	while left > 0.0:
		_step(minf(left, 1.0 / 60.0))
		left -= 1.0 / 60.0


func _step(delta: float) -> void:
	_since += delta
	puffs = puffs.move_toward(Vector3.ZERO, delta * 5.0)
	var above := height()
	var rate := clampf(turn, -1.0, 1.0) * 0.55
	yaw = wrapf(yaw - rate * delta, -PI, PI)
	if absf(turn) > 0.1 and fmod(_since, 0.3) < delta:
		puffs.z = signf(turn)
	var empty := fuel <= 0.0 and reserve <= 0.0
	if assist or guided or empty:
		_assisted(delta, above, empty)
	else:
		var old := lean
		var wanted := Vector2(stick.y, stick.x)
		lean += wanted * 0.42 * delta
		lean = lean.clampf(-HAND_TILT, HAND_TILT)
		if wanted.length() > 0.1 and fmod(_since, 0.25) < delta and lean != old:
			puffs = Vector3(signf(wanted.x) if absf(wanted.x) > 0.1 else 0.0, signf(wanted.y) if absf(wanted.y) > 0.1 else 0.0, puffs.z)
		throttle = clampf(throttle + lift * 0.4 * delta, 0.1, 1.0)
	var push := throttle * PUSH if engine else 0.0
	speed += (basis().y * push + Vector3.DOWN * G) * delta
	_keep_near(delta, above)
	at += speed * delta
	if engine:
		var burned := throttle * PUSH / G * delta
		fuel -= burned * 100.0 / HOVER_SECONDS
		if fuel < 0.0:
			fuel = 0.0
			reserve = maxf(reserve - burned, 0.0)


func _assisted(delta: float, above: float, empty: bool) -> void:
	var front := Basis(Vector3.UP, yaw)
	var flat := Vector3(speed.x, 0, speed.z)
	var wanted := Vector3.ZERO
	var up := climb
	if guided:
		var way := goal - at
		way.y = 0.0
		var far := way.length()
		var over := at.y - goal.y - gate
		# Coming down in time to be at the gate as she reaches it.
		wanted = way.normalized() * minf(minf(24.0, sqrt(1.5 * far) if far > 2.0 else far * 0.6), 2.0 + above * 0.4)
		if gate > 0.0:
			up = -clampf(over / maxf(far / maxf(flat.length(), 4.0), 1.0), -3.0, safe_sink(above) * 1.3)
		else:
			up = -safe_sink(above) * (1.5 if above > 12.0 else 1.1)
			if far > 3.0 and above < 16.0: # First over the spot, then down.
				up = (16.0 - above) * 0.4
	else:
		var most := clampf(2.5 + above * 0.2, 2.5, 13.0)
		wanted = front * Vector3(-stick.x, 0, stick.y) * most
		if absf(lift) > 0.05:
			climb = clampf(climb + lift * delta * (2.4 if signf(lift) == signf(climb) else 5.0), -safe_sink(above) * 1.9, 7.0)
			if signf(lift) > 0.0 and climb < 0.0 and climb > -0.25:
				climb = 0.0
		else:
			if climb > 0.0: # Going down is held, going up eases off into a hover.
				climb = maxf(climb - (0.3 + climb * 0.4) * delta, 0.0)
			climb = maxf(climb, -safe_sink(above)) # She won't be dropped by somebody who looked away.
		up = climb
	if empty: # Out of everything but good manners.
		up = -safe_sink(above) * 1.4
	var pull := ((wanted - flat) * 0.7).limit_length(G * tan(TILT) + NUDGE)
	var rise := clampf((up - speed.y) * 1.6, -G * 0.9, PUSH - G)
	var small := pull.limit_length(NUDGE)
	speed += small * delta
	var lean_by := front.inverse() * (pull - small)
	var aim := Vector2(atan(lean_by.z / (G + rise)), atan(-lean_by.x / (G + rise))).limit_length(TILT)
	if above < 4.0:
		aim *= clampf(above / 4.0, 0.15, 1.0)
	var off := aim - lean
	if off.length() > 0.05 and fmod(_since, 0.35) < delta:
		puffs = Vector3(signf(off.x) if absf(off.x) > 0.04 else 0.0, signf(off.y) if absf(off.y) > 0.04 else 0.0, puffs.z)
	lean += off.limit_length(0.5 * delta) if off.length() > 0.5 * delta else off
	throttle = clampf((G + rise) / PUSH / maxf(basis().y.y, 0.5), 0.05, 1.0)
	if not engine:
		throttle = 0.0


## The ground is drawn farther than it is solid. Low down she is turned back before that.
func _keep_near(delta: float, above: float) -> void:
	var off := Vector3(at.x - MoonBase.middle.x, 0, at.z - MoonBase.middle.z)
	var far := off.length()
	var most := lerpf(LAND_REACH, FAR_REACH, smoothstep(60.0, 330.0, above))
	at_edge = far > most - 8.0 and off.dot(speed) > 0.0 and not guided
	if far > most:
		var out := off / far
		speed -= out * clampf((far - most) * 0.35 + maxf(speed.dot(out), 0.0) * 1.4, 0.0, 9.0) * delta
		if above < 60.0 and far > LAND_REACH + 12.0:
			at -= out * (far - LAND_REACH - 12.0)
			speed -= out * maxf(speed.dot(out), 0.0)
	if far < BASE_REACH + 8.0 and above < 5.0: # Off the roof
		speed += (off / maxf(far, 0.1) if far > 0.1 else Vector3.RIGHT) * 2.5 * delta
		speed.y += maxf(1.5 - above, 0.0) * 4.0 * delta
		if above < 0.4:
			at.y += 0.4 - above
			speed.y = maxf(speed.y, 0.4)
	if at.y - MoonBase.middle.y > CEILING:
		speed.y -= minf((at.y - MoonBase.middle.y - CEILING) * 0.1, 4.0) * delta
