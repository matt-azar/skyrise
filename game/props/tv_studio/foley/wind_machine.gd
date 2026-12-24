extends Prop
## A slatted drum under canvas. The faster it is cranked, the higher it howls.

const FASTEST := 7.0

var speed := 0.0

var _drum: Node3D
var _wind: AudioStreamPlayer3D
var _station: PropStation
var _nudge := 0.0


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		part(Shapes.prism(PackedVector2Array([Vector2(-0.4, 0), Vector2(-0.32, 0), Vector2(0, 0.82), Vector2(0.32, 0), Vector2(0.4, 0), Vector2(0.05, 0.98), Vector2(-0.05, 0.98)]), 0.045, Blocks.material("wood")), Vector3(side * 0.43, 0, 0)).rotation.y = PI / 2.0
		rounded(Vector3(0.05, 0.05, 0.7), 0.01, Vector3(side * 0.43, 0.22, 0), "wood")
	rounded(Vector3(0.86, 0.05, 0.05), 0.01, Vector3(0, 0.22, 0), "wood")
	_drum = pivot(Vector3(0, 0.92, 0))
	for side: float in [-1.0, 1.0]:
		cylinder(0.3, 0.025, Vector3(side * 0.34, 0, 0), "#c9652a r0.5", _drum).rotation.z = PI / 2.0
		cylinder(0.09, 0.03, Vector3(side * 0.345, 0, 0), "#b08a45 r0.3 m1", _drum).rotation.z = PI / 2.0
	for i: int in 16:
		var slat := pivot(Vector3.ZERO, _drum)
		slat.rotation.x = TAU * i / 16.0
		rounded(Vector3(0.68, 0.03, 0.022), 0.004, Vector3(0, 0.305, 0), "wood", slat)
	cylinder(0.018, 1.05, Vector3.ZERO, "metal_dark", _drum).rotation.z = PI / 2.0
	rounded(Vector3(0.022, 0.26, 0.036), 0.008, Vector3(0.53, -0.11, 0), "metal_dark", _drum)
	cylinder(0.018, 0.13, Vector3(0.6, -0.22, 0), "#14213d r0.3", _drum).rotation.z = PI / 2.0
	# Canvas over the top, held down by a bar.
	var sheet: Array[Vector2] = []
	for i: int in 13:
		var angle := lerpf(-0.35, PI + 0.35, i / 12.0)
		sheet.append(Vector2(cos(angle), sin(angle)) * 0.332)
	var outer := PackedVector2Array(sheet)
	for i: int in range(sheet.size() - 1, -1, -1):
		outer.append(sheet[i] * 0.985)
	part(Shapes.prism(outer, 0.62, Blocks.material("#d9cfb8 r0.95")), Vector3(0, 0.92, 0)).rotation.y = PI / 2.0
	TvWeld.all(self)
	Blocks.add_shape(self, "Solid", Vector3(0.95, 1.25, 0.72), Vector3(0, 0.625, 0))
	_wind = loop("loop_tv_foley_wind", Vector3(0, 1, 0), -60.0, 20.0)
	_station = station("Crank the wind machine", "[Space]  Hold to turn      [Esc]  Step away", Vector3(1.1, 0.8, 0.8), Vector3(0, 0.95, 0.02),
			Vector3(0.35, 1.62, 1.2), Vector3(0.05, 0.9, 0))
	_station.began.connect(func() -> void: _nudge = 0.7)


func _process(delta: float) -> void:
	_nudge = maxf(_nudge - delta, 0.0)
	var turning := _station.is_held() or _nudge > 0.0
	if not turning and speed < 0.02:
		if _wind.playing:
			_wind.stop()
		return
	speed = lerpf(speed, FASTEST, 1.0 - exp(-0.55 * delta)) if turning else lerpf(speed, 0.0, 1.0 - exp(-0.9 * delta))
	_drum.rotation.x += speed * delta
	var share := speed / FASTEST
	if not _wind.playing:
		_wind.play()
	_wind.volume_db = lerpf(-34.0, 0.0, sqrt(share)) + sin(_drum.rotation.x) * 0.8
	_wind.pitch_scale = lerpf(0.45, 1.5, share)
