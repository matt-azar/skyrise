class_name MobyDeepLock
extends Prop
## An iron room with a door at each end, between a dry room and the sea. It lets the
## sea in, or pumps it out, before the door on the other side opens. The dry door is
## at the origin, the other one LONG meters toward +Z.

const GROUP := &"moby_deep_lock"
const LONG := 1.8
const WIDE := 2.6
const HIGH := 2.9
const STEP := 0.1 ## How thick its floor is.
const SLOPE := 0.4
const SECONDS := 2.4 ## To fill or empty it.
const SHUTTING := 0.75
const CLEAR := 1.1 ## This far from a door, it can swing shut past somebody.

enum { DRY, SEA }
enum State { STILL, SHUTTING, FILLING, OPEN }

## How much of it is under water, 0 to 1.
var level := 0.0
var state := State.STILL
var going := DRY ## The side whose door opens next.

var _doors: Array[MobyDeepHatch] = []
var _wait := 0.0
var _was_inside := false
var _surface: MeshInstance3D


func _ready() -> void:
	add_to_group(GROUP)
	for side: int in 2:
		var door := MobyDeepHatch.new()
		door.name = "SeaDoor" if side == SEA else "DryDoor"
		door.position = Vector3(0, STEP, LONG * side)
		door.asked.connect(ask.bind(side))
		add_child(door)
		_doors.append(door)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(WIDE - 0.12, LONG - 0.1)
	sheet.material = MobyDeepSea.surface()
	_surface = part(sheet, Vector3(0, 0, LONG / 2.0))
	_surface.hide()
	add_child(plank(WIDE, [Vector2(-SLOPE, 0), Vector2(0, STEP), Vector2(LONG, STEP), Vector2(LONG + SLOPE, 0)]))
	lamp(Vector3(0, HIGH - 0.35, LONG / 2.0), Color("ffc98a"), 0.7, 3.4)
	ball(0.07, Vector3(0, HIGH - 0.2, LONG / 2.0), "#ffd9a0 g2")
	set_physics_process(false)


## The solid part of an iron floor, with slopes that can be walked up. Its outline is
## seen from the side: along Z, and up.
static func plank(wide: float, outline: Array[Vector2]) -> StaticBody3D:
	var shape := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for at: Vector2 in outline:
		for side: float in [-0.5, 0.5]:
			points.append(Vector3(side * wide, at.y, at.x))
			points.append(Vector3(side * wide, -0.05, at.x))
	shape.points = points
	var body := StaticBody3D.new()
	var solid := CollisionShape3D.new()
	solid.shape = shape
	body.add_child(solid)
	return body


## True if a point, in the world, is in the room between the doors.
func holds(point: Vector3) -> bool:
	var at := to_local(point)
	return absf(at.x) < WIDE / 2.0 and at.z > 0.0 and at.z < LONG and at.y > -0.5 and at.y < HIGH


func is_under(point: Vector3) -> bool:
	return holds(point) and to_local(point).y < level * HIGH


## Somebody wants this door open, or shut again.
func ask(side: int) -> void:
	if state == State.OPEN and going == side:
		_shut()
		state = State.STILL
	elif state == State.STILL or state == State.OPEN:
		_go(side)


func _go(side: int) -> void:
	_shut()
	going = side
	state = State.SHUTTING
	set_physics_process(true)


func _shut() -> void:
	_wait = 0.0
	for door: MobyDeepHatch in _doors:
		if door.is_open:
			door.close()
			_wait = SHUTTING


func _physics_process(delta: float) -> void:
	var player := MobyDeep.player_near(self)
	if player == null:
		return
	match state:
		State.SHUTTING:
			_wait -= delta
			if _wait <= 0.0:
				state = State.FILLING
				if not is_equal_approx(level, float(going)):
					sound("moby_deep_flood" if going == SEA else "moby_deep_pump", Vector3(0, 1, LONG / 2.0), -3.0)
		State.FILLING:
			level = move_toward(level, float(going), delta / SECONDS)
			_surface.visible = level > 0.0 and level < 1.0
			_surface.position.y = maxf(level * HIGH, STEP + 0.01)
			if is_equal_approx(level, float(going)):
				level = float(going)
				state = State.OPEN
				_was_inside = holds(player.global_position)
				_doors[going].open(player.global_position)
		State.OPEN:
			var at := to_local(player.global_position)
			var away := absf(at.x) > 3.0 or at.z < -2.5 or at.z > LONG + 2.5
			if not _was_inside and holds(player.global_position) and absf(at.z - LONG * going) > CLEAR:
				_go(1 - going) # They came in to go through.
			elif away or (_was_inside and (at.z < -0.8 or at.z > LONG + 0.8)):
				_shut()
				state = State.STILL
		State.STILL:
			set_physics_process(false)
