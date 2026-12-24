class_name Water
extends Area3D
## Water the player can wade and swim in. The origin is the middle of its surface.
##
## Nothing here is drawn. Put a surface at the same height and listen for the signals.

signal entered(player: Player, speed: float) ## How fast they fell in, in meters a second.
signal left(player: Player)

@export var size := Vector3(4, 2, 4)

var swimmer: Player


func _init() -> void:
	collision_layer = 0
	collision_mask = 0
	monitoring = false


## True if a point is in the water.
func holds(point: Vector3) -> bool:
	var at := to_local(point)
	return absf(at.x) <= size.x / 2.0 and absf(at.z) <= size.z / 2.0 and at.y <= 0.0 and at.y >= -size.y - 0.3


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var inside := holds(player.global_position + Vector3.UP * 0.05)
	if inside and swimmer == null:
		swimmer = player
		player.water = global_position.y
		entered.emit(player, maxf(-player.velocity.y, 0.0))
		player.velocity.y = maxf(player.velocity.y, -3.5) # The water takes most of the fall.
	elif not inside and swimmer != null:
		_let_go()


func _let_go() -> void:
	if is_instance_valid(swimmer):
		swimmer.water = -INF
		left.emit(swimmer)
	swimmer = null


func _exit_tree() -> void:
	if swimmer != null:
		_let_go()
