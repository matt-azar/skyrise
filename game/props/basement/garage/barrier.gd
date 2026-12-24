class_name GarageBarrier
extends Prop
## A striped arm across a lane. It lifts for a car, for the ticket machine and for
## the button in the booth, and comes down again. It is hinged at the origin and
## reaches along +X.

const GROUP := &"garage_barriers"
const UP_SECONDS := 1.3
const STAYS := 6.0

@export var reach := 3.1
## "in" or "out".
@export var lane := "in"

var raised := 0.0 # 0 down, 1 up.
var _wanted := false
var _left := 0.0
var _arm: AnimatableBody3D


func _ready() -> void:
	add_to_group(GROUP)
	rounded(Vector3(0.34, 1.02, 0.34), 0.03, Vector3(0, 0.51, 0), "#d98a1e r0.5")
	box(Vector3(0.36, 0.05, 0.36), Vector3(0, 0.03, 0), "#2a2a2a r0.8")
	Blocks.add_shape(self, "Post", Vector3(0.34, 1.05, 0.34), Vector3(0, 0.52, 0))
	_arm = AnimatableBody3D.new()
	_arm.sync_to_physics = false
	_arm.position = Vector3(0, 0.94, 0.21)
	add_child(_arm)
	var count := 8
	for i: int in count:
		box(Vector3(reach / count, 0.1, 0.035), Vector3(reach * (i + 0.5) / count, 0, 0), "#c23a22 r0.5" if i % 2 == 0 else "#e9e4d4 r0.5", _arm)
	box(Vector3(0.42, 0.18, 0.05), Vector3(-0.2, 0, 0), "metal_dark", _arm)
	Blocks.add_shape(_arm, "Arm", Vector3(reach, 0.12, 0.06), Vector3(reach / 2.0, 0, 0))
	Blocks.light_from_probes(self)
	set_physics_process(false)
	var timer := Timer.new() # Looks for cars now and then.
	timer.wait_time = 0.25
	timer.autostart = true
	timer.timeout.connect(_look)
	add_child(timer)


## True if it moved. Without power it stays as it is.
func lift() -> bool:
	if not Basement.of(self).power():
		return false
	_left = STAYS
	if not _wanted:
		_wanted = true
		sound("garage_arm", Vector3.UP, -4.0)
	set_physics_process(true)
	return true


func _look() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.station is GarageDriver:
		var at := to_local((player.station as GarageDriver).car.global_position)
		if absf(at.z) < 6.5 and at.x > -0.8 and at.x < reach + 0.5:
			lift()


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 and _wanted and not _is_under():
		_wanted = false
		sound("garage_arm", Vector3.UP, -6.0, 0.92)
	raised = move_toward(raised, 1.0 if _wanted else 0.0, delta / UP_SECONDS)
	_arm.rotation.z = smoothstep(0.0, 1.0, raised) * deg_to_rad(84.0)
	if raised <= 0.0 and not _wanted:
		set_physics_process(false)


## Whoever stands under it is left alone.
func _is_under() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"player") + get_tree().get_nodes_in_group(GarageCar.GROUP):
		var at := to_local((node as Node3D).global_position)
		if at.x > -0.3 and at.x < reach + 0.4 and absf(at.z) < (3.4 if node is GarageCar else 0.7) and absf(at.y) < 1.5:
			return true
	return false
