extends Prop
## The lamp over the table, on a long cord. It can be pulled down, and swings for a while.
## The origin is at the ceiling.

const LOW := -1.02

var on := true

var _arm: Node3D
var _lamp: OmniLight3D
var _bulb: MeshInstance3D
var _use: Interactable
var _swing := 0.05
var _clock := 0.0


func _ready() -> void:
	remember()
	lathe([Vector2(0, -0.04), Vector2(0.03, -0.04), Vector2(0.065, -0.012), Vector2(0.065, 0), Vector2(0, 0)], Vector3.ZERO, "#e9ebe5 r0.4")
	_arm = pivot(Vector3.ZERO)
	tube([Vector3(0, LOW + 0.2, 0), Vector3.ZERO], 0.004, "#2a2d2e r0.7", _arm)
	lathe([Vector2(0.3, 0), Vector2(0.302, 0.006), Vector2(0.24, 0.1), Vector2(0.12, 0.17), Vector2(0.04, 0.2), Vector2(0, 0.205)], Vector3(0, LOW, 0), "#c8862a r0.35", _arm)
	lathe([Vector2(0, 0.198), Vector2(0.04, 0.193), Vector2(0.118, 0.163), Vector2(0.236, 0.094), Vector2(0.297, 0.002)], Vector3(0, LOW, 0), "#f4e2b8 r0.6 g0.35", _arm)
	_bulb = ball(0.055, Vector3(0, LOW + 0.07, 0), "#ffe0a8 g3", _arm)
	tube([Vector3(0.1, LOW + 0.02, 0), Vector3(0.1, LOW - 0.13, 0)], 0.002, "#e9ebe5 r0.5", _arm)
	ball(0.012, Vector3(0.1, LOW - 0.14, 0), "#d2571e r0.4", _arm)
	_lamp = lamp(Vector3(0, LOW - 0.06, 0), Color("ffcf90"), 1.5, 4.6, _arm)
	_lamp.light_bake_mode = Light3D.BAKE_DISABLED
	_use = handle("Turn off the lamp", Vector3(0.6, 0.36, 0.6), Vector3(0, LOW + 0.02, 0), func(_player: Player) -> void:
		_show(not on)
		sound("click", Vector3(0, LOW, 0), -8.0)
		_swing = 0.11
		set_process(true), _arm)
	_show(on)


func _process(delta: float) -> void:
	_clock += delta
	_swing *= exp(-0.16 * delta)
	_arm.rotation = Vector3(sin(_clock * 0.95) * _swing, 0, cos(_clock * 0.95) * _swing * 0.6) # A cord this long takes six seconds here.
	if _swing < 0.004:
		set_process(false)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_show(bool(state))


func _show(now: bool) -> void:
	on = now
	_lamp.visible = on
	_bulb.visible = on
	_use.prompt = "Turn off the lamp" if on else "Turn on the lamp"
