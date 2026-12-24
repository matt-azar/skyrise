extends Prop
## A cat tree with a mouse on a string. Bat it, and it is batted back.

@export var hang := Vector3(0.3, 1.35, 0.2)

var returned := 0

var _string: Node3D
var _angle := Vector2.ZERO
var _speed := Vector2.ZERO


func _ready() -> void:
	_string = pivot(hang)
	cylinder(0.002, 0.42, Vector3(0, -0.21, 0), "#f4ead8 r0.9", _string)
	part(Shapes.sphere(Vector3(0.04, 0.036, 0.07), Blocks.material("#8a8f98 r0.9")), Vector3(0, -0.44, 0), _string)
	for side: float in [-1.0, 1.0]:
		ball(0.012, Vector3(side * 0.014, -0.424, 0.022), "#d86c9c r0.8", _string)
	tube([Vector3(0, -0.44, -0.03), Vector3(0.01, -0.45, -0.06), Vector3(-0.01, -0.44, -0.09)], 0.0025, "#d86c9c r0.8", _string)
	handle("Bat the mouse", Vector3(0.22, 0.34, 0.22), hang + Vector3(0, -0.36, 0), func(_player: Player) -> void: _bat())
	handle("Scratch the post", Vector3(0.18, 0.5, 0.18), Vector3(-0.12, 0.62, 0.1), func(_player: Player) -> void:
		sound("mall_scratch", Vector3(0, 0.6, 0), -7.0)
		get_tree().call_group(&"mall_parrot", &"heard", "mall_scratch"))
	set_physics_process(false)


func _bat() -> void:
	_speed = Vector2(4.0, 2.0)
	set_physics_process(true)
	sound("museum_twig", hang, -14.0, 1.5)
	await get_tree().create_timer(1.3, false).timeout
	_speed += Vector2(-5.0, 1.5) # From the other side.
	returned += 1
	sound("museum_twig", hang, -10.0, 1.2)


func _physics_process(delta: float) -> void:
	_speed -= (_angle * 22.0 + _speed * 0.9) * delta
	_angle += _speed * delta
	_string.rotation = Vector3(_angle.y, 0, _angle.x)
	if _speed.length() < 0.02 and _angle.length() < 0.01:
		set_physics_process(false)
