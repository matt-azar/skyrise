extends RadioFoley
## A thunder sheet: hanging steel with a grip at its foot. Shaken again while it
## still moves, it cracks instead of rolling.

const DROP := 1.5
const WIDTH := 0.84
const TOP := 1.98

var energy := 0.0

var _steel: ShaderMaterial
var _grip: Node3D
var _phase := 0.0


func effects() -> PackedStringArray:
	return ["thunder:roll", "thunder:crack"]


func _ready() -> void:
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = Vector2(WIDTH, DROP)
	sheet.subdivide_width = 10
	sheet.subdivide_depth = 26
	sheet.center_offset = Vector3(0, -DROP / 2.0, 0)
	_steel = ShaderMaterial.new()
	_steel.shader = load("res://game/props/radio/foley_sheet.gdshader") as Shader
	_steel.set_shader_parameter(&"drop", DROP)
	sheet.material = _steel
	part(sheet, Vector3(0, TOP, 0))
	_grip = pivot(Vector3(0, TOP - DROP + 0.02, 0))
	rounded(Vector3(0.44, 0.05, 0.04), 0.018, Vector3.ZERO, "radio_walnut", _grip)
	for x: float in [-0.16, 0.16]:
		cylinder(0.011, 0.05, Vector3(x, 0, 0), "#b08a42 r0.3 m0.9", _grip).rotation.x = PI / 2.0
	fuse(_grip)
	handle("Shake the thunder sheet", Vector3(0.9, 1.5, 0.24), Vector3(0, 1.22, 0), func(_player: Player) -> void:
		try_out("thunder:crack" if energy > 0.45 else "thunder:roll"))
	add_card(Vector3(0.0, 2.13, 0.04))
	set_process(false)


func perform(effect: String) -> void:
	super(effect)
	var hard := effect == "thunder:crack"
	energy = 1.0 if hard else maxf(energy, 0.62)
	sound("radio_thunder_crack" if hard else "radio_thunder_roll", Vector3(0, 1.2, 0), 2.0, randf_range(0.94, 1.05))
	set_process(true)


func _process(delta: float) -> void:
	_phase += delta * (15.0 + 8.0 * energy)
	energy *= exp(-delta * 0.85)
	if energy < 0.015:
		energy = 0.0
		set_process(false)
	var amount := energy * 0.17
	_steel.set_shader_parameter(&"amount", amount)
	_steel.set_shader_parameter(&"phase", _phase)
	var wave := 8.0 - _phase
	_grip.position.z = amount * (sin(wave) * 0.6 + sin(wave * 1.9) * 0.28)
	_grip.rotation.y = -amount * 1.3 * cos(_phase * 0.63)
