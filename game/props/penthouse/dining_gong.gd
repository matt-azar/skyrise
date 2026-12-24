extends PenthouseKitchenProp
## The dinner gong. When it has been struck, one chair is left a little way out.

const CHAIRS := &"penthouse_ivys_chair"

var _disc: Node3D
var _mallet: Node3D
var _swing := 0.0
var _time := 0.0


func _ready() -> void:
	_disc = pivot(Vector3(0, 1.36, 0))
	show_mesh(PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0, -0.004), Vector2(0.27, -0.01), Vector2(0.28, -0.035), Vector2(0.285, -0.035), Vector2(0.275, -0.006), Vector2(0.24, 0.0), Vector2(0.085, 0.008), Vector2(0.07, 0.019), Vector2(0, 0.022)], "#a8742c r0.34 m0.9", 48), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, -0.34, 0))],
		[PenthouseLarder.turned([Vector2(0.18, 0.0044), Vector2(0.175, 0.0056), Vector2(0.17, 0.0046)], "#5a3a18 r0.5 m0.8", 48), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, -0.34, 0))],
		[PenthouseLarder.bent([Vector3(-0.14, 0, -0.01), Vector3(-0.14, -0.1, -0.01)], 0.004, "#7a2a22 r0.9", 6), Vector3.ZERO], [PenthouseLarder.bent([Vector3(0.14, 0, -0.01), Vector3(0.14, -0.1, -0.01)], 0.004, "#7a2a22 r0.9", 6), Vector3.ZERO]]), Vector3.ZERO, _disc)
	_mallet = pivot(Vector3(0.44, 0.98, 0.06))
	show_mesh(PenthouseLarder.gather([
		[PenthouseLarder.disc(0.009, 0.32, "#3a2416 r0.4"), Vector3(0, -0.12, 0)], [PenthouseLarder.slab(Vector3(0.075, 0.075, 0.075), 0.03, "#7a3420 r0.95"), Vector3(0, -0.3, 0)],
		[PenthouseLarder.disc(0.012, 0.02, "pent_brass"), Vector3(0, 0.04, 0)]]), Vector3.ZERO, _mallet)
	handle("Strike the gong", Vector3(0.62, 0.66, 0.14), Vector3(0, 1.02, 0.03), func(_player: Player) -> void: _strike())
	set_process(false)


func _strike() -> void:
	sound("penthouse_kitchen_gong", Vector3(0, 1.0, 0), 0.0, randf_range(0.98, 1.01))
	var hit := create_tween()
	hit.tween_property(_mallet, "transform", Transform3D(Basis(Vector3.BACK, 1.3), Vector3(0.36, 1.1, 0.12)), 0.08)
	hit.tween_property(_mallet, "transform", Transform3D(Basis.IDENTITY, Vector3(0.44, 0.98, 0.06)), 0.5).set_trans(Tween.TRANS_SINE)
	_swing = 0.2
	set_process(true)
	get_tree().call_group(CHAIRS, &"expect")


func _process(delta: float) -> void:
	_time += delta
	_swing *= exp(-0.55 * delta)
	_disc.rotation.x = -sin(_time * 4.2) * _swing
	if _swing < 0.004:
		_disc.rotation.x = 0.0
		set_process(false)
