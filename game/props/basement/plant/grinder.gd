class_name PlantGrinder
extends Prop
## Two wheels on a belt. Hold a steel bar to one and the sparks fly.

var _station: PropStation
var _wheels: Node3D
var _bar: Node3D
var _sparks: CPUParticles3D
var _noise: AudioStreamPlayer3D
var _light: OmniLight3D
var _worn := 0.0


func _ready() -> void:
	_wheels = pivot(Vector3(0, 1.08, 0))
	var made := BowlingAssembly.new()
	for x: float in [-0.38, 0.38]:
		made.cylinder(0.16, 0.07, Vector3(x, 0, 0), "#7d7a72 r0.95" if x < 0 else "#8a6a58 r0.95", Vector3(0, 0, 90))
		made.box(Vector3(0.072, 0.02, 0.1), Vector3(x, 0.09, 0), "#6a675f r0.95")
		made.cylinder(0.04, 0.09, Vector3(x, 0, 0), PlantKit.BRASS, Vector3(0, 0, 90))
	part(made.build(), Vector3.ZERO, _wheels)
	_bar = pivot(Vector3(0.38, 1.02, 0.42))
	part(Blocks.rounded_mesh(Vector3(0.03, 0.02, 0.36), 0.004, PlantKit.STEEL), Vector3(0, 0, 0.08), _bar)
	_sparks = PlantKit.sparks(self, Vector3(0.38, 1.0, 0.18), Vector3(0, -0.5, 1))
	_noise = loop("loop_plant_grind", Vector3(0.38, 1, 0.2), -6.0, 18.0)
	_light = lamp(Vector3(0.38, 1.0, 0.35), Color("ffb050"), 0.0, 3.0)
	_station = station("Use the grinder", "Hold [Space]  Press the bar to the wheel      [Esc]  Step back", Vector3(1.0, 0.5, 0.4), Vector3(0, 1.1, 0.15), Vector3(0.1, 1.55, 0.95), Vector3(0.3, 1.02, 0.1))
	_station.finished.connect(_rest)


func _rest() -> void:
	_noise.stop()
	_sparks.emitting = false
	_light.light_energy = 0.0
	_bar.position.z = 0.42


func _process(delta: float) -> void:
	if not PlantKit.is_near(self, 16.0):
		return
	var turning := PlantLineShaft.turning(self)
	_wheels.rotate_x(delta * 30.0 * turning)
	if not _station.in_use():
		return
	var pressing := _station.is_held()
	if pressing and turning < 0.2:
		_station.say_hint("The wheel is still. It wants the power on.")
	_bar.position.z = move_toward(_bar.position.z, 0.27 if pressing else 0.42, delta * 0.8)
	var biting := pressing and turning > 0.2 and _bar.position.z < 0.28
	if biting != _noise.playing:
		_noise.playing = biting
		_sparks.emitting = biting
	_light.light_energy = randf_range(0.8, 1.8) if biting else 0.0
	_noise.pitch_scale = lerpf(0.6, 1.0, turning) + 0.05 * sin(Time.get_ticks_msec() * 0.006)
	if biting:
		_worn += delta
		if _worn > 4.0:
			_worn = -INF
			fact("plant_ground")
			Captions.say(self, "It takes an edge you could shave with.")
