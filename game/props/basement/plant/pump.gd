extends Prop
## A twin steam pump that feeds the boilers. It works on steam, not on power, so
## it never stops.

var _rods: Array[Node3D] = []
var _beat: AudioStreamPlayer3D
var _works: PlantWorks
var _time := 0.0


func _ready() -> void:
	_works = PlantWorks.of(self)
	_time = fposmod(position.z * 0.77, 2.4)
	for i: int in 2:
		var rod := pivot(Vector3(0, 0.82, -0.26 + i * 0.52))
		var made := BowlingAssembly.new()
		made.cylinder(0.045, 1.5, Vector3.ZERO, PlantKit.STEEL, Vector3(0, 0, 90))
		made.box(Vector3(0.12, 0.3, 0.12), Vector3.ZERO, PlantKit.BRASS)
		made.cylinder(0.02, 0.36, Vector3(0, 0.3, 0), PlantKit.STEEL)
		part(made.build(), Vector3.ZERO, rod).visibility_range_end = 26.0
		_rods.append(rod)
	_beat = loop("loop_plant_pump", Vector3(0, 0.9, 0), -11.0, 13.0)
	_beat.pitch_scale = 0.9 + 0.07 * (int(absf(position.z)) % 4)
	if String(name).ends_with("_2"):
		PlantSqueak.add(self, Vector3(-0.65, 1.35, 0.3), func() -> bool: return true, 1.2)


func _process(delta: float) -> void:
	var near := PlantKit.is_near(self, 26.0)
	if near != _beat.playing:
		_beat.playing = near
	if not near:
		return
	_time += delta * _beat.pitch_scale * lerpf(0.6, 1.15, _works.pressure)
	for i: int in 2:
		# Even strokes with a short rest at each end, half a stroke apart.
		_rods[i].position.x = clampf(sin((_time / 2.4 + i * 0.25) * TAU) * 1.5, -1.0, 1.0) * 0.17
