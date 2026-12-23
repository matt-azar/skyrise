class_name Office80Maze
extends RefCounted
## The rolling part of the tilting maze. Meters on the board, x right, y toward
## the player.

const BALL := 0.0062
const HOLE := 0.0086
const STEP := 1.0 / 400.0

var walls: Array[Rect2] = []
var holes: Array[Vector2] = []
var path: Array[Vector2] = []
var at := Vector2.ZERO
var speed := Vector2.ZERO
## Radians. Positive rolls the ball right and toward the player.
var tilt := Vector2.ZERO
var lost := false
var won := false
var knock := 0.0
## How far along the path the ball has been.
var reached := 0

var _left_over := 0.0


func _init(plan: Dictionary) -> void:
	for wall: Array in plan.walls:
		walls.append(Rect2(wall[0], wall[1], wall[2], wall[3]))
	for hole: Array in plan.holes:
		holes.append(Vector2(hole[0], hole[1]))
	for point: Array in plan.path:
		path.append(Vector2(point[0], point[1]))
	start()


func start() -> void:
	at = path[0]
	speed = Vector2.ZERO
	lost = false
	won = false
	reached = 0


func advance(delta: float) -> void:
	_left_over += delta
	while _left_over >= STEP and not lost and not won:
		_left_over -= STEP
		_step()


func _step() -> void:
	speed += Vector2(sin(tilt.x), sin(tilt.y)) * 9.81 * 5.0 / 7.0 * STEP
	speed -= speed * 0.55 * STEP
	speed = speed.move_toward(Vector2.ZERO, 0.028 * STEP)
	at += speed * STEP
	for wall: Rect2 in walls:
		if at.x < wall.position.x - BALL or at.y < wall.position.y - BALL or at.x > wall.end.x + BALL or at.y > wall.end.y + BALL:
			continue
		var out := at - at.clamp(wall.position, wall.end)
		var gap := out.length()
		if gap >= BALL or gap < 0.000001:
			continue
		var way := out / gap
		at += way * (BALL - gap)
		var into := speed.dot(way)
		if into < 0.0:
			knock = maxf(knock, -into)
			speed -= way * into * 1.32
	for hole: Vector2 in holes:
		var gap := at.distance_to(hole)
		if gap < HOLE * 0.62:
			lost = true
			return
		if gap < HOLE: # The edge gives way before the middle is reached.
			speed += (hole - at) / gap * 1.6 * (1.0 - gap / HOLE) * STEP
	while reached < path.size() - 1 and at.distance_to(path[reached + 1]) < 0.016:
		reached += 1
	if at.distance_to(path[path.size() - 1]) < 0.008:
		won = true
