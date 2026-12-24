extends PenthouseTerraceProp
## Brass caps along the two glass parapets, and the wind that comes over them.
## The origin is the corner where the parapets meet; they run along +X and -Z.

@export var along := 12.0
@export var back := 10.7

var _wind: AudioStreamPlayer
var _loud := 0.0


func _ready() -> void:
	Sounds.set_up()
	_wind = AudioStreamPlayer.new()
	_wind.stream = Sounds.stream("loop_penthouse_terrace_wind")
	_wind.bus = Sounds.ROOM_BUS
	_wind.volume_linear = 0.0
	add_child(_wind)


## How loud the wind is at a point: most at the edge, a breath of it indoors.
func loudness_at(point: Vector3) -> float:
	var at := to_local(point)
	if absf(at.y - 1.6) > 2.6:
		return 0.0
	if at.x < along and at.z > -back:
		return lerpf(0.75, 0.2, smoothstep(0.3, 6.0, minf(at.x, -at.z)))
	return 0.12 * (1.0 - smoothstep(0.0, 3.0, maxf(at.x - along, -back - at.z)))


func _process(delta: float) -> void:
	var player := someone()
	_loud = lerpf(_loud, loudness_at(player.camera.global_position) if player != null else 0.0, 1.0 - exp(-2.5 * delta))
	if _loud > 0.004 and not _wind.playing:
		_wind.play()
	elif _loud < 0.003 and _wind.playing:
		_wind.stop()
	_wind.volume_linear = _loud
