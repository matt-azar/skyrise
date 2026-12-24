extends Prop
## A post of the line, with a belt that runs `reach` meters toward +X and clips
## on there. The generator gives the post itself. A belt can also start at a post
## that has another one.

const HEIGHT := 0.93
const TALL := 0.05

@export var reach := 0.0

var is_clipped := true

var _belt: MeshInstance3D
var _clip: Interactable
var _wall: CollisionShape3D
var _tween: Tween


func _ready() -> void:
	add_to_group(&"waiting_rope")
	if reach <= 0.0:
		return
	remember()
	_belt = box(Vector3(1.0, TALL, 0.004), Vector3.ZERO, "#2f6664 r0.8")
	var shape := BoxShape3D.new()
	shape.size = Vector3(reach, 0.9, 0.03)
	_wall = CollisionShape3D.new()
	_wall.shape = shape
	_wall.position = Vector3(reach / 2.0, 0.55, 0)
	add_child(_wall)
	_clip = handle("", Vector3(maxf(reach - 0.3, 0.2), 0.2, 0.12), Vector3(reach / 2.0, HEIGHT, 0), func(_player: Player) -> void: clip(not is_clipped))
	_place(1.0)
	_show()


func capture() -> Variant:
	return is_clipped


func restore(state: Variant) -> void:
	is_clipped = bool(state)
	_place(1.0 if is_clipped else 0.0)
	_show()


func clip(now: bool) -> void:
	is_clipped = now
	_show()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if now:
		sound("waiting_belt", Vector3(0, HEIGHT, 0), -12.0, 0.8)
		_tween.tween_method(_place, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
		_tween.tween_callback(func() -> void: sound("waiting_clip", Vector3(reach, HEIGHT, 0), -8.0))
	else:
		sound("waiting_clip", Vector3(reach, HEIGHT, 0), -8.0, 1.1)
		sound("waiting_belt", Vector3(0, HEIGHT, 0), -8.0)
		_tween.tween_method(_place, 1.0, 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _show() -> void:
	_wall.disabled = not is_clipped
	_clip.prompt = "Unclip the belt" if is_clipped else "Clip the belt"
	# Open, it is taken from its post. Clipped, from anywhere along it.
	var shape := (_clip.get_node(^"Shape") as CollisionShape3D)
	(shape.shape as BoxShape3D).size.x = maxf(reach - 0.3, 0.2) if is_clipped else 0.24
	shape.position.x = 0.0 if is_clipped else -reach / 2.0 + 0.06


func _place(out: float) -> void:
	var long := maxf(out * (reach - 0.06), 0.02)
	_belt.scale.x = long
	_belt.position = Vector3(0.03 + long / 2.0, HEIGHT - 0.02 * sin(out * PI), 0)
