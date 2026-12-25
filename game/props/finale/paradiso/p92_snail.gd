class_name P92Snail
extends Prop
## A snail, as scribes drew them in margins, but with a house of gold. It creeps round a small loop. Touched, it
## draws in, and after a while comes out and goes on.

const SPEED := 0.11
const LOOP := Vector2(6.0, 1.5) ## Half the width and depth of its way.
const HIDING := 5.0

var hidden := 0.0 ## Seconds until it looks out again.

var _soft: MeshInstance3D
var _body: Node3D
var _at := 0.0
var _out := 1.0
var _handle: Interactable


func _ready() -> void:
	var book := P92Book.of(self)
	_body = pivot(Vector3.ZERO)
	_soft = _add("p92_snail", book.metal(Color("#f0a63c"), Vector2.ONE, Color(0.74, 0.77, 0.84)))
	_add("p92_shell", book.metal(Color("#f2ab42")))
	_handle = handle("Touch the snail", Vector3(1.4, 1.9, 3.4), Vector3(0, 0.95, 0), func(_player: Player) -> void: touch(), _body)
	_move(0.0)


func _add(model: String, paint: Material) -> MeshInstance3D:
	var land := (load(FinaleGround.LAND % model) as PackedScene).instantiate()
	var mesh: Mesh
	for piece: Node in land.find_children("part_*", "MeshInstance3D", true, false):
		mesh = (piece as MeshInstance3D).mesh
	land.free()
	var made := part(mesh, Vector3.ZERO, _body)
	made.material_override = paint
	return made


func touch() -> void:
	if hidden <= 0.0:
		sound("finale_p92_snail", _body.position + Vector3.UP, -6.0)
	hidden = HIDING


func _process(delta: float) -> void:
	hidden = maxf(hidden - delta, 0.0)
	_out = move_toward(_out, 0.0 if hidden > 0.0 else 1.0, delta * (3.2 if hidden > 0.0 else 0.45))
	var out := smoothstep(0.0, 1.0, _out)
	_soft.scale = Vector3(lerpf(0.8, 1.0, out), lerpf(0.42, 1.0, out), lerpf(0.30, 1.0 + 0.045 * sin(_at * 9.0), out))
	_soft.position.y = (1.0 - out) * 0.05
	if _out > 0.95:
		_move(delta)


func _move(delta: float) -> void:
	_at += delta * SPEED / LOOP.x
	var here := Vector3(cos(_at) * LOOP.x, 0, sin(_at) * LOOP.y)
	var ahead := Vector3(-sin(_at) * LOOP.x, 0, cos(_at) * LOOP.y)
	_body.position = here
	_body.rotation.y = atan2(ahead.x, ahead.z)
