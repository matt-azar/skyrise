extends MoonSuitsWorks
## The air plant in the middle of the works: a slow fan under glass, and ribbons at the
## outlets that say it is working. Somebody chose the ribbons.

const RIBBON := 7 # Pieces in each

var _fan: Node3D
var _ribbons: Array[Array] = []
var _speed := 1.0
var _time := 0.0
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	_fan = pivot(Vector3(0, 1.33, 0))
	cylinder(0.05, 0.86, Vector3.ZERO, STEEL, _fan)
	for level: int in 2:
		for i: int in 5:
			var arm := pivot(Vector3(0, -0.2 + 0.42 * level, 0), _fan)
			arm.rotation.y = TAU * i / 5.0 + 0.4 * level
			var blade := rounded(Vector3(0.40, 0.012, 0.15), 0.005, Vector3(0.24, 0, 0), ORANGE if i == 0 else PANEL, arm)
			blade.rotation.x = 0.5
	tape("AIR PLANT", 0.05, Vector3(0, 0.64, 0.564))
	for i: int in 4:
		var way := pivot(Vector3.ZERO)
		way.rotation.y = PI / 2.0 * i
		box(Vector3(0.32, 0.02, 0.012), Vector3(0, 2.54, 0.386), "#2b302e r0.8", way)
		for x: float in [-0.09, 0.0, 0.09]:
			var pieces: Array[Node3D] = []
			var parent: Node3D = way
			var at := Vector3(x, 2.52, 0.392)
			for k: int in RIBBON:
				var piece := pivot(at, parent)
				box(Vector3(0.016, 0.052, 0.0015), Vector3(0, -0.026, 0), ORANGE if x == 0.0 else "#e9ebe5 r0.8", piece)
				pieces.append(piece)
				parent = piece
				at = Vector3(0, -0.05, 0)
			_ribbons.append(pieces)
	_hum = loop("loop_moon_suits_air", Vector3(0, 1.4, 0), -13.0, 10.0)
	handle("Listen to it", Vector3(0.5, 0.2, 0.1), Vector3(0, 0.64, 0.57), func(_player: Player) -> void:
		Captions.say(self, "It hums in G. Almost." if is_live(MoonSuitsBoard.AIR) else "Nothing. You notice how much you'd got used to it."))
	join()


func _process(delta: float) -> void:
	var near := is_near(10.0)
	if _hum.playing and (not near or _speed < 0.03):
		_hum.stop()
	if not near:
		return
	_speed = move_toward(_speed, 1.0 if is_live(MoonSuitsBoard.AIR) else 0.0, delta / 4.0)
	if _speed >= 0.03 and not _hum.playing:
		_hum.play()
	_hum.pitch_scale = lerpf(0.45, 1.0, _speed)
	_hum.volume_db = -13.0 + linear_to_db(maxf(_speed, 0.01))
	_fan.rotation.y += delta * 2.6 * _speed
	_time += delta * (0.4 + _speed)
	for r: int in _ribbons.size():
		var pieces: Array = _ribbons[r]
		for k: int in RIBBON:
			var lift := (-0.95 if k == 0 else 0.07) + 0.22 * sin(_time * 5.0 - k * 0.9 + r * 1.7) # Blown out from the wall
			(pieces[k] as Node3D).rotation.x = lift * _speed
