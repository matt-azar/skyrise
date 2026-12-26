class_name Swimmer
extends RefCounted
## One animal that steers for itself, or the leader of a school.
## It always swims forward and turns no faster than its kind can.

enum Doing { ROAM, EAT, FLEE, LOOK, WATCH, BREATHE }

var at := Vector3.ZERO
var speed := 0.0
var yaw := 0.0
var pitch := 0.0
var yaw_rate := 0.0
var phase := 0.0
var beat := 0.3
## 0 to 1, different for each.
var own := 0.0
var size := 1.0

var doing := Doing.ROAM
var goal := Vector3.ZERO
## Meters a second it wants to make.
var pace := 0.0
## How much faster than usual it goes to look at something.
var hurry := 1.0
## What to turn to once it is where it wants to be.
var face := Vector3.INF
var left := 0.0 ## Seconds until it thinks of something else.
var think := 0.0
var bite := 0.0
var breath := 0.0
var home := Vector3.ZERO


func way() -> Vector3:
	var flat := cos(pitch)
	return Vector3(-sin(yaw) * flat, sin(pitch), -cos(yaw) * flat)


func move(delta: float, habit: ShoalHabits, tank: Tank) -> void:
	var to := goal - at
	var away := to.length()
	var arrive := 0.12 + habit.margin * 0.3
	var hold := away < arrive and (pace < 0.05 or face != Vector3.INF)
	if hold and face != Vector3.INF:
		to = face - at
	var yaw_wanted := atan2(-to.x, -to.z) if to.x * to.x + to.z * to.z > 0.0004 and (not hold or face != Vector3.INF) else yaw
	var off := angle_difference(yaw, yaw_wanted)
	var hurry := 1.0 + clampf(speed / maxf(habit.speed, 0.01) - 1.0, 0.0, 2.0)
	yaw_rate = lerpf(yaw_rate, clampf(off * 2.0, -habit.turn * hurry, habit.turn * hurry), minf(delta * 3.0, 1.0))
	yaw = wrapf(yaw + yaw_rate * delta, -PI, PI)
	var pitch_wanted := clampf(atan2(to.y, Vector2(to.x, to.z).length() + 0.25), -habit.steep, habit.steep)
	if hold and face != Vector3.INF:
		pitch_wanted *= 0.5
	pitch = lerpf(pitch, pitch_wanted, minf(delta * 1.5, 1.0))
	# Slower while pointing the wrong way, so that turns stay tight.
	var wanted := 0.0 if hold else pace * clampf(1.15 - absf(off) * 0.55, 0.22, 1.0) * clampf(away / (arrive * 2.0), 0.35, 1.0)
	speed = lerpf(speed, wanted, minf(delta * (4.0 if wanted > speed and doing == Doing.FLEE else 1.2), 1.0))
	at += way() * speed * delta
	# Fins alone can lift or lower it a little.
	if away < 0.6:
		at.y += clampf(to.y if not hold else goal.y - at.y, -0.06, 0.06) * delta * 2.0
	at = tank.keep_in(at, habit.margin)
	var effort := speed / maxf(habit.speed, 0.01)
	beat = lerpf(beat, clampf(habit.idle + effort * 0.42 + absf(yaw_rate) * 0.12, 0.0, 1.15), minf(delta * 3.0, 1.0))
	phase = fposmod(phase + delta * habit.strokes * (0.35 + 0.65 * minf(effort, 3.0)), TAU)
