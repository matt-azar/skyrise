class_name PierBumpersDriver
extends RefCounted
## Whoever drives a bumper car when nobody is in it.

enum Mood { WANDER, CHASE, HIDE }

## What a hiding car can do: how it steers first and then, and whether it goes forward or back.
const WAYS: Array[Vector3] = [
	Vector3(0, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, 1), Vector3(0, -1, 1), Vector3(0, 1, 1), Vector3(-1, -1, 1), Vector3(1, 1, 1),
	Vector3(-0.5, 0.5, 1), Vector3(0.5, -0.5, 1), Vector3(0, 0, -1), Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(0, 1, -1), Vector3(0, -1, -1),
]

## Hiding cars keep away from the player for as long as they can.
var hides := false
## How often it goes after somebody instead of wandering, from 0 to 1.
var temper := 0.4

var mood := Mood.WANDER
var _goal := Vector2.ZERO
var _prey := -1
var _think := 0.0
var _stuck := 0.0
var _backing := 0.0
var _turn := 1.0
var _way := WAYS[0]


func _init(new_temper: float, is_shy: bool) -> void:
	temper = new_temper
	hides = is_shy


## Sets a car's throttle and steering. `player` is the car somebody sits in, or -1.
func drive(rink: PierBumpersRink, me: int, player: int, delta: float) -> void:
	var car := rink.cars[me]
	_think -= delta
	if hides and player >= 0:
		mood = Mood.HIDE
		_backing = 0.0
		if _think <= 0.0:
			_think = 0.12
			_escape(rink, me, player)
		car.steer = _way.x
		car.throttle = _way.z
		return
	if mood == Mood.HIDE:
		_think = 0.0
	if _think <= 0.0 or (mood == Mood.WANDER and car.at.distance_to(_goal) < 0.9):
		_choose(rink, me, player)
	if mood == Mood.CHASE:
		var prey := rink.cars[_prey]
		_goal = prey.at + prey.speed * 0.35
	if _backing > 0.0:
		_backing -= delta
		car.throttle = -1.0
		car.steer = _turn
		return
	_stuck = _stuck + delta if car.speed.length() < 0.35 else 0.0
	if _stuck > 0.8:
		_stuck = 0.0
		_backing = randf_range(0.5, 0.9)
		_turn = 1.0 if randf() < 0.5 else -1.0
	var way := _goal - car.at
	var off := wrapf(atan2(-way.x, -way.y) - car.yaw, -PI, PI)
	car.steer = clampf(-off * 1.7, -1.0, 1.0)
	car.throttle = 1.0 if absf(off) < 1.7 else 0.5


## Called when it has hit or been hit. It has had enough for a moment.
func satisfied() -> void:
	if mood == Mood.CHASE:
		mood = Mood.WANDER
		_goal = _somewhere()
		_think = randf_range(1.5, 3.0)


func _choose(rink: PierBumpersRink, me: int, player: int) -> void:
	if randf() < temper:
		mood = Mood.CHASE
		_prey = player if player >= 0 and randf() < 0.7 else randi() % rink.cars.size()
		if _prey != me:
			_think = randf_range(3.0, 7.0)
			return
	mood = Mood.WANDER
	_goal = _somewhere()
	_think = randf_range(2.5, 5.0)


func _somewhere() -> Vector2:
	return Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (PierBumpersRink.HALF - Vector2.ONE * 1.1)


## Chooses how to steer away: tries what each way of driving would lead to over the next
## moments, with the player close behind, and takes the one that leaves the most room.
func _escape(rink: PierBumpersRink, me: int, player: int) -> void:
	const DT := 0.1
	const ROOM := PierBumpersRink.HALF - Vector2.ONE * 0.68
	var car := rink.cars[me]
	var hunter := rink.cars[player]
	var most := -INF
	for way: Vector3 in WAYS:
		var at := car.at
		var yaw := car.yaw
		var pace := car.speed.dot(car.ahead())
		var spin := car.spin
		var danger := hunter.at
		var after := hunter.yaw
		var closest := INF
		var score := 0.0
		for step: int in 18:
			var steer := way.x if step < 7 else way.y
			pace = move_toward(pace, car.top if way.z > 0.0 else -car.backward, car.pull * DT)
			spin = lerpf(spin, -steer * car.turning * way.z, 0.6)
			yaw += spin * DT
			var next := at + Vector2(-sin(yaw), -cos(yaw)) * pace * DT
			at = next.clamp(-ROOM, ROOM)
			pace *= 1.0 - minf(next.distance_to(at) * 6.0, 0.9) # Running into the curb costs speed.
			var turn := wrapf(atan2(danger.x - at.x, danger.y - at.y) - after, -PI, PI)
			after += clampf(turn, -PierBumpersRink.TURNING * DT, PierBumpersRink.TURNING * DT)
			danger += Vector2(-sin(after), -cos(after)) * PierBumpersRink.TOP * DT
			closest = minf(closest, at.distance_to(danger))
			for j: int in rink.cars.size():
				if j != me and j != player:
					score -= maxf(1.5 - rink.cars[j].at.distance_to(at), 0.0) * 0.12
		score += minf(closest, 3.0) * 2.0 + at.distance_to(danger) * 0.5 + (0.15 if way == _way else 0.0)
		score += (ROOM - at.abs()).clampf(0.0, 1.0).dot(Vector2.ONE) * 0.4 # Corners are traps.
		if score > most:
			most = score
			_way = way
