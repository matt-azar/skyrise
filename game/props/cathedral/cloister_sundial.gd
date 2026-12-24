extends Prop
## A sundial that has not seen the sun since 1911. A lantern on an iron arm can be swung round it, and
## then it tells whatever time the player likes.

const FIRST := 6
const HOURS := 13

var hour := 9

var _arm: Node3D
var _shadow: Node3D
var _light: OmniLight3D


func _ready() -> void:
	remember()
	var plate := BowlingAssembly.new()
	plate.cylinder(0.215, 0.008, Vector3(0, 0.954, 0), "#8a6f3e r0.45 m0.8", Vector3.ZERO, 40)
	for i: int in HOURS:
		var a := _angle(FIRST + i)
		plate.box(Vector3(0.004, 0.002, 0.045 if i % 3 else 0.07), Vector3(-sin(a) * 0.17, 0.959, -cos(a) * 0.17), "#2a2118 r0.8", Vector3(0, rad_to_deg(a), 0))
	plate.prism(PackedVector2Array([Vector2(-0.085, 0), Vector2(0.075, 0), Vector2(0.075, 0.12)]), 0.006, Vector3(0, 0.958, 0.0), "#7a6236 r0.4 m0.85", Vector3(0, -90, 0))
	part(plate.build(), Vector3.ZERO)
	_shadow = pivot(Vector3(0, 0.9605, 0.06))
	box(Vector3(0.012, 0.001, 0.19), Vector3(0, 0, -0.1), "#17110c r1", _shadow)
	_arm = pivot(Vector3(0, 0, 0))
	var iron := BowlingAssembly.new()
	iron.tube([Vector3(0, 0.62, 0.1), Vector3(0, 0.66, 0.3), Vector3(0, 0.95, 0.42), Vector3(0, 1.26, 0.42), Vector3(0, 1.32, 0.38), Vector3(0, 1.3, 0.33)], 0.009, CathedralCloister.IRON)
	iron.lathe([Vector2(0.118, 0), Vector2(0.13, 0), Vector2(0.13, 0.03), Vector2(0.118, 0.03)], Vector3(0, 0.605, 0), CathedralCloister.IRON)
	iron.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.05, 0.012), Vector2(0, 0.012)], Vector3(0, 1.13, 0.33), CathedralCloister.IRON)
	iron.lathe([Vector2(0, 0), Vector2(0.05, 0.002), Vector2(0.012, 0.05), Vector2(0, 0.05)], Vector3(0, 1.245, 0.33), CathedralCloister.IRON)
	for i: int in 4:
		var a := i * PI / 2.0 + PI / 4.0
		iron.tube([Vector3(cos(a) * 0.042, 1.14, 0.33 + sin(a) * 0.042), Vector3(cos(a) * 0.042, 1.248, 0.33 + sin(a) * 0.042)], 0.003, CathedralCloister.IRON, 5)
	iron.cylinder(0.013, 0.05, Vector3(0, 1.167, 0.33), "#e8dcbd r0.55")
	part(iron.build(), Vector3.ZERO, _arm)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.008, 0.01), Vector2(0.006, 0.02), Vector2(0, 0.04)]), Blocks.material("#ffc477 g3"), 8), Vector3(0, 1.195, 0.33), _arm)
	_light = lamp(Vector3(0, 1.22, 0.33), Color("ffb56b"), 0.5, 2.6, _arm)
	handle("Move the lantern", Vector3(0.6, 0.85, 0.6), Vector3(0, 1.0, 0), _move)
	handle("Read the motto", Vector3(0.42, 0.42, 0.42), Vector3(0, 0.3, 0), func(_player: Player) -> void:
		Captions.say(self, "Cut round the foot: NO SUN, NO OPINION."))
	_show(true)


static func _angle(at: int) -> float:
	return deg_to_rad((12 - at) * 15.0)


func _move(_player: Player) -> void:
	hour = FIRST + (hour - FIRST + 1) % HOURS
	_show(false)
	sound("creak", Vector3(0, 0.7, 0), -20.0, 1.6)
	var words_ := "noon" if hour == 12 else "%d in the morning" % hour if hour < 12 else "%d in the afternoon" % (hour - 12)
	Captions.say(self, "It is %s, if you say so." % words_, 2.5)


func _show(at_once: bool) -> void:
	var a := _angle(hour)
	if at_once:
		_arm.rotation.y = a
		_shadow.rotation.y = a
		return
	var turn := create_tween().set_parallel()
	var whole := roundf((_arm.rotation.y - a) / TAU) * TAU + a
	turn.tween_property(_arm, ^"rotation:y", whole, 0.7).set_trans(Tween.TRANS_SINE)
	turn.tween_property(_shadow, ^"rotation:y", whole, 0.7).set_trans(Tween.TRANS_SINE)


func capture() -> Dictionary:
	return {"hour": hour}


func restore(state: Dictionary) -> void:
	hour = clampi(int(state.get("hour", hour)), FIRST, FIRST + HOURS - 1)
	_show(true)
