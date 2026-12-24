extends Prop
## A keeper's oilskin on its hook. It has not rained, and it is still dripping.

const DRIP_SECONDS := 3.4

var _drop: MeshInstance3D
var _coat: Node3D
var _wait := 1.0


func _ready() -> void:
	_coat = pivot(Vector3(0, 1.74, 0.12))
	var oil := "#c89a26 r0.28"
	var seam := "#8f6a16 r0.4"
	var parts: Array[Array] = [
		[KeepersKit.drape([Vector2(0.3, 0), Vector2(0.285, 0.12), Vector2(0.255, 0.35), Vector2(0.225, 0.6), Vector2(0.215, 0.75), Vector2(0.215, 0.9), Vector2(0.17, 0.99), Vector2(0.09, 1.04), Vector2(0.055, 1.07)], oil, Vector2(1.0, 0.42), 7, 0.24), Vector3(0, -1.13, 0)],
		[KeepersKit.drape([Vector2(0.075, 0), Vector2(0.115, 0.03), Vector2(0.13, 0.12), Vector2(0.1, 0.2), Vector2(0.03, 0.235)], oil, Vector2(1.0, 0.6), 5, 0.12, 24), KeepersKit.turned(Vector3(-24, 0, 0), Vector3(0, -0.13, 0.03))],
		[KeepersKit.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.03, 0.007), Vector2(0, 0.007)], "#3a2a18 r0.5", 10), KeepersKit.turned(Vector3(90, 0, 0), Vector3(0.6, 9, 0))],
	]
	for side: float in [-1.0, 1.0]:
		var sleeve := KeepersKit.drape([Vector2(0.066, 0), Vector2(0.062, 0.2), Vector2(0.066, 0.45), Vector2(0.07, 0.6), Vector2(0.03, 0.68)], oil, Vector2(1.0, 0.85), 4, 0.16, 20)
		parts.append([sleeve, KeepersKit.turned(Vector3(3, 0, side * 9), Vector3(side * 0.285, -0.84, 0.02))])
		parts.append([Blocks.rounded_mesh(Vector3(0.13, 0.05, 0.012), 0.005, seam), KeepersKit.turned(Vector3(-4, side * 14, 0), Vector3(side * 0.13, -0.68, 0.108))])
	parts.append([Blocks.rounded_mesh(Vector3(0.05, 0.92, 0.012), 0.005, seam), KeepersKit.turned(Vector3(-2.6, 0, 0), Vector3(0, -0.64, 0.112))])
	for i: int in 5:
		parts.append([Shapes.sphere(Vector3(0.022, 0.022, 0.012), Blocks.material("aq_brass"), 12), Vector3(0, -0.28 - i * 0.17, 0.107 + i * 0.0085)])
	parts.remove_at(2)
	part(KeepersKit.join(parts), Vector3.ZERO, _coat)
	# A cap on the next hook.
	part(KeepersKit.join([
		[KeepersKit.lathe([Vector2(0.105, 0), Vector2(0.115, 0.03), Vector2(0.125, 0.07), Vector2(0.09, 0.095), Vector2(0, 0.1)], "#1d3a4a r0.8", 28), KeepersKit.turned(Vector3(68, 0, 6), Vector3(0.32, 1.66, 0.06))],
		[KeepersKit.lathe([Vector2(0.1, 0), Vector2(0.152, -0.006), Vector2(0.152, 0), Vector2(0.1, 0.008)], "#10171b r0.25", 28), KeepersKit.turned(Vector3(68, 0, 6), Vector3(0.32, 1.66, 0.062))],
		[Shapes.sphere(Vector3(0.03, 0.03, 0.02), Blocks.material("aq_brass"), 12), Vector3(0.325, 1.655, 0.168)],
	]), Vector3.ZERO)
	var pool := lathe([Vector2(0.17, 0.0005), Vector2(0.15, 0.0025), Vector2(0, 0.0025)], Vector3(0.02, 0.001, 0.2), "#0c1a1c r0.02 a0.55")
	pool.scale = Vector3(1.5, 1, 0.95)
	_drop = ball(0.006, Vector3.ZERO, "#cfe6ea r0.03 a0.7")
	_drop.hide()
	var feel := handle("Feel the coat", Vector3(0.62, 1.15, 0.26), Vector3(0, 1.15, 0.14), _feel)
	feel.name = "Coat"
	var pocket := handle("Try on the cap", Vector3(0.3, 0.3, 0.2), Vector3(0.36, 1.68, 0.14), func(_player: Player) -> void:
		sound("click", Vector3(0.32, 1.66, 0.1), -16.0, 0.5)
		Captions.say(self, "It fits. The band inside is damp."))
	pocket.name = "Cap"


func _feel(_player: Player) -> void:
	sound("aquarium_plop", Vector3(0, 0.1, 0.2), -20.0, 1.6)
	Captions.say(self, "Still damp. It smells of open sea. In the pocket, one ticket for tomorrow.")
	var sway := create_tween().set_trans(Tween.TRANS_SINE)
	for angle: float in [0.05, -0.035, 0.02, 0.0]:
		sway.tween_property(_coat, "rotation:z", angle, 0.45)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = DRIP_SECONDS * randf_range(0.7, 1.4)
	if not KeepersKit.near(self, 6.0):
		return
	var from := Vector3(randf_range(-0.2, 0.2), 0.6, 0.2)
	_drop.position = from
	_drop.show()
	var fall := create_tween()
	fall.tween_property(_drop, "position:y", 0.01, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void:
		_drop.hide()
		sound("ice_drop", Vector3(from.x, 0, 0.2), -30.0, 0.55))
