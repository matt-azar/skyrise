extends Prop
## A ride for small children. It still fits, somehow.

var _station: PropStation
var _rocket: Node3D
var _music: AudioStreamPlayer3D
var _left := 0.0
var _clock := 0.0


func _ready() -> void:
	_rocket = pivot(Vector3(0, 0.62, 0))
	var body := lathe([Vector2(0, 0), Vector2(0.16, 0.02), Vector2(0.26, 0.2), Vector2(0.3, 0.6), Vector2(0.27, 1.0), Vector2(0.16, 1.35), Vector2(0.05, 1.52), Vector2(0, 1.55)], Vector3(0, 0, 0.75), "#d8342c r0.25", _rocket)
	body.rotation.x = -PI / 2.0
	for i: int in 3:
		var fin := part(Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.34, -0.1), Vector2(0.34, 0.08), Vector2(0, 0.42)]), 0.03, Blocks.material("#f0c030 r0.3")), Vector3(0, 0, 0.62), _rocket)
		fin.basis = Basis(Vector3.BACK, TAU * i / 3.0 + PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.UP, 0.0)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.265
	hoop.outer_radius = 0.315
	hoop.material = Blocks.material("#f4f0e0 r0.3")
	part(hoop, Vector3(0, 0, -0.1), _rocket).rotation.x = PI / 2.0
	rounded(Vector3(0.36, 0.1, 0.4), 0.04, Vector3(0, 0.27, 0.18), "#2a3a6a r0.5", _rocket)
	rounded(Vector3(0.36, 0.34, 0.08), 0.035, Vector3(0, 0.42, 0.4), "#2a3a6a r0.5", _rocket)
	tube([Vector3(-0.2, 0.45, -0.25), Vector3(-0.1, 0.52, -0.22), Vector3(0.1, 0.52, -0.22), Vector3(0.2, 0.45, -0.25)], 0.014, "chrome", _rocket)
	words("MOON OR BUST", 0.09, Vector3(-0.302, 0.02, 0.12), Color("f4f0e0"), "round", _rocket).rotation.y = -PI / 2.0
	words("MOON OR BUST", 0.09, Vector3(0.302, 0.02, 0.12), Color("f4f0e0"), "round", _rocket).rotation.y = PI / 2.0
	_music = loop("loop_ride", Vector3(0, 0.5, 0), -8.0, 22.0)
	_station = station("Ride the rocket", "[Space]  Again      [Esc]  Climb down", Vector3(0.9, 0.9, 1.5), Vector3(0, 0.75, 0), Vector3(0, 1.72, 0.25), Vector3(0, 1.28, -1))
	_station.began.connect(_launch)
	_station.finished.connect(func() -> void: _left = minf(_left, 1.0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _left <= 0.0:
			_launch())


func _launch() -> void:
	_left = 24.0
	_music.play()


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_clock += delta
	var strength := clampf(_left, 0.0, 1.0)
	_rocket.rotation = Vector3(sin(_clock * 2.6) * 0.16, 0, cos(_clock * 1.3) * 0.06) * strength
	_rocket.position.y = 0.62 + sin(_clock * 2.6 + 1.2) * 0.04 * strength
	if _station.in_use():
		var seat := _rocket.global_transform * Transform3D(Basis(Vector3.RIGHT, -0.34), Vector3(0, 1.08, 0.22))
		_station.aim(seat)
	if _left <= 0.0:
		_music.stop()
