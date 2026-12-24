class_name PierFunHouseSailor
extends PierFunHousePart
## A sailor in a glass case who laughs when his button is pushed. He was painted once.

## When each "ha" begins and how long it lasts. tools/audio/pier_fun_house.py has the same.
const LAUGH: Array[Vector2] = [
	Vector2(0.15, 0.2), Vector2(0.42, 0.17), Vector2(0.65, 0.17), Vector2(0.87, 0.17), Vector2(1.09, 0.17), Vector2(1.31, 0.26),
	Vector2(1.95, 0.3), Vector2(2.32, 0.16), Vector2(2.53, 0.16), Vector2(2.74, 0.16), Vector2(2.95, 0.16), Vector2(3.16, 0.16), Vector2(3.37, 0.3),
	Vector2(4.1, 0.5), Vector2(4.75, 0.55), Vector2(5.5, 0.14), Vector2(5.68, 0.14), Vector2(5.86, 0.14), Vector2(6.04, 0.14), Vector2(6.22, 0.5),
]
const SECONDS := 7.0
const NAVY := "#2a3752 r0.85"
const SKIN := "#c79a78 r0.5"
const WHITE := "#cfc7b2 r0.8"

var laughing := false

var _went := 0.0
var _body: Node3D
var _head: Node3D
var _jaw: Node3D
var _eyes: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _light: OmniLight3D
var _button: MeshInstance3D


func build() -> void:
	reach = 12.0
	_body = pivot(Vector3(0, 0.82, 0))
	_make_body()
	_make_head()
	for piece: Node3D in [_jaw] + _eyes + _arms + [_head] as Array[Node3D]:
		_fuse_own(piece)
	_fuse_own(_body)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.006, 1.12, 0.6), Vector3(side * 0.4, 1.38, 0), "#b8c4bc r0.08 a0.1")
	box(Vector3(0.76, 1.12, 0.006), Vector3(0, 1.38, 0.32), "#b8c4bc r0.08 a0.1")
	_button = cylinder(0.034, 0.03, Vector3(0.2, 0.2, 0.385), "#a8503f r0.4")
	_button.rotation.x = PI / 2.0
	words("PUSH", 0.03, Vector3(0.07, 0.2, 0.352), Color("d8c79a"), "sign_light")
	words("BOSUN BILGE", 0.075, Vector3(0, 0.53, 0.372), Color("2a3752"), "sign")
	words("HAS HEARD A GOOD ONE", 0.04, Vector3(0, 0.43, 0.372), Color("8a3f32"), "sign_light")
	words("HE LAUGHS", 0.085, Vector3(0, 2.13, 0.372), Color("e2d2aa"), "sign")
	PierBulbs.along(self, PackedVector3Array([Vector3(-0.38, 1.9, 0.33), Vector3(0.38, 1.9, 0.33)]), 0.095, Color("ffb860"), 0.0, 0.018)
	_light = lamp(Vector3(0, 1.86, 0.22), Color("ffc58a"), 0.55, 1.6)
	handle("Push the button", Vector3(0.8, 0.8, 0.12), Vector3(0, 0.42, 0.4), func(_player: Player) -> void: laugh())
	handle("Push the button", Vector3(0.8, 1.1, 0.1), Vector3(0, 1.4, 0.36), func(_player: Player) -> void: laugh())


func laugh() -> void:
	if laughing:
		return
	laughing = true
	_went = 0.0
	var push := create_tween()
	push.tween_property(_button, "position:z", 0.372, 0.08)
	push.tween_property(_button, "position:z", 0.385, 0.2)
	sound("pier_fun_house_laugh", Vector3(0, 1.5, 0.2), 0.0)
	Captions.say(self, "Ha ha ha! Ha ha ha ha! Oh, ho! Ha ha ha!", SECONDS)


## How far the mouth is open for a moment in the laugh, from 0 to 1.
static func mouth_at(time: float) -> float:
	for ha: Vector2 in LAUGH:
		if time >= ha.x - 0.03 and time < ha.x + ha.y + 0.04:
			return sin(clampf((time - ha.x + 0.03) / (ha.y + 0.07), 0.0, 1.0) * PI) ** 0.6
	return 0.0


func woke() -> void:
	if not awake and laughing:
		laughing = false
		_settle(1.0)


func _process(delta: float) -> void:
	if not laughing:
		return
	_went += delta
	if _went > SECONDS:
		laughing = false
	var much := smoothstep(0.0, 0.4, _went) * smoothstep(SECONDS + 0.4, SECONDS - 0.7, _went)
	var open := mouth_at(_went)
	_jaw.rotation.x = open * 0.42
	_body.rotation.x = much * (-0.07 + 0.13 * sin(_went * 5.2)) - open * 0.03
	_body.rotation.z = much * 0.09 * sin(_went * 2.6)
	_head.rotation.x = much * (-0.16 + 0.12 * sin(_went * 5.2 + 0.7))
	_head.rotation.y = much * 0.35 * sin(_went * 1.7)
	for i: int in 2:
		_eyes[i].rotation = Vector3(0.25 * sin(_went * 4.0) * much, (0.5 if i == 0 else 0.4) * sin(_went * 3.1 + i * 0.35) * much, 0) # They have never matched.
		_arms[i].rotation.x = much * 0.12 * sin(_went * 10.4 + i)
	if laughing == false:
		_settle(0.6)


func _settle(seconds: float) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for node: Node3D in [_body, _head, _jaw] + _eyes + _arms:
		tween.tween_property(node, "rotation", Vector3.ZERO, seconds)


## Fuses a piece without the pieces that move on it.
func _fuse_own(piece: Node3D) -> void:
	var loose: Array[Node] = piece.get_children().filter(func(node: Node) -> bool: return node in _eyes or node in _arms or node == _jaw or node == _head)
	for node: Node in loose:
		piece.remove_child(node)
	fuse(piece)
	for node: Node in loose:
		piece.add_child(node)


func _make_body() -> void:
	# A striped jersey over a good dinner, under an open jacket.
	var shape: Array[Vector2] = [Vector2(0.17, 0.0), Vector2(0.2, 0.06), Vector2(0.215, 0.14), Vector2(0.215, 0.22), Vector2(0.2, 0.3), Vector2(0.18, 0.38), Vector2(0.15, 0.46), Vector2(0.08, 0.52), Vector2(0.06, 0.56)]
	for i: int in shape.size() - 1:
		for half: int in 2:
			var low := shape[i].lerp(shape[i + 1], half / 2.0)
			var high := shape[i].lerp(shape[i + 1], (half + 1) / 2.0)
			lathe([low, high], Vector3.ZERO, WHITE if half == 0 else NAVY, _body)
	cylinder(0.23, 0.05, Vector3(0, -0.01, 0), "#3d2a20 r0.55", _body)
	for side: float in [-1.0, 1.0]:
		var coat := Shapes.lathe(PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.228, 0.1), Vector2(0.23, 0.22), Vector2(0.2, 0.36), Vector2(0.17, 0.46), Vector2(0.1, 0.52)]), Blocks.material("#1f2940 r0.9"))
		var flap := part(coat, Vector3(side * 0.03, 0, -0.045), _body)
		flap.scale = Vector3(1.03, 1.0, 0.95)
		for k: int in 3:
			ball(0.012, Vector3(side * 0.13, 0.12 + k * 0.1, 0.172 - k * 0.008), "#a8874a r0.6 m0.55", _body)
		var arm := pivot(Vector3(side * 0.19, 0.42, 0), _body) # Hands on his hips
		tube([Vector3(0, 0, 0), Vector3(side * 0.07, -0.05, 0.0), Vector3(side * 0.13, -0.18, 0.02), Vector3(side * 0.1, -0.26, 0.06), Vector3(side * 0.03, -0.33, 0.13)], 0.045, "#1f2940 r0.9", arm)
		ball(0.05, Vector3(0, 0, 0), "#1f2940 r0.9", arm)
		tube([Vector3(side * 0.05, -0.31, 0.112), Vector3(side * 0.028, -0.332, 0.132)], 0.05, "#a8874a r0.6 m0.55", arm)
		var hand := ball(0.042, Vector3(side * 0.005, -0.35, 0.15), SKIN, arm)
		hand.scale = Vector3(1.1, 0.75, 1.0)
		_arms.append(arm)
	# A neckerchief
	var scarf := lathe([Vector2(0.105, 0.0), Vector2(0.115, 0.02), Vector2(0.075, 0.055)], Vector3(0, 0.485, 0.01), "#a8503f r0.75", _body)
	scarf.rotation.x = 0.15
	part(Shapes.prism(PackedVector2Array([Vector2(-0.05, 0.03), Vector2(0.05, 0.03), Vector2(0.025, -0.09), Vector2(0.0, -0.02), Vector2(-0.03, -0.1)]), 0.012, Blocks.material("#a8503f r0.75")), Vector3(0, 0.455, 0.175), _body).rotation.x = -0.45


func _make_head() -> void:
	_head = pivot(Vector3(0, 0.6, 0.0), _body)
	var skull := ball(0.135, Vector3(0, 0.12, 0), SKIN, _head)
	skull.scale = Vector3(0.95, 1.08, 0.95)
	var cap := pivot(Vector3(0, 0.19, -0.012), _head)
	cap.rotation = Vector3(-0.14, 0, 0.12)
	lathe([Vector2(0.128, 0.0), Vector2(0.132, 0.035), Vector2(0.17, 0.075), Vector2(0.168, 0.09), Vector2(0.12, 0.105), Vector2(0.0001, 0.108)], Vector3.ZERO, WHITE, cap)
	lathe([Vector2(0.13, 0.0), Vector2(0.135, 0.004), Vector2(0.137, 0.036)], Vector3.ZERO, NAVY, cap)
	ball(0.018, Vector3(0, 0.025, 0.135), "#a8874a r0.6 m0.55", cap)
	for side: float in [-1.0, 1.0]:
		var cheek := ball(0.042, Vector3(side * 0.068, 0.085, 0.1), "#b5614c r0.55", _head)
		cheek.scale = Vector3(1, 0.85, 0.6)
		var ear := ball(0.03, Vector3(side * 0.128, 0.11, -0.005), "#b98968 r0.6", _head)
		ear.scale = Vector3(0.45, 1.2, 0.8)
		var eye := pivot(Vector3(side * 0.045, 0.148, 0.106), _head)
		ball(0.025, Vector3.ZERO, "#e0d8c4 r0.25", eye)
		ball(0.0135, Vector3(0, 0, 0.0145), "#2a4a5a r0.2", eye)
		ball(0.0075, Vector3(0, 0, 0.0218), "#0c0a0a r0.1", eye)
		_eyes.append(eye)
		tube([Vector3(side * 0.018, 0.182, 0.124), Vector3(side * 0.045, 0.2 if side < 0.0 else 0.194, 0.12), Vector3(side * 0.078, 0.184, 0.098)], 0.0085, "#d8d2c4 r0.95", _head)
		# White whiskers down to the jaw
		for k: int in 5:
			ball(0.026, Vector3(side * (0.122 - k * 0.007), 0.08 - k * 0.027, 0.012 + k * 0.014), "#d8d2c4 r0.95", _head)
	var nose := ball(0.027, Vector3(0, 0.106, 0.134), "#b5614c r0.5", _head)
	nose.scale = Vector3(1.0, 0.95, 1.05)
	# The dark behind his teeth, the teeth, and a mustache
	var dark := ball(0.058, Vector3(0, 0.035, 0.074), "#1a0f0d r0.9", _head)
	dark.scale = Vector3(1.05, 0.8, 0.98)
	var teeth: Array[Vector3] = []
	for i: int in 7:
		var a := (i - 3) * 0.2
		teeth.append(Vector3(sin(a) * 0.055, 0.052, 0.075 + cos(a) * 0.052))
	tube(teeth, 0.009, "#d6cba8 r0.35", _head)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.004, 0.077, 0.142), Vector3(side * 0.03, 0.072, 0.137), Vector3(side * 0.058, 0.075, 0.118), Vector3(side * 0.075, 0.092, 0.103)], 0.012, "#d8d2c4 r0.95", _head)
	_jaw = pivot(Vector3(0, 0.07, 0.0), _head) # Hinged at the ears
	lathe([Vector2(0.0001, -0.03), Vector2(0.045, -0.026), Vector2(0.068, -0.006), Vector2(0.07, 0.018), Vector2(0.058, 0.02), Vector2(0.052, 0.0), Vector2(0.0001, -0.005)], Vector3(0, -0.055, 0.068), SKIN, _jaw)
	var lip: Array[Vector3] = []
	var beard: Array[Vector3] = []
	for i: int in 9:
		var a := (i - 4) * 0.29
		lip.append(Vector3(sin(a) * 0.064, -0.034, 0.068 + cos(a) * 0.066))
		beard.append(Vector3(sin(a) * 0.078, -0.07 + absf(a) * 0.02, 0.058 + cos(a) * 0.062))
	tube(lip, 0.0075, "#8f4a3c r0.45", _jaw)
	tube(beard, 0.024, "#d8d2c4 r0.95", _jaw)
	# The crack runs from under his cap to the corner of his mouth, and a piece is gone.
	var crack: Array[Vector3] = []
	for point: Vector2 in [Vector2(0.03, 0.215), Vector2(0.018, 0.196), Vector2(0.026, 0.178), Vector2(0.012, 0.16), Vector2(0.024, 0.135), Vector2(0.036, 0.122), Vector2(0.032, 0.1), Vector2(0.05, 0.088)]:
		var deep := sqrt(maxf(1.0 - (point.x / 0.128) ** 2 - ((point.y - 0.12) / 0.146) ** 2, 0.0)) * 0.128
		crack.append(Vector3(point.x, point.y, deep + (0.0 if point.y > 0.11 else 0.018)))
	tube(crack, 0.0022, "#1a0f0d r0.95", _head)
	tube([crack[2], crack[2] + Vector3(0.022, 0.004, -0.004), crack[2] + Vector3(0.036, -0.006, -0.011)], 0.0018, "#1a0f0d r0.95", _head)
	part(Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.016, 0.006), Vector2(0.02, 0.018), Vector2(0.004, 0.02)]), 0.004, Blocks.material("#6b4a38 r0.95")), crack[3] + Vector3(0.0, -0.002, 0.0005), _head)
