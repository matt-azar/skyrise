extends Prop
## A coin and a feather in a glass tube. Turn it over. With air in it the feather is
## late. Pump the air out and they land together.

const LONG := 1.0
const MIDDLE := Vector3(0, 0.66, 0)

var air := 1.0 # 1 is all of it, 0 none.
var pumping := false
## How long each took to land, the last time.
var coin_time := 0.0
var feather_time := 0.0

var _tube: Node3D
var _coin: MeshInstance3D
var _feather: Node3D
var _gauge: Node3D
var _coin_at := LONG
var _feather_at := LONG
var _coin_speed := 0.0
var _feather_speed := 0.0
var _side := 1.0 # Which end is up.
var _turning := 0.0
var _since := -1.0
var _pump: Interactable
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_tube = pivot(MIDDLE)
	var glass := cylinder(0.042, LONG + 0.06, Vector3.ZERO, "#dfe8e6 r0.05 a0.16", _tube)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]:
		cylinder(0.048, 0.03, Vector3(0, side * (LONG / 2.0 + 0.045), 0), "#b08a45 r0.28 m0.95", _tube)
	_coin = cylinder(0.012, 0.0025, Vector3.ZERO, "#b0713c r0.3 m0.9", _tube)
	_feather = pivot(Vector3.ZERO, _tube)
	var vane := part(Shapes.prism(PackedVector2Array([Vector2(-0.034, 0), Vector2(-0.012, 0.008), Vector2(0.018, 0.009), Vector2(0.034, 0.002), Vector2(0.018, -0.008), Vector2(-0.012, -0.007)]), 0.0012, Blocks.material("#f1ede0 r0.95")), Vector3.ZERO, _feather)
	vane.rotation.x = PI / 2.0
	_gauge = LabPhysicsKit.dial(self, "vacuum", 0.055, Vector3(0.42, 0.2, 0.085))
	var turner := handle("Turn the tube over", Vector3(0.16, 0.95, 0.14), MIDDLE + Vector3(0, 0.05, 0), func(_by: Player) -> void: turn_over())
	turner.name = "Tube"
	_pump = handle("Run the pump", Vector3(0.2, 0.24, 0.2), Vector3(0.42, 0.13, 0), func(_by: Player) -> void:
		pumping = not pumping
		sound("lab_physics_switch", Vector3(0.42, 0.1, 0.1), -8.0)
		if pumping:
			_hum.play()
		else:
			_hum.stop()
			if air < 0.9:
				sound("lab_physics_hiss", Vector3(0.42, 0.1, 0), -8.0)
		_pump.prompt = "Let the air in" if pumping else "Run the pump"
		set_process(true))
	_pump.name = "Pump"
	_hum = loop("loop_lab_physics_pump", Vector3(0.42, 0.1, 0), -14.0, 8.0)
	_coin_at = 0.0
	_feather_at = 0.0
	_show()
	set_process(false)


func capture() -> Variant:
	return {"air": snappedf(air, 0.01)}


func restore(state: Variant) -> void:
	air = clampf(float((state as Dictionary).get("air", 1.0)), 0.0, 1.0)
	_show()


func turn_over() -> void:
	if _turning > 0.0 or _since >= 0.0:
		return
	_turning = 0.45
	sound("lab_physics_slide", MIDDLE, -10.0)
	set_process(true)


func _process(delta: float) -> void:
	air = move_toward(air, 0.0 if pumping else 1.0, delta * (0.16 if pumping else 1.2))
	if pumping and not LabPhysicsKit.is_near(self, 6.0):
		pumping = false
		_hum.stop()
		_pump.prompt = "Run the pump"
	if _turning > 0.0:
		_turning -= delta
		if _turning <= 0.0:
			_side = -_side
			_coin_at = LONG
			_feather_at = LONG
			_coin_speed = 0.0
			_feather_speed = 0.0
			_since = 0.0
			coin_time = 0.0
			feather_time = 0.0
	elif _since >= 0.0:
		_since += delta
		# Drag grows with the air left and the square of the speed.
		_coin_speed += (9.81 - 0.12 * air * _coin_speed * _coin_speed) * delta
		_feather_speed += (9.81 - 26.0 * air * _feather_speed * absf(_feather_speed)) * minf(delta, 0.02)
		if _coin_at > 0.0:
			_coin_at -= _coin_speed * delta
			if _coin_at <= 0.0:
				coin_time = _since
				sound("lab_physics_clink", MIDDLE + Vector3(0, -LONG / 2.0, 0), -8.0, 1.3)
		if _feather_at > 0.0:
			_feather_at -= _feather_speed * delta
			if _feather_at <= 0.0:
				feather_time = _since
		_coin_at = maxf(_coin_at, 0.0)
		_feather_at = maxf(_feather_at, 0.0)
		if _coin_at == 0.0 and _feather_at == 0.0:
			_since = -1.0
	_show()
	if _since < 0.0 and _turning <= 0.0 and air == (0.0 if pumping else 1.0) and not pumping:
		set_process(false)


func _show() -> void:
	var turned := 1.0 - clampf(_turning / 0.45, 0.0, 1.0) if _turning > 0.0 else 0.0
	_tube.rotation.z = turned * PI + (0.0 if _side > 0.0 else PI)
	_coin.position = Vector3(0.012, _side * (_coin_at - LONG / 2.0 + 0.004), 0.004)
	_feather.position = Vector3(-0.004, _side * (_feather_at - LONG / 2.0 + 0.012), -0.004)
	_feather.rotation = Vector3(0, 0, 0.5 * sin(_feather_at * 26.0) * minf(_feather_at * 5.0, 1.0) * air)
	LabPhysicsKit.point(_gauge, (1.0 - air) * 29.9 / 30.0)
