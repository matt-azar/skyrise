extends Prop
## The barber's shelf: a strop, a bottle of tonic and hot towels, all in use lately.

var _strop: Node3D
var _bottle: Node3D
var _uses := 0


func _ready() -> void:
	_strop = pivot(Vector3(-0.72, 1.28, 0.2))
	box(Vector3(0.07, 0.62, 0.008), Vector3(0, -0.31, 0), "#4a2618 r0.4", _strop)
	box(Vector3(0.075, 0.05, 0.014), Vector3(0, -0.64, 0), "brass", _strop)
	handle("Strop the razor", Vector3(0.16, 0.7, 0.14), Vector3(-0.72, 0.98, 0.2), func(_player: Player) -> void:
		sound("subway_strop", _strop.position, -4.0)
		var swing := create_tween().set_trans(Tween.TRANS_SINE)
		swing.tween_property(_strop, ^"rotation:x", -0.2, 0.2)
		swing.tween_property(_strop, ^"rotation:x", 0.0, 0.3)
		Captions.say(self, "It was sharp already."))
	_bottle = pivot(Vector3(0.1, 0.945, 0.12))
	lathe([Vector2(0, 0), Vector2(0.035, 0), Vector2(0.035, 0.12), Vector2(0.012, 0.16), Vector2(0.012, 0.19), Vector2(0, 0.19)], Vector3.ZERO, "#3a6a48 r0.12", _bottle)
	words("No. 9", 0.03, Vector3(0, 0.065, 0.037), Color("efe2bc"), "serif_bold", _bottle)
	handle("Try the hair tonic", Vector3(0.14, 0.26, 0.14), Vector3(0.1, 1.04, 0.12), func(_player: Player) -> void:
		_uses += 1
		sound("subway_hair_tonic", _bottle.position, -6.0)
		var shake := create_tween()
		shake.tween_property(_bottle, ^"rotation:z", 0.6, 0.15)
		shake.tween_property(_bottle, ^"rotation:z", 0.0, 0.3)
		Captions.say(self, ["Bay rum and cloves.", "Bay rum, cloves, and a little rain.", "That is somebody else's head you can smell."][mini(_uses - 1, 2)]))
	for i: int in 3:
		var towel := cylinder(0.045, 0.28, Vector3(0.62, 0.995 + 0.085 * (i / 2), 0.1 + 0.1 * (i % 2)), "#ece6d8 r0.95")
		towel.rotation.z = PI / 2.0
	handle("Take a towel", Vector3(0.36, 0.26, 0.3), Vector3(0.62, 1.04, 0.14), func(_player: Player) -> void:
		sound("subway_brush", Vector3(0.6, 1.0, 0.1), -12.0, 0.7)
		Captions.say(self, "Hot. You press it to your face for a moment, and put it back."))
