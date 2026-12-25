class_name AirportQuiet
extends Prop
## The quiet room. The terminal's sounds fade away inside. The window is a lit sheet
## of glass, and the dial under it chooses what time of day is behind it.

const SKIES: Array = [
	["Dawn", "#2f3f63", "#f0b592", 0.9], ["Noon", "#6fa3cf", "#dcebf2", 1.3], ["Dusk", "#23304f", "#a88a8f", 0.6], ["Night", "#060912", "#141d30", 0.35], ["Overcast", "#101a2c", "#33445c", 0.5],
]

@export var size := Vector3(2.8, 3.0, 3.9)

var sky := 2

var _glass: ShaderMaterial
var _dial: Node3D
var _light: OmniLight3D
var _was: Array = SKIES[2]
var _blend := 1.0
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	var back := -size.z / 2.0 + 0.02
	var weld := Office80Weld.new()
	for side: float in [-1.0, 1.0]:
		weld.box(Vector3(0.06, 1.56, 0.06), Vector3(side * 0.53, 1.75, back + 0.03), "airport_pine_dark", Vector3.ZERO, 0.008)
		weld.box(Vector3(1.18 if side < 0.0 else 1.12, 0.05, 0.1 if side < 0.0 else 0.06), Vector3(0, 1.75 + side * 0.75, back + 0.04), "airport_pine_dark", Vector3.ZERO, 0.008)
	weld.box(Vector3(0.022, 1.44, 0.03), Vector3(0, 1.75, back + 0.03), "airport_pine_dark")
	weld.box(Vector3(1.0, 0.022, 0.03), Vector3(0, 1.75, back + 0.03), "airport_pine_dark")
	part(weld.done(), Vector3.ZERO)
	var pane := part(QuadMesh.new(), Vector3(0, 1.75, back + 0.012))
	(pane.mesh as QuadMesh).size = Vector2(1.02, 1.46)
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/props/airport/sky_pane.gdshader") as Shader
	pane.material_override = _glass
	_light = lamp(Vector3(0, 1.75, back + 0.6), Color.WHITE, 0.6, 4.5)
	var at := Vector3(0, 0.85, back + 0.03)
	rounded(Vector3(0.34, 0.12, 0.03), 0.008, at, "airport_pine_dark")
	_dial = pivot(at + Vector3(0, 0, 0.02))
	lathe([Vector2(0.036, -0.004), Vector2(0.036, 0.004), Vector2(0.03, 0.008), Vector2(0.026, 0.02), Vector2(0.022, 0.0235), Vector2(0, 0.024)], Vector3(0, 0, -0.012), "#2a2320 r0.5", _dial).rotation.x = PI / 2.0
	box(Vector3(0.006, 0.03, 0.006), Vector3(0, 0.018, 0.013), "#efeadb", _dial)
	handle("Change the window", Vector3(0.4, 0.2, 0.1), at + Vector3(0, 0, 0.03), func(_player: Player) -> void:
		_was = SKIES[sky]
		sky = (sky + 1) % SKIES.size()
		_blend = 0.0
		sound("airport_wind", at, -16.0, 1.3)
		Captions.say(self, SKIES[sky][0], 1.6))
	_show(1.0)


func _show(blend: float) -> void:
	var now: Array = SKIES[sky]
	var top := Color(String(_was[1])).lerp(Color(String(now[1])), blend)
	var low := Color(String(_was[2])).lerp(Color(String(now[2])), blend)
	var bright: float = lerpf(_was[3], now[3], blend)
	_glass.set_shader_parameter(&"top", top)
	_glass.set_shader_parameter(&"low", low)
	_glass.set_shader_parameter(&"glow", bright)
	_light.light_color = top.lerp(low, 0.6).lerp(Color.WHITE, 0.2)
	_light.light_energy = bright
	_dial.rotation.z = -sky * TAU / SKIES.size()


func _process(delta: float) -> void:
	var airport := Airport.of(self)
	var player := AirportKit.player(self)
	if airport == null or player == null:
		return
	var at := to_local(player.global_position)
	var inside := absf(at.x) < size.x / 2.0 and absf(at.z) < size.z / 2.0 and absf(at.y) < 1.5
	airport.hush = move_toward(airport.hush, 1.0 if inside else 0.0, delta * 0.6)
	if _blend < 1.0:
		_blend = move_toward(_blend, 1.0, delta / 2.5)
		_show(smoothstep(0.0, 1.0, _blend))


func capture() -> Variant:
	return sky


func restore(state: Variant) -> void:
	sky = clampi(int(state), 0, SKIES.size() - 1)
	_was = SKIES[sky]
	_show(1.0)
