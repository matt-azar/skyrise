extends Prop
## The way through to the other aisles. It is locked, and nobody left the key. Shake it, and
## the lamps in there go out one at a time, starting a long way off.

const EACH := 3.2 ## Meters between the lamps, as in files_far_aisle.gdshader.
const LAMPS := 14

var _view: ShaderMaterial
var _bars: Node3D
var _busy := false
var _times := 0


func _ready() -> void:
	const WIDE := 1.23
	const HIGH := 2.22
	_view = ShaderMaterial.new()
	_view.shader = load("res://game/props/secret_lab/files_far_aisle.gdshader") as Shader
	_view.set_shader_parameter("low", -HIGH / 2)
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE, HIGH)
	quad.material = _view
	part(quad, Vector3(0, HIGH / 2 + 0.005, 0.012)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bars = pivot(Vector3(0, 0, 0.085))
	var art := BowlingAssembly.new()
	var steel := "#6f6a58 r0.5 m0.5"
	for i: int in 8: # A folding gate, drawn across
		art.box(Vector3(0.016, HIGH, 0.022), Vector3((i - 3.5) * WIDE / 7.4, HIGH / 2, 0), steel)
	for i: int in 7:
		for j: int in 5:
			for way: float in [-1.0, 1.0]:
				art.box(Vector3(0.012, 0.47, 0.005), Vector3((i - 3.0) * WIDE / 7.4, 0.24 + j * 0.435, 0.012 * way), steel, Vector3(0, 0, way * 21.0))
	art.rounded(Vector3(0.09, 0.12, 0.05), 0.01, Vector3(0.5, 1.05, 0.03), "#b08d4a r0.35 m0.85")
	art.cylinder(0.011, 0.004, Vector3(0.5, 1.03, 0.057), "#1a1816 r0.6", Vector3(90, 0, 0), 12)
	art.lathe([Vector2(0.026, -0.004), Vector2(0.034, -0.004), Vector2(0.034, 0.004), Vector2(0.026, 0.004)], Vector3(0.5, 1.13, 0.03), "#a9adae r0.3 m0.85", Vector3(90, 0, 0), 18)
	part(art.build(), Vector3.ZERO, _bars)
	words("AISLES 3 TO 61", 0.105, Vector3(0, 2.57, 0.048), Color("2a231d"), "sign").shaded = true
	handle("Shake the gate", Vector3(WIDE, 1.5, 0.1), Vector3(0, 1.1, 0.13), _shake).name = "Gate"
	Blocks.light_from_probes(self)


func _shake(_player: Player) -> void:
	if _busy:
		sound("lab_files_gate", Vector3(0, 1.1, 0.1), -10.0, 1.1)
		return
	_busy = true
	_times += 1
	sound("lab_files_gate", Vector3(0, 1.1, 0.1), -4.0)
	var tween := create_tween()
	for i: int in 5:
		tween.tween_property(_bars, "position:x", 0.012 * (1 if i % 2 else -1), 0.06)
	tween.tween_property(_bars, "position:x", 0.0, 0.06)
	await get_tree().create_timer(1.3, false).timeout
	for i: int in range(LAMPS, 0, -1):
		_view.set_shader_parameter("lit", (i - 0.9) * EACH)
		sound("lab_files_lamp_far", Vector3(0, 1.5, -0.3), -26.0 + 18.0 * (1.0 - float(i) / LAMPS), 0.9 + 0.01 * i)
		await get_tree().create_timer(0.5 if i > 3 else 0.9, false).timeout
	Captions.say(self, "The nearest one goes out last." if _times == 1 else "It is quite dark. Something in there is being polite about it.")
	await get_tree().create_timer(3.2, false).timeout
	sound("lab_files_lamp_far", Vector3(0, 1.5, 0), -4.0, 0.8)
	_view.set_shader_parameter("lit", 99.0)
	_busy = false
