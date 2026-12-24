class_name PierFunHousePart
extends Prop
## Something in the Topsy-Turvy House. It sleeps until somebody comes near.

const LOOK_EVERY := 0.25 # Seconds.

## How near the eyes must come to wake it, in metres.
var reach := 9.0
var awake := false


func _ready() -> void:
	build()
	set_process(false)
	set_physics_process(false)
	var clock := Timer.new()
	clock.wait_time = LOOK_EVERY
	clock.autostart = true
	clock.timeout.connect(_look_round)
	add_child(clock)


## Override to make the parts.
func build() -> void:
	pass


## Override to start and stop sounds and the like.
func woke() -> void:
	pass


func visitor() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## Where the visitor's feet are, from this prop's origin. Far away if there is nobody.
func visitor_at() -> Vector3:
	var player := visitor()
	return to_local(player.global_position) if player != null else Vector3.ONE * 1000.0


func guide() -> PierFunHouseGuide:
	return get_tree().get_first_node_in_group(PierFunHouseGuide.GROUP) as PierFunHouseGuide


func _look_round() -> void:
	var camera := get_viewport().get_camera_3d()
	var near := camera != null and camera.global_position.distance_to(global_position) < (reach if not awake else reach + 0.5)
	if near == awake:
		return
	awake = near
	set_process(near)
	set_physics_process(near)
	woke()
