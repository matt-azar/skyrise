extends Prop
## A turnstile that wants a membership card, says so, and turns anyway.

const HUB := Vector3(-0.49, 0.84, 0)
const AXIS := Vector3(0.7071, -0.7071, 0)
const REACH := 0.5 # How far before and after the middle the arms are touched.

var count := 0

var _rotor: Node3D
var _lamp: MeshInstance3D
var _shown: Label3D
var _side := 0.0
var _busy := false
var _glow := 0


func _ready() -> void:
	remember()
	_rotor = pivot(HUB)
	var made := BowlingAssembly.new()
	made.ball(Vector3.ONE * 0.11, Vector3.ZERO, GymReception.CHROME)
	for i: int in 3:
		var way := Basis(AXIS, TAU * i / 3.0) * Vector3.RIGHT
		made.tube([way * 0.03, way * 0.86], 0.018, GymReception.CHROME)
		made.ball(Vector3.ONE * 0.044, way * 0.86, GymClub.ORANGE)
	part(made.build(), Vector3.ZERO, _rotor)
	for side: float in [-1.0, 1.0]:
		var plate := pivot(Vector3(-0.62, 1.0, side * 0.2))
		plate.rotation.y = 0.0 if side > 0 else PI
		box(Vector3(0.13, 0.03, 0.17), Vector3(0, 0.026, 0), GymClub.INK, plate)
		box(Vector3(0.1, 0.002, 0.008), Vector3(0, 0.042, 0.03), "#0a0c10 r0.4", plate)
		words("CARD", 0.026, Vector3(0, 0.043, 0.058), Color("f2b632"), "round", plate).rotation.x = -PI / 2.0
	_lamp = ball(0.02, Vector3(-0.62, 1.045, 0), "#3a2020 r0.25")
	_shown = words("", 0.05, Vector3(-0.62, 0.86, 0.363), Color("f1ece0"), "typed")
	box(Vector3(0.16, 0.07, 0.006), Vector3(-0.62, 0.86, 0.36), GymClub.INK)
	words("MEMBERS IN", 0.02, Vector3(-0.62, 0.915, 0.363), Color("1c2b4a"), "bold")
	handle("Use your card", Vector3(0.2, 0.1, 0.62), Vector3(-0.62, 1.05, 0), func(_player: Player) -> void: swipe())
	handle("Push the arm", Vector3(0.7, 0.18, 0.16), Vector3(-0.06, 0.84, 0), func(_player: Player) -> void: _spin())
	_show()


func capture() -> Variant:
	return count


func restore(state: Variant) -> void:
	count = int(state)
	_show()


func swipe() -> void:
	if Hands.has(self, "gym_card"):
		sound("order_bell", _lamp.position, -14.0, 1.3)
		_light("#55e070 r0.3 g2.5", 3.0)
	else:
		sound("beep", _lamp.position, -14.0, 0.6)
		_light("#ff5030 r0.3 g2.5", 1.5)
		Captions.say(self, "You have no card. The arm is not locked.")


func _light(color: String, seconds: float) -> void:
	_glow += 1
	var mine := _glow
	_lamp.material_override = Blocks.paint(color)
	await get_tree().create_timer(seconds, false).timeout
	if mine == _glow:
		_lamp.material_override = null


func _show() -> void:
	_shown.text = "%05d" % (64 + count)


func _pass() -> void:
	count += 1
	sound("gym_reception_ratchet", HUB, -5.0)
	_light("#55e070 r0.3 g2.5" if Hands.has(self, "gym_card") else "#ff9a30 r0.3 g2.5", 1.5)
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
	_rotor.basis = Basis(AXIS, angle)


func _physics_process(_delta: float) -> void:
	if _busy or GymReception.distance(self) > 3.0:
		return
	var at := to_local((get_tree().get_first_node_in_group(&"player") as Node3D).global_position)
	var inside := at.x > -0.6 and at.x < 0.6 and absf(at.z) < REACH and absf(at.y) < 1.0
	if not inside:
		if _side != 0.0:
			if signf(at.z) != _side:
				_pass()
			_side = 0.0
			_turn_to(0.0) # A third of a turn looks the same as none.
		return
	if _side == 0.0:
		_side = signf(at.z)
	# The leading arm swings ahead of the walker and down out of the way.
	_turn_to(_side * -TAU / 3.0 * smoothstep(REACH, -REACH * 0.4, at.z * _side))
