class_name RomeStreetMill
extends Prop
## The baker's mill, pushed round by its bar. The donkey has the day off.

const FULL := 6

var turned := 0

var _stone: Node3D
var _flour: MeshInstance3D
var _busy := false


func _ready() -> void:
	remember()
	_stone = pivot(Vector3(0, 0.62, 0))
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.34, 0), Vector2(0.36, 0.02), Vector2(0.17, 0.3), Vector2(0.17, 0.36), Vector2(0.33, 0.64), Vector2(0.3, 0.64), Vector2(0.12, 0.35), Vector2(0, 0.35)], Vector3.ZERO, "#5d5852 r0.95", Vector3.ZERO, 28)
	for side: float in [-1.0, 1.0]:
		made.rounded(Vector3(0.62, 0.075, 0.075), 0.012, Vector3(side * 0.44, 0.33, 0), "rome_timber_moving")
	made.cylinder(0.21, 0.02, Vector3(0, 0.55, 0), "#c9a25c r0.95")
	# Iron hoops at the lips and the waist, the sockets the bar is wedged in, a pin at each end
	# to push by, and grain heaped in the mouth.
	for hoop: Vector2 in [Vector2(0.36, 0.01), Vector2(0.176, 0.3), Vector2(0.176, 0.345), Vector2(0.326, 0.615)] as Array[Vector2]:
		made.lathe([Vector2(hoop.x - 0.012, 0), Vector2(hoop.x + 0.01, 0.004), Vector2(hoop.x + 0.01, 0.022), Vector2(hoop.x - 0.012, 0.026)], Vector3(0, hoop.y, 0), "#3a3632 r0.5 m0.6", Vector3.ZERO, 28)
	for side: float in [-1.0, 1.0]:
		made.rounded(Vector3(0.09, 0.13, 0.14), 0.014, Vector3(side * 0.21, 0.33, 0), "#4d4843 r0.95")
		made.cylinder(0.028, 0.02, Vector3(side * 0.212, 0.402, 0), "#3a3632 r0.5 m0.6")
		made.cylinder(0.022, 0.17, Vector3(side * 0.71, 0.34, 0), "rome_timber_moving")
	for i: int in 34:
		var far := 0.17 * sqrt(i / 34.0)
		made.rounded(Vector3(0.022, 0.012, 0.012), 0.005, Vector3(cos(i * 2.4) * far, 0.562 + 0.03 * (1.0 - far / 0.17), sin(i * 2.4) * far), ["#d9b46a r0.9", "#b98f48 r0.9"][i % 2])
	part(made.build(), Vector3.ZERO, _stone)
	_flour = MeshInstance3D.new()
	_flour.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.38, 0), Vector2(0.47, 0.045), Vector2(0.56, 0.0)]), Blocks.material("#e6dcc6 r1"), 28)
	_flour.position.y = 0.365
	add_child(_flour)
	handle("Push the mill round", Vector3(1.1, 0.5, 1.1), Vector3(0, 0.95, 0), func(_player: Player) -> void: push())
	_show()


func push() -> void:
	if _busy:
		return
	_busy = true
	turned += 1
	sound("rome_street_mill", Vector3(0, 0.6, 0), -5.0)
	var tween := create_tween()
	tween.tween_property(_stone, "rotation:y", _stone.rotation.y - PI * 0.5, 1.5).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		_busy = false
		_show())
	if turned % FULL == 0:
		Captions.say(self, "That is enough flour for a loaf.")


func _show() -> void:
	_flour.scale.y = 0.2 + 0.3 * (turned % FULL)


func capture() -> Variant:
	return turned


func restore(state: Variant) -> void:
	turned = int(state)
	_show()
