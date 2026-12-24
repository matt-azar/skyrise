class_name DinerYardRocket
extends Prop
## Comet Jr., a ride for a dime. The dime comes back out of the bottom of the box.

const SECONDS := 26.0

var left := 0.0
var station_: PropStation

var _rocket: Node3D
var _music: AudioStreamPlayer3D
var _clock := 0.0


func _ready() -> void:
	_rocket = pivot(Vector3(0, 0.66, 0))
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.13, 0.0), Vector2(0.17, 0.05), Vector2(0.24, 0.25), Vector2(0.285, 0.6), Vector2(0.27, 0.95), Vector2(0.18, 1.25), Vector2(0.09, 1.42), Vector2(0.03, 1.5), Vector2(0.0, 1.5)], Vector3(0, 0, 0.72), "#f0e6cf r0.28", Vector3(-90, 0, 0), 28)
	made.lathe([Vector2(0.275, 0.88), Vector2(0.273, 0.93), Vector2(0.185, 1.25), Vector2(0.093, 1.42), Vector2(0.033, 1.51), Vector2(0, 1.515)], Vector3(0, 0, 0.72), DinerYard.CHERRY, Vector3(-90, 0, 0), 28)
	made.lathe([Vector2(0.10, -0.06), Vector2(0.15, -0.05), Vector2(0.135, 0.03)], Vector3(0, 0, 0.72), DinerYard.STEEL, Vector3(-90, 0, 0), 24)
	for ring: Vector2 in [Vector2(0.292, 0.6), Vector2(0.282, 0.88)]:
		made.lathe([Vector2(ring.x - 0.012, ring.y - 0.012), Vector2(ring.x, ring.y - 0.008), Vector2(ring.x, ring.y + 0.008), Vector2(ring.x - 0.012, ring.y + 0.012)], Vector3(0, 0, 0.72), DinerYard.STEEL, Vector3(-90, 0, 0), 28)
	for i: int in 3: # Swept fins, as on everything that year.
		var turn := TAU * i / 3.0
		var fin := Shapes.prism(PackedVector2Array([Vector2(0.18, 0.05), Vector2(0.44, 0.3), Vector2(0.47, 0.46), Vector2(0.36, 0.36), Vector2(0.24, -0.22)]), 0.028, null)
		var place := Basis(Vector3.BACK, turn + PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0)
		made._append(fin, Transform3D(place, Vector3(0, 0, 0.42)), DinerYard.TURQUOISE)
	for side: float in [-1.0, 1.0]: # A comet with three tails along each flank.
		for i: int in 3:
			made.rounded(Vector3(0.006, 0.016, 0.3 - i * 0.07), 0.003, Vector3(side * 0.288, 0.035 - i * 0.035, 0.1 + i * 0.02), DinerYard.TURQUOISE)
		made.ball(Vector3(0.02, 0.1, 0.1), Vector3(side * 0.276, 0.0, -0.13), DinerYard.BUTTER)
	made.rounded(Vector3(0.36, 0.1, 0.42), 0.045, Vector3(0, 0.27, 0.16), "#b81f2b r0.35")
	made.rounded(Vector3(0.36, 0.32, 0.09), 0.04, Vector3(0, 0.42, 0.38), "#b81f2b r0.35")
	made.tube([Vector3(-0.19, 0.44, -0.2), Vector3(-0.12, 0.52, -0.2), Vector3(0.12, 0.52, -0.2), Vector3(0.19, 0.44, -0.2)], 0.014, "chrome", 10)
	made.tube([Vector3(0, 0.26, -0.24), Vector3(0, 0.51, -0.2)], 0.012, "chrome", 8)
	part(made.build(), Vector3.ZERO, _rocket)
	for side: float in [-1.0, 1.0]:
		words("Comet Jr.", 0.1, Vector3(side * 0.292, 0.12, 0.16), Color("bd2f2c"), "script", _rocket).rotation.y = side * PI / 2.0
	words("10¢", 0.085, Vector3(0.0, 0.52, 0.812), Color("f4ecd4"), "round")
	_music = loop("loop_diner_yard_rocket", Vector3(0, 0.5, 0), -11.0, 18.0)
	station_ = station("Ride Comet Jr.", "[Space]  Another dime      [Esc]  Climb down", Vector3(0.95, 0.9, 1.5), Vector3(0, 0.8, 0), Vector3(0, 1.72, 0.2), Vector3(0, 1.45, -1))
	station_.began.connect(launch)
	station_.finished.connect(func() -> void: left = minf(left, 1.4))
	station_.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and left <= 0.0:
			launch())
	set_process(false)
	Blocks.light_from_probes(self)


func launch() -> void:
	left = SECONDS
	sound("diner_yard_coin", Vector3(0, 0.5, 0.8), -10.0)
	_music.play()
	set_process(true)


func _process(delta: float) -> void:
	left -= delta
	_clock += delta
	var strength := clampf(minf(left, SECONDS - left) * 0.7, 0.0, 1.0)
	_rocket.rotation = Vector3(sin(_clock * 2.5) * 0.15, 0, cos(_clock * 1.25) * 0.06) * strength
	_rocket.position.y = 0.66 + sin(_clock * 2.5 + 1.2) * 0.04 * strength
	if station_.in_use():
		station_.aim(_rocket.global_transform * Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(0, 1.04, 0.2)))
	if left <= 0.0:
		_music.stop()
		left = 0.0
		set_process(false)
