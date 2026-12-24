class_name TvControlCeiling
extends Prop
## The downlights in the control room's ceiling, on a dimmer.

const GROUP := &"tv_control_light"
const NAMES: Array[String] = ["off", "low", "medium", "bright"]
const ENERGY: Array[float] = [0.0, 0.45, 1.1, 2.4]
const SPOTS: Array[Vector2] = [
	Vector2(-2.6, -1.7), Vector2(0, -1.7), Vector2(2.6, -1.7), Vector2(-2.6, 0.7), Vector2(0, 0.7), Vector2(2.6, 0.7),
	Vector2(-2.6, 2.9), Vector2(0, 2.9), Vector2(2.6, 2.9),
]

var level := 1

var _lamps: Array[SpotLight3D] = []
var _glass: Array[MeshInstance3D] = []


func _ready() -> void:
	add_to_group(GROUP)
	for at: Vector2 in SPOTS:
		_glass.append(cylinder(0.075, 0.006, Vector3(at.x, 3.678, at.y), "#ffd9a0 r0.4"))
	for at: Vector2 in [Vector2(0, -0.4), Vector2(0, 2.6)]:
		var spot := SpotLight3D.new()
		spot.position = Vector3(at.x, 3.6, at.y)
		spot.rotation.x = -PI / 2.0
		spot.spot_angle = 62.0
		spot.spot_range = 4.2
		spot.light_color = Color("#ffd9a0")
		spot.light_specular = 0.2
		spot.light_bake_mode = Light3D.BAKE_DISABLED
		add_child(spot)
		_lamps.append(spot)
	set_level(level)


func set_level(now: int) -> void:
	level = now
	for spot: SpotLight3D in _lamps:
		spot.light_energy = ENERGY[now] * 1.6
		spot.visible = now > 0
	for disc: MeshInstance3D in _glass:
		disc.material_override = Blocks.material(["#4a4238 r0.4", "#ffd9a0 g0.5", "#ffd9a0 g1.4", "#ffe4b8 g3"][now])
