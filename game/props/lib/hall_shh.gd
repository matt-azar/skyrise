class_name LibHallShh
extends Prop
## Running in the Reading Room, or letting something heavy fall, brings a very quiet
## "shh" from behind. Not every time.

signal hushed

const EVERY := 0.25
const QUICK := 3.9 ## Meters a second. Walking is 2.6.
const LONG := 1.5 ## Seconds of running it puts up with.
const REST := 40.0 ## At least this long between two.
const FALL := 0.55

var _ran := 0.0
var _wait := 6.0
var _was := Vector3.ZERO


func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = EVERY
	timer.autostart = true
	timer.timeout.connect(_listen)
	add_child(timer)
	FloorManager.when_complete(func() -> void:
		var floors := FloorManager.containing(self)
		if floors != null:
			floors.floor_root.child_entered_tree.connect(_on_dropped))


func _listen() -> void:
	_wait -= EVERY
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or not _is_inside(player.global_position) or player.station != null or player.seat != null:
		_ran = 0.0
		return
	var moved := player.global_position - _was
	_was = player.global_position
	var quick := Vector2(moved.x, moved.z).length() / EVERY
	_ran = _ran + EVERY if quick > QUICK and quick < 12.0 else maxf(_ran - EVERY, 0.0)
	if _ran > LONG:
		_ran = 0.0
		hush(player)


func _is_inside(at: Vector3) -> bool:
	var local := to_local(at)
	return absf(local.x) < 20.0 and local.z > -7.9 and local.z < 6.0 and local.y > -1.0 and local.y < 9.0


## Says it, unless it did lately.
func hush(player: Player) -> void:
	if _wait > 0.0:
		return
	_wait = REST + randf() * 50.0
	var behind := player.camera.global_basis.z
	var at := player.camera.global_position + Vector3(behind.x, 0, behind.z).normalized() * 2.6 + player.camera.global_basis.x * randf_range(-0.8, 0.8)
	Sounds.play(self, "lib_hall_shh", to_local(at), -17.0, randf_range(0.95, 1.05))
	hushed.emit()


func _on_dropped(node: Node) -> void:
	var fallen := node as RigidBody3D
	if fallen == null:
		return
	await get_tree().process_frame # It is put in its place after it is added.
	if not is_instance_valid(fallen) or not fallen.is_inside_tree() or not _is_inside(fallen.global_position):
		return
	var from := fallen.global_position.y
	await get_tree().create_timer(0.8).timeout
	if not is_inside_tree() or not is_instance_valid(fallen) or not fallen.is_inside_tree() or from - fallen.global_position.y < FALL:
		return
	Sounds.play(fallen, "lib_hall_thud", Vector3.ZERO, -8.0, randf_range(0.9, 1.1))
	await get_tree().create_timer(0.9).timeout
	var player := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
	if player != null:
		hush(player)
