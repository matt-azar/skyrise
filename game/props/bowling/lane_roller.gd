class_name BowlingRoller
extends RigidBody3D
## A ball on its way down a lane. The boards are oiled for the first 12 meters,
## so it skids there and only then grips, which is what bends a spinning ball.

signal hit_pins(speed: float)
signal fell_in_gutter

const GRAVITY := 9.8
const OIL := 0.035
const DRY := 0.2
const OIL_END := -12.0
const KILOS := 0.4536
const SLOT := 0.11 # A ball in the gutter touches both sides.

var pounds := 12
var in_gutter := false
var touched := false
## The lane's own space, which may be turned any way in the building.
var lane: Node3D

## How it turns, in the building's space. Kept here because the engine stops
## bodies from turning as fast as a well thrown ball does.
var _turning := Vector3.ZERO
var _forward := Vector3.ZERO


func _init(new_pounds := 12, on_lane: Node3D = null) -> void:
	pounds = new_pounds
	lane = on_lane
	mass = pounds * KILOS
	collision_layer = BowlingPlay.LAYER
	collision_mask = BowlingPlay.LAYER
	continuous_cd = true
	can_sleep = false
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	# Friction with the boards is worked out below instead.
	physics_material_override = BowlingPlay.surface(0.0, 0.2)
	contact_monitor = true
	max_contacts_reported = 6
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	(shape.shape as SphereShape3D).radius = BowlingPlay.BALL
	add_child(shape)
	body_entered.connect(_touch)


## `speed` in meters a second, `angle` in radians to the right, and `spin` as
## the sideways speed of the ball's skin, which curves it left when positive.
func roll(from: Vector3, speed: float, angle: float, spin: float) -> void:
	global_transform = lane.global_transform * Transform3D(Basis.IDENTITY, from)
	var way := Vector3(sin(angle), 0, -cos(angle))
	linear_velocity = lane.global_basis * (way * speed)
	# It leaves the hand turning forward at about half of a true roll.
	_turning = lane.global_basis * (Vector3(way.z, 0, -way.x) * speed * 0.5 / BowlingPlay.BALL
			+ Vector3(0, 0, spin / BowlingPlay.BALL))


func place() -> Vector3:
	return lane.to_local(global_position)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if lane == null:
		return
	var at := lane.global_transform.affine_inverse() * state.transform.origin
	if at.z < BowlingPlay.DECK_END - 0.05:
		return
	if not in_gutter and absf(at.x) > BowlingPlay.HALF and at.y < BowlingPlay.TOP + BowlingPlay.BALL - 0.02:
		in_gutter = true
		fell_in_gutter.emit()
	var floor_height := BowlingPlay.TOP - (BowlingPlay.GUTTER_DEPTH if in_gutter else 0.0)
	if at.y > floor_height + BowlingPlay.BALL + 0.004:
		return
	var up := lane.global_basis.y
	var arm := -up * BowlingPlay.BALL
	var slip := state.linear_velocity + _turning.cross(arm)
	slip -= up * slip.dot(up)
	if slip.length() < 0.001:
		return
	var grip := OIL if at.z > OIL_END else lerpf(OIL, DRY, clampf((OIL_END - at.z) / 1.5, 0.0, 1.0))
	if in_gutter:
		grip = DRY
	# No more than stops the skid: two sevenths of it, for a solid ball.
	var push := minf(grip * GRAVITY * state.step, slip.length() * 2.0 / 7.0)
	var kick := -slip.normalized() * push
	state.linear_velocity += kick
	_turning += arm.cross(kick) * 2.5 / (BowlingPlay.BALL * BowlingPlay.BALL)
	state.angular_velocity = _turning.limit_length(45.0)


func _physics_process(_delta: float) -> void:
	_forward = linear_velocity


func _touch(body: Node) -> void:
	if body is BowlingPin and not touched:
		touched = true
		hit_pins.emit(_forward.length())
