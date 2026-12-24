extends Prop
## A round stool. The one with `turning` is still going round when it is first
## seen, as if somebody had just got up.

const SLOWING := 6.5

@export var turning := false

var _seat: Node3D
var _speed := 0.0
var _seen: VisibleOnScreenNotifier3D


func _ready() -> void:
	_seat = pivot(Vector3(0, 0.62, 0))
	lathe([Vector2(0, 0), Vector2(0.16, 0), Vector2(0.178, 0.012), Vector2(0.182, 0.035), Vector2(0.172, 0.058), Vector2(0.14, 0.068), Vector2(0, 0.062)], Vector3.ZERO, "#b8532a r0.55", _seat)
	lathe([Vector2(0.176, 0.002), Vector2(0.186, 0.006), Vector2(0.186, 0.014), Vector2(0.176, 0.018)], Vector3.ZERO, "chrome", _seat)
	for i: int in 4: # Seams, so that the turning shows.
		var seam := box(Vector3(0.004, 0.003, 0.165), Vector3(0, 0.0655, 0), "#7c3418 r0.7", _seat)
		seam.rotation.y = PI / 4.0 * i
	lathe([Vector2(0, 0), Vector2(0.016, 0), Vector2(0.012, 0.005), Vector2(0, 0.006)], Vector3(0, 0.063, 0), "#7c3418 r0.6", _seat)
	set_process(false)
	if turning:
		add_to_group(LiveInstrument.LISTENERS)
		_seen = VisibleOnScreenNotifier3D.new()
		_seen.aabb = AABB(Vector3(-0.2, 0.0, -0.2), Vector3(0.4, 0.7, 0.4))
		add_child(_seen)
		_seen.screen_entered.connect(_first_seen)


## The tune was played, and the stool approves.
func heard_theme() -> void:
	spin(4.5)


func spin(speed: float) -> void:
	_speed = speed
	set_process(true)


func is_turning() -> bool:
	return _speed > 0.0


func _first_seen() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	# Behind a wall is not seen. The doors are within this far.
	if player != null and player.global_position.distance_to(global_position) < 9.0:
		_seen.screen_entered.disconnect(_first_seen)
		_seen.queue_free()
		spin(2.6)
	else:
		await get_tree().create_timer(0.25, false).timeout
		if is_instance_valid(_seen) and _seen.is_on_screen():
			_first_seen()


func _process(delta: float) -> void:
	_seat.rotation.y += _speed * delta
	_speed -= delta * maxf(_speed / SLOWING * 1.6, 0.12)
	if _speed <= 0.0:
		_speed = 0.0
		set_process(false)
