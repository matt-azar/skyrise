extends Prop
## The barber's back bar: a strop, a bottle of tonic, hot towels and a basin.

var _strop: Node3D
var _bottle: Node3D


func _ready() -> void:
	_strop = pivot(Vector3(-0.92, 0.86, 0.245))
	box(Vector3(0.07, 0.62, 0.008), Vector3(0, -0.31, 0), "#4a2618 r0.4", _strop)
	box(Vector3(0.075, 0.05, 0.014), Vector3(0, -0.64, 0), "brass", _strop)
	handle("Strop the razor", Vector3(0.16, 0.7, 0.14), Vector3(-0.92, 0.55, 0.25), func(_player: Player) -> void:
		sound("subway_strop", _strop.position, -4.0)
		var swing := create_tween().set_trans(Tween.TRANS_SINE)
		swing.tween_property(_strop, ^"rotation:x", -0.2, 0.2)
		swing.tween_property(_strop, ^"rotation:x", 0.0, 0.3)
		Captions.say(self, "The razor is sharp."))
	cylinder(0.012, 0.05, Vector3(-0.92, 0.865, 0.235), "brass").rotation.x = PI / 2.0
	_bottle = pivot(Vector3(-0.52, 0.91, 0.06))
	lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.004), Vector2(0.036, 0.115), Vector2(0.03, 0.135), Vector2(0.013, 0.155), Vector2(0.012, 0.185), Vector2(0.016, 0.187), Vector2(0.016, 0.195), Vector2(0, 0.195)], Vector3.ZERO, "#3a6a48 r0.12", _bottle)
	lathe([Vector2(0, 0), Vector2(0.011, 0), Vector2(0.014, 0.012), Vector2(0.008, 0.026), Vector2(0, 0.028)], Vector3(0, 0.195, 0), "#c9b98f r0.4", _bottle)
	lathe([Vector2(0.0365, 0), Vector2(0.0365, 0.06)], Vector3(0, 0.035, 0), "#e6d8b4 r0.8", _bottle)
	words("No. 9", 0.03, Vector3(0, 0.065, 0.0375), Color("5a1c18"), "serif_bold", _bottle)
	handle("Try the hair tonic", Vector3(0.14, 0.26, 0.14), Vector3(-0.52, 1.01, 0.06), func(_player: Player) -> void:
		sound("subway_hair_tonic", _bottle.position, -6.0)
		var shake := create_tween()
		shake.tween_property(_bottle, ^"rotation:z", 0.6, 0.15)
		shake.tween_property(_bottle, ^"rotation:z", 0.0, 0.3)
		Captions.say(self, "Bay rum and cloves."))
	handle("Take a towel", Vector3(0.36, 0.22, 0.3), Vector3(0.78, 1.0, 0.1), func(_player: Player) -> void:
		sound("subway_brush", Vector3(0.78, 1.0, 0.1), -12.0, 0.7)
		Captions.say(self, "A hot towel."))
	var water := cylinder(0.006, 0.055, Vector3(-0.105, 0.905, -0.07), "#cfe0e4 r0.05 a0.5")
	water.visible = false
	handle("Run the tap", Vector3(0.36, 0.14, 0.22), Vector3(0, 0.96, -0.1), func(_player: Player) -> void:
		water.visible = not water.visible
		sound("subway_pour", water.position, -10.0))
