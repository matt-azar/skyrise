extends Prop
## A whale-oil lamp that can be put out and lit. Its brass is in its boxes. One
## that hangs in chains can be set swinging.

@export var flame := Vector3(0, 0.3, 0)
@export var energy := 0.9
@export var reach := 4.5
## Where it hangs from, or 0 for one that stands.
@export var hung := 0.0

const SWING := 0.16

var is_lit := true

var _flame: MeshInstance3D
var _light: OmniLight3D
var _swinger: Node3D
var _tween: Tween


func _ready() -> void:
	remember()
	_swinger = pivot(Vector3(0, hung, 0))
	var at := flame - Vector3(0, hung, 0)
	if hung > 0.0:
		_hang(at)
	_flame = part(Shapes.sphere(Vector3(0.022, 0.05, 0.022), Blocks.material("#ffb45e g3"), 10), at, _swinger)
	_light = lamp(at + Vector3(0, 0.05, 0), Color("ffb870"), energy, reach, _swinger)
	if hung > 0.0:
		handle("Set it swinging", Vector3(0.4, 0.5, 0.4), flame, func(_player: Player) -> void: swing())
	else:
		handle("Turn the lamp", Vector3(0.17, 0.36, 0.17), Vector3(0, 0.18, 0), func(_player: Player) -> void: light(not is_lit))


func capture() -> Variant:
	return is_lit


func restore(state: Variant) -> void:
	_set_lit(bool(state))


func light(now: bool) -> void:
	_set_lit(now)
	sound("click", flame, -14.0, 1.3)


func _set_lit(now: bool) -> void:
	is_lit = now
	_flame.visible = now
	_light.visible = now


func swing() -> void:
	sound("moby_library_ladder", flame, -20.0, 1.5)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(time: float) -> void:
		_swinger.rotation.z = SWING * sin(time * 2.6) * exp(-time * 0.16) * minf((22.0 - time) / 4.0, 1.0), 0.0, 22.0, 22.0)


## The pewter lamp and its chains, which move together.
func _hang(at: Vector3) -> void:
	var pewter := "#6f6d66 r0.5 m0.35"
	var pieces: Array[Array] = [
		[Ironwork.spun([Vector2(0, -0.16), Vector2(0.05, -0.16), Vector2(0.12, -0.12), Vector2(0.14, -0.07), Vector2(0.09, -0.035), Vector2(0.02, -0.025), Vector2(0.012, -0.005), Vector2(0, -0.005)] as Array[Vector2], pewter), at],
		[Ironwork.spun([Vector2(0.02, 0.2), Vector2(0.15, 0.15), Vector2(0.155, 0.155), Vector2(0.025, 0.215), Vector2(0.01, 0.25), Vector2(0, 0.25)] as Array[Vector2], pewter), at],
	]
	for i: int in 3:
		var way := Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0))
		pieces.append([Ironwork.rod(at + way * 0.135 + Vector3(0, -0.08, 0), at + way * 0.15 + Vector3(0, 0.155, 0), 0.004, pewter, 6), Vector3.ZERO])
		pieces.append([Ironwork.rod(at + way * 0.15 + Vector3(0, 0.155, 0), Vector3.ZERO, 0.004, pewter, 6), Vector3.ZERO])
	part(Ironwork.join(pieces, "moby_library_pendant"), Vector3.ZERO, _swinger)
