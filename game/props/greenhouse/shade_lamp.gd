extends Prop
## An enamel lamp on a brass rod. It dims away when the greenhouse has its
## night. The origin is on the ceiling and the lamp hangs down by `drop`.

const SECONDS := 2.0
const GLOW := 2.6

## How bright its light is. The floor's baked light comes on top.
@export var energy := 0.9
@export var reach := 5.5
## From the ceiling to the rim of the shade.
@export var drop := 1.0
## Whether it lights the room, or only looks lit.
@export var light := true

var _lamp: OmniLight3D
var _bulb: StandardMaterial3D
var _tween: Tween


func _ready() -> void:
	var body := pivot(Vector3.ZERO)
	var low := -drop
	lathe([Vector2(0, -0.045), Vector2(0.02, -0.045), Vector2(0.03, -0.025), Vector2(0.06, -0.012), Vector2(0.065, 0), Vector2(0, 0)], Vector3.ZERO, GreenhouseParts.BRASS, body)
	tube([Vector3(0, -0.03, 0), Vector3(0, low + 0.25, 0)], 0.007, GreenhouseParts.BRASS, body)
	lathe([Vector2(0.02, 0.15), Vector2(0.034, 0.16), Vector2(0.036, 0.2), Vector2(0.028, 0.225), Vector2(0.014, 0.235), Vector2(0.012, 0.26), Vector2(0, 0.262)], Vector3(0, low, 0), GreenhouseParts.BRASS, body)
	# The shade: green outside, cream inside, with a brass rim.
	lathe([Vector2(0.222, 0.004), Vector2(0.215, 0.03), Vector2(0.18, 0.085), Vector2(0.11, 0.13), Vector2(0.05, 0.155), Vector2(0.03, 0.17)], Vector3(0, low, 0), GreenhouseParts.IRON, body)
	lathe([Vector2(0.028, 0.164), Vector2(0.048, 0.15), Vector2(0.107, 0.125), Vector2(0.176, 0.081), Vector2(0.211, 0.028), Vector2(0.218, 0.004)], Vector3(0, low, 0), GreenhouseParts.CREAM, body)
	var rim := tube(GreenhouseParts.circle(0.22, 32), 0.005, GreenhouseParts.BRASS, body)
	rim.position.y = low + 0.004
	rim.rotation.x = PI / 2.0
	for i: int in 4: # A leaf cut in brass on each quarter of the shade.
		var turn := pivot(Vector3(0, low, 0), body)
		turn.rotation.y = TAU * i / 4.0
		var leaf := ball(0.02, Vector3(0, 0.112, 0.152), GreenhouseParts.BRASS, turn)
		leaf.scale = Vector3(0.55, 0.16, 1.5)
		leaf.rotation.x = 0.62
	GreenhouseParts.join(body, "shade lamp %.2f" % drop).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	var bulb := ball(0.043, Vector3(0, low + 0.075, 0), "#ffd9a0 g2.5")
	_bulb = Blocks.paint("#ffd9a0 g2.5").duplicate() as StandardMaterial3D
	bulb.material_override = _bulb
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if light:
		_lamp = lamp(Vector3(0, low - 0.02, 0), GreenhouseParts.WARM, energy, reach)
	var garden := Garden.of(self)
	GreenhouseClimate.of(self)
	garden.changed.connect(func(key: StringName) -> void:
		if key == &"night":
			_dim(0.0 if garden.value(key, false) else 1.0))
	_shine(0.0 if garden.value(&"night", false) else 1.0)


func _dim(wanted: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_shine, 1.0 - wanted, wanted, SECONDS).set_trans(Tween.TRANS_SINE)


func _shine(amount: float) -> void:
	_bulb.emission_energy_multiplier = maxf(GLOW * amount, 0.015)
	_bulb.albedo_color = Color("ffd9a0").darkened(0.7 * (1.0 - amount))
	if _lamp != null:
		_lamp.light_energy = energy * amount
		_lamp.visible = amount > 0.0
