class_name AirportSmoking
extends Prop
## The air of the smoking lounge. A cigarette is burning in the ashtray. The fan on the wall clears the haze while it runs, and it
## comes back when nobody is in the room to see it.

@export var size := Vector3(4.6, 3.2, 3.6)

var haze := 1.0

var _look: Array[ShaderMaterial] = []
var _blades: Node3D
var _fan := false
var _turning := 0.0
var _hum: AudioStreamPlayer3D
var _switch: Interactable
var _inside := false


func _ready() -> void:
	for i: int in 6:
		var sheet := part(QuadMesh.new(), Vector3((i % 3 - 1) * size.x * 0.27, size.y * 0.62, (i / 3 - 0.5) * size.z * 0.45))
		(sheet.mesh as QuadMesh).size = Vector2(size.x * 0.8, size.y * 0.7)
		sheet.rotation.y = i * 1.05
		var smoke := ShaderMaterial.new()
		smoke.shader = load("res://game/props/airport/haze.gdshader") as Shader
		smoke.set_shader_parameter(&"seed", i * 3.7)
		sheet.material_override = smoke
		_look.append(smoke)
	# The fan, high on the back wall, and its button.
	var hub := Vector3(size.x * 0.28, size.y - 0.62, -size.z / 2.0 + 0.08)
	var weld := Office80Weld.new()
	for side: float in [-1.0, 1.0]:
		weld.box(Vector3(0.6, 0.06, 0.1), hub + Vector3(0, side * 0.27, 0), AirportKit.STEEL, Vector3.ZERO, 0.012)
		weld.box(Vector3(0.06, 0.6, 0.1), hub + Vector3(side * 0.27, 0, 0), AirportKit.STEEL, Vector3.ZERO, 0.012)
	weld.box(Vector3(0.5, 0.5, 0.01), hub + Vector3(0, 0, -0.04), "#0a0b0c r1")
	for i: int in 5: # A wire guard: rings, spokes and a cap.
		weld.add(Shapes.lathe(PackedVector2Array([Vector2(0.05 + i * 0.045, 0), Vector2(0.053 + i * 0.045, 0.004), Vector2(0.056 + i * 0.045, 0)]), Blocks.material(AirportKit.STEEL), 28), hub + Vector3(0, 0, 0.055 + 0.012 * (1.0 - i / 4.0)), Vector3(90, 0, 0))
	for i: int in 8:
		var way := Vector3(cos(TAU * i / 8.0), sin(TAU * i / 8.0), 0)
		weld.tube(PackedVector3Array([hub + way * 0.03 + Vector3(0, 0, 0.066), hub + way * 0.245 + Vector3(0, 0, 0.052)]), 0.003, AirportKit.STEEL, 5)
	weld.add(Shapes.lathe(PackedVector2Array([Vector2(0.04, 0), Vector2(0.038, 0.008), Vector2(0, 0.012)]), Blocks.material(AirportKit.STEEL), 20), hub + Vector3(0, 0, 0.064), Vector3(90, 0, 0))
	part(weld.done(), Vector3.ZERO)
	_blades = pivot(hub)
	for i: int in 5:
		var blade := pivot(Vector3.ZERO, _blades)
		blade.rotation.z = TAU * i / 5.0
		box(Vector3(0.09, 0.2, 0.006), Vector3(0, 0.11, 0), "#6f6a5c r0.5", blade).rotation.y = 0.5
	var button := Vector3(size.x * 0.28, 1.25, -size.z / 2.0 + 0.02)
	rounded(Vector3(0.12, 0.16, 0.03), 0.008, button, "#c9c5b6 r0.5")
	cylinder(0.026, 0.03, button + Vector3(0, 0.015, 0.018), "#2f8a4c r0.35 g0.4").rotation.x = PI / 2.0
	words("AIR", 0.024, button + Vector3(0, -0.045, 0.0165), Color("23272b"), "sign")
	_switch = handle("Start the fan", Vector3(0.2, 0.24, 0.1), button + Vector3(0, 0, 0.03), func(_player: Player) -> void: switch_fan())
	_hum = loop("loop_airport_fan", hub, -9.0, 14.0)
	set_process(true)


func switch_fan() -> void:
	_fan = not _fan
	_switch.prompt = "Stop the fan" if _fan else "Start the fan"
	sound("airport_button", _switch.position, -8.0)


func is_clearing() -> bool:
	return _fan


func _process(delta: float) -> void:
	var player := AirportKit.player(self)
	if player == null:
		return
	var away := player.global_position.distance_to(global_position)
	_turning = move_toward(_turning, 1.0 if _fan else 0.0, delta * 0.4)
	if _hum.playing != (_turning > 0.01 and away < 16.0):
		if _hum.playing:
			_hum.stop()
		else:
			_hum.play(randf() * 2.0)
	_hum.pitch_scale = maxf(_turning, 0.1)
	_blades.rotate_z(-delta * 21.0 * _turning)
	var old := haze
	if _fan:
		haze = maxf(haze - delta / 22.0, 0.0)
	elif haze < 1.0 and away > 5.0 and not AirportKit.watched(self, to_global(Vector3(0, 1.5, 0))):
		haze = 1.0
	if haze != old or not _inside:
		_inside = true
		for smoke: ShaderMaterial in _look:
			smoke.set_shader_parameter(&"amount", haze)
