extends Prop
## A machine that hums while there is power and falls silent without it, with an
## optional shaft that can be seen to turn.

@export var sound_name := ""
@export var volume := -14.0
@export var axle := Vector3.ZERO
@export_enum("x", "z") var axis := "z"
@export var dry := false ## Has a bearing that wants oil.

var _shaft: Node3D
var _hum: AudioStreamPlayer3D
var _speed := 0.0
var _basement: Basement


func _ready() -> void:
	_basement = Basement.of(self)
	_speed = 1.0 if _basement.power() else 0.0
	if not sound_name.is_empty():
		_hum = loop(sound_name, Vector3(0, 1.4, 0), volume, 16.0)
	if dry:
		PlantSqueak.add(self, Vector3(0, 1.14, 0.8), func() -> bool: return _speed > 0.1, 0.9)
	if axle != Vector3.ZERO:
		_shaft = pivot(axle)
		if axis == "x":
			_shaft.rotation.y = PI / 2.0
		var made := BowlingAssembly.new()
		made.cylinder(0.09, 0.5, Vector3.ZERO, PlantKit.STEEL, Vector3(90, 0, 0), 14)
		made.cylinder(0.17, 0.12, Vector3.ZERO, PlantKit.BRASS, Vector3(90, 0, 0), 14)
		for i: int in 4:
			made.cylinder(0.025, 0.16, Vector3(cos(i * PI / 2.0), sin(i * PI / 2.0), 0) * 0.125, PlantKit.BLACK, Vector3(90, 0, 0), 8)
		part(made.build(), Vector3.ZERO, _shaft).visibility_range_end = 22.0


func _process(delta: float) -> void:
	_speed = move_toward(_speed, 1.0 if _basement.power() else 0.0, delta * 0.2)
	if _hum != null:
		if (_speed > 0.0) != _hum.playing:
			_hum.playing = _speed > 0.0
		_hum.pitch_scale = maxf(_speed, 0.05)
	if _shaft != null and _speed > 0.0 and PlantKit.is_near(self, 22.0):
		_shaft.rotate_object_local(Vector3.BACK, delta * 21.0 * _speed)
