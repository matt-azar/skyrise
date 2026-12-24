extends Prop
## A turnstile that turns with whoever walks through it, and counts them.
## Its count is always one more than it should be.

const ARM := 0.5
const AXIS := Vector3(0.7071, -0.7071, 0)
const REACH := 0.52 # How far before and after the middle the arms are touched.

var _count := 0
var _rotor: Node3D
var _shown: Label3D
var _angle := 0.0
var _side := 0.0 # Which way the player came in from, or 0.
var _busy := false


func _ready() -> void:
	remember()
	_rotor = pivot(Vector3(-0.43, 0.86, 0))
	var mesh := ShopMesh.new()
	var steel := Color("d3cfc2")
	for i: int in 3:
		var way := Basis(AXIS, TAU * i / 3.0) * Vector3.RIGHT
		mesh.rod([way * 0.03, way * ARM], 0.017, steel, 10)
		mesh.ball(Vector3.ONE * 0.036, way * ARM, steel, Vector3.ZERO, 10)
	part(mesh.commit(ShopMesh.finish(0.25, 1.0)), Vector3.ZERO, _rotor)
	box(Vector3(0.17, 0.07, 0.006), Vector3(-0.62, 0.79, 0.331), "#0c1514 r0.4")
	_shown = words("", 0.062, Vector3(-0.62, 0.788, 0.336), Color("f4ead0"), "typed")
	words("VISITORS TODAY", 0.02, Vector3(-0.62, 0.846, 0.334), Color("d9b46a"), "sign")
	handle("Push the arm", Vector3(0.5, 0.18, 0.2), Vector3(-0.18, 0.86, 0), func(_player: Player) -> void: _spin())
	_show()


func _show() -> void:
	_shown.text = "%04d" % (_count + 1)


func _pass() -> void:
	_count += 1
	sound("aquarium_ratchet", _rotor.position, -5.0)
	_show()


func _spin() -> void:
	if _busy:
		return
	_busy = true
	_pass()
	var turn := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	turn.tween_method(_turn_to, 0.0, TAU / 3.0, 0.45)
	await turn.finished
	_busy = false


func _turn_to(angle: float) -> void:
	_angle = angle
	_rotor.basis = Basis(AXIS, angle)


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or _busy or player.global_position.distance_squared_to(global_position) > 9.0:
		return
	var at := to_local(player.global_position)
	var inside := absf(at.x) < 0.5 and absf(at.z) < REACH and absf(at.y) < 1.0
	if not inside:
		if _side != 0.0:
			if signf(at.z) != _side and absf(at.x) < 0.7:
				_pass()
			_side = 0.0
			_turn_to(0.0) # A third of a turn looks the same as none.
		return
	if _side == 0.0:
		_side = signf(at.z)
	# The leading arm swings ahead of the walker and down out of the way.
	_turn_to(_side * -TAU / 3.0 * smoothstep(REACH, -REACH * 0.4, at.z * _side))


func capture() -> Variant:
	return _count


func restore(state: Variant) -> void:
	_count = int(state)
	_show()
