extends Prop
## The newest of the three sets. Everything that moves is inside but the coupling.

var _works: PlantWorks
var _shaft: Node3D
var _hum: AudioStreamPlayer3D
var _load: PlantDial


func _ready() -> void:
	_works = PlantWorks.of(self)
	_shaft = pivot(Vector3(-0.35, 1.7, 0))
	var made := BowlingAssembly.new()
	made.cylinder(0.2, 1.7, Vector3(-0.1, 0, 0), PlantKit.STEEL, Vector3(0, 0, 90))
	made.cylinder(0.42, 0.3, Vector3.ZERO, PlantKit.BRASS, Vector3(0, 0, 90))
	for i: int in 6:
		made.cylinder(0.05, 0.38, Vector3(0, cos(i * TAU / 6.0), sin(i * TAU / 6.0)) * 0.32, PlantKit.BLACK, Vector3(0, 0, 90), 8)
	part(made.build(), Vector3.ZERO, _shaft)
	var plate := BowlingAssembly.new()
	plate.text("No. 3  TOWER LIGHT", 0.16, Vector3(2, 1.72, 1.24), "#d9b566 r0.4 m0.6", "deco")
	part(plate.build(), Vector3.ZERO)
	_load = PlantKit.dial(self, Vector3(-2.9, 2.0, 1.2), 0.2, "LOAD", [0, 1, 2, 3], Vector2(0.4, 0.8))
	_hum = loop("loop_plant_generator", Vector3(2, 1.7, 0), -10.0, 24.0)


func _process(delta: float) -> void:
	var speed := _works.speed
	if (speed > 0.02) != _hum.playing:
		_hum.playing = speed > 0.02
	_hum.pitch_scale = maxf(speed * 1.5, 0.08)
	if speed > 0.0 and PlantKit.is_near(self, 40.0):
		_shaft.rotation.x += delta * speed * 23.0
	_load.follow((0.62 if _works.basement.power() else 0.0) * speed, delta)
