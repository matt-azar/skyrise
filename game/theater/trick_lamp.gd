class_name TrickLamp
extends Prop
## A studio lamp on a wheeled stand. It can be switched and swung, and the film
## remembers how it was lit in every frame.
##
## It throws its light toward +Z. The stand comes from the prop's boxes.

const GROUP := &"trick_lamp"
const HIGH := 1.86
const SWINGS: Array[float] = [0.0, 0.35, 0.7, -0.7, -0.35]

## 0 or 1, so the film can tell them apart.
@export var number := 0
@export var tilt := -14.0

var on := true
var swing := 0 # Which of SWINGS.

var _head: Node3D
var _beam: SpotLight3D
var _face: StandardMaterial3D
var _switch: Interactable
var _tween: Tween


func _init() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	_head = pivot(Vector3(0, HIGH, 0))
	var drum := pivot(Vector3.ZERO, _head)
	drum.rotation.x = -deg_to_rad(tilt)
	var iron := TrickModel.new()
	const PAINT := "#2a2f2b"
	iron.lathe([Vector2(0, -0.2), Vector2(0.1, -0.19), Vector2(0.15, -0.15), Vector2(0.155, 0.1), Vector2(0.172, 0.11), Vector2(0.172, 0.15), Vector2(0.15, 0.15), Vector2(0.14, 0.12)],
			Vector3.ZERO, PAINT, Vector3(PI / 2.0, 0, 0), TrickModel.METAL, 28)
	for i: int in 5: # Cooling fins.
		iron.rod(0.325, 0.008, Vector3(0, 0, -0.12 + i * 0.032), PAINT, Vector3(PI / 2.0, 0, 0), TrickModel.METAL)
	iron.rounded(Vector3(0.12, 0.08, 0.16), 0.02, Vector3(0, 0.175, -0.05), PAINT, Vector3.ZERO, TrickModel.METAL)
	for side: float in [-1.0, 1.0]: # Barn doors.
		iron.box(Vector3(0.006, 0.28, 0.2), Vector3(side * 0.215, 0, 0.235), PAINT, Vector3(0, side * 0.5, 0), TrickModel.METAL)
		iron.box(Vector3(0.28, 0.006, 0.16), Vector3(0, side * 0.205, 0.215), PAINT, Vector3(-side * 0.55, 0, 0), TrickModel.METAL)
		iron.rod(0.05, 0.03, Vector3(side * 0.175, 0, -0.02), "#b78a48", Vector3(0, 0, PI / 2.0), TrickModel.METAL)
	iron.lathe([Vector2(0.172, 0.118), Vector2(0.168, 0.156), Vector2(0.158, 0.156), Vector2(0.145, 0.118)], Vector3.ZERO, "#b78a48", Vector3(PI / 2.0, 0, 0), TrickModel.METAL, 28)
	iron.bar(Vector3(0, -0.1, -0.2), Vector3(0, -0.17, -0.34), 0.022, "#5a3a24") # Its handle.
	iron.put(drum)
	var fork := TrickModel.new()
	fork.tube([Vector3(-0.19, 0, 0), Vector3(-0.19, -0.13, 0), Vector3(-0.14, -0.21, 0), Vector3(0.14, -0.21, 0), Vector3(0.19, -0.13, 0), Vector3(0.19, 0, 0)], 0.011, "#b78a48", TrickModel.METAL)
	fork.put(_head)
	_face = StandardMaterial3D.new()
	_face.albedo_color = Color(0.75, 0.72, 0.64)
	_face.roughness = 0.2
	_face.emission_enabled = true
	_face.emission = Color(1.0, 0.84, 0.6)
	for ring: int in 4: # The stepped lens.
		var glass := CylinderMesh.new()
		glass.top_radius = 0.142 - ring * 0.034
		glass.bottom_radius = glass.top_radius + 0.008
		glass.height = 0.014
		glass.radial_segments = 28
		glass.rings = 0
		glass.material = _face
		part(glass, Vector3(0, 0, 0.122 + ring * 0.011), drum).rotation.x = PI / 2.0
		var groove := TorusMesh.new()
		groove.outer_radius = glass.top_radius + 0.005
		groove.inner_radius = groove.outer_radius - 0.005
		groove.rings = 28
		groove.ring_segments = 4
		groove.material = Blocks.material("#8a5a2c r0.3 g0.7")
		part(groove, Vector3(0, 0, 0.129 + ring * 0.011), drum).rotation.x = PI / 2.0
	_beam = SpotLight3D.new()
	_beam.position.z = 0.2
	_beam.rotation.y = PI
	_beam.light_color = Color(1.0, 0.86, 0.66)
	_beam.spot_range = 5.5
	_beam.spot_angle = 34.0
	_beam.spot_angle_attenuation = 0.8
	_beam.spot_attenuation = 0.6
	_beam.light_specular = 0.35
	_beam.light_bake_mode = Light3D.BAKE_DISABLED
	_beam.distance_fade_enabled = true
	_beam.distance_fade_begin = 18.0
	_beam.distance_fade_length = 4.0
	drum.add_child(_beam)
	_switch = handle("Switch the lamp off", Vector3(0.24, 0.3, 0.24), Vector3(0, 1.2, 0), func(_by: Player) -> void: flip())
	handle("Swing the lamp", Vector3(0.44, 0.46, 0.5), Vector3(0, HIGH, 0), func(_by: Player) -> void: swing_on())
	show_as(on, SWINGS[swing])
	Blocks.light_from_probes(self)


func flip() -> void:
	on = not on
	sound("breaker" if on else "switch", Vector3(0, 1.2, 0), -9.0)
	show_as(on, SWINGS[swing])
	_note()


func swing_on() -> void:
	swing = (swing + 1) % SWINGS.size()
	sound("creak", Vector3(0, HIGH, 0), -16.0, 1.5)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_head, "rotation:y", SWINGS[swing], 0.5).set_trans(Tween.TRANS_SINE)
	_note()


func capture() -> Array:
	return [on, swing]


func restore(state: Array) -> void:
	on = state[0]
	swing = posmod(int(state[1]), SWINGS.size())
	show_as(on, SWINGS[swing])


## How it looked in a frame of film. It does not change what the player set.
func show_as(lit: bool, angle: float) -> void:
	if _switch == null: # The set was ready first.
		return
	if _tween != null:
		_tween.kill()
	_head.rotation.y = angle
	_beam.light_energy = 3.2 if lit else 0.0
	_beam.visible = lit
	_face.emission_energy_multiplier = 1.5 if lit else 0.0
	_switch.prompt = "Switch the lamp off" if on else "Switch the lamp on"


func _note() -> void:
	var stage := TrickSet.of(self)
	if stage != null:
		stage.note_lamp(number, on, SWINGS[swing])
