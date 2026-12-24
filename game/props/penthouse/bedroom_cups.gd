extends PenthouseRoom
## Breakfast for two, one half of it eaten.

var _sips := 0
var _cover: Node3D


func _ready() -> void:
	var level := cylinder(0.031, 0.002, Vector3(-0.22, 0.045, 0.06), "#4a2a14 r0.1")
	handle("Sip the coffee", Vector3(0.12, 0.1, 0.12), Vector3(-0.22, 0.04, 0.06), func(_player: Player) -> void:
		sound("slurp", Vector3(-0.2, 0.05, 0.06), -14.0, 1.1)
		_sips += 1
		Captions.say(self, ["Still hot.", "Still hot, and no lower.", "You could do this all night. The cup doesn't mind."][mini(_sips, 3) - 1])
		create_tween().tween_property(level, "position:y", 0.045, 0.6).from(0.042))
	handle("Turn up the other cup", Vector3(0.12, 0.1, 0.12), Vector3(0.22, 0.04, -0.06), func(_player: Player) -> void:
		sound(S + "glass", Vector3(0.22, 0.05, -0.06), -14.0)
		Captions.say(self, "Clean underneath. It is Ivy's."))
	handle("Lift the cover", Vector3(0.2, 0.14, 0.2), Vector3(0, 0.06, -0.18), _lift)
	_cover = pivot(Vector3(0, 0.014, -0.18))
	lathe([Vector2(0.095, 0), Vector2(0.09, 0.035), Vector2(0.065, 0.065), Vector2(0.02, 0.08), Vector2(0.008, 0.085), Vector2(0.012, 0.1), Vector2(0, 0.105)], Vector3.ZERO, "pent_brass", _cover)


func _lift(_player: Player) -> void:
	sound(S + "glass", _cover.position, -12.0, 0.7)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_cover, "position", Vector3(0.0, 0.17, -0.2), 0.35)
	tween.tween_callback(func() -> void: Captions.say(self, "Two pieces of toast. One has a bite out of it."))
	tween.tween_interval(1.8)
	tween.tween_property(_cover, "position", Vector3(0, 0.014, -0.18), 0.35)
