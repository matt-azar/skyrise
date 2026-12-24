class_name PlantEngine
extends Prop
## A steam engine and its generator on one shaft. Speed comes from PlantWorks.

const CENTER := Vector3(0, 2.75, 0)
const CRANK := 0.5
const ROD := 2.85
const FRONT := 0.95
const TURNS := 0.833 # Each second, to match the sound.

@export var number := 1

var _works: PlantWorks
var _angle := 0.0
var _wheel: Node3D
var _rod: Node3D
var _slide: Node3D
var _governor: Node3D
var _arms: Array[Node3D] = []
var _chuff: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D
var _tachometer: PlantDial
var _steam: PlantDial


func _ready() -> void:
	_works = PlantWorks.of(self)
	_angle = number * 1.9
	_wheel = pivot(CENTER)
	part(_wheel_mesh(), Vector3.ZERO, _wheel)
	var rod_mesh := BowlingAssembly.new()
	rod_mesh.prism(PackedVector2Array([Vector2(0, -0.1), Vector2(ROD / 2.0, -0.14), Vector2(ROD, -0.08), Vector2(ROD, 0.08), Vector2(ROD / 2.0, 0.14), Vector2(0, 0.1)]), 0.09, Vector3.ZERO, PlantKit.STEEL)
	for x: float in [0.0, ROD]:
		rod_mesh.cylinder(0.17, 0.14, Vector3(x, 0, 0), PlantKit.BRASS, Vector3(90, 0, 0))
	_rod = pivot(CENTER)
	part(rod_mesh.build(), Vector3.ZERO, _rod)
	var slide_mesh := BowlingAssembly.new()
	slide_mesh.box(Vector3(0.42, 0.56, 0.3), Vector3.ZERO, PlantKit.STEEL)
	slide_mesh.box(Vector3(0.5, 0.08, 0.4), Vector3(0, 0.27, 0), PlantKit.BRASS)
	slide_mesh.box(Vector3(0.5, 0.08, 0.4), Vector3(0, -0.27, 0), PlantKit.BRASS)
	slide_mesh.cylinder(0.075, 2.3, Vector3(1.2, 0, 0), PlantKit.STEEL, Vector3(0, 0, 90))
	_slide = pivot(Vector3(0, CENTER.y, FRONT))
	part(slide_mesh.build(), Vector3.ZERO, _slide)
	_build_governor()
	_tachometer = PlantKit.dial(self, Vector3(4.74, 1.87, 1.63), 0.12, "RPM", [0, 50, 100], Vector2(0.75, 0.85))
	_steam = PlantKit.dial(self, Vector3(5.07, 1.87, 1.63), 0.12, "STEAM", [0, 100, 200], Vector2(0.6, 0.8))
	var plate := BowlingAssembly.new()
	plate.box(Vector3(1.0, 0.34, 0.02), Vector3(3.35, 1.95, 1.36), PlantKit.BRASS)
	plate.text("No. %d" % number, 0.24, Vector3(3.35, 1.95, 1.372), "#1a1814 r0.6", "deco")
	part(plate.build(), Vector3.ZERO)
	_chuff = loop("loop_plant_engine", Vector3(5.5, 2.7, 1), -5.0, 34.0)
	_hum = loop("loop_plant_generator", Vector3(0, 2.7, -1.5), -12.0, 26.0)
	if number == 2:
		PlantSqueak.add(self, Vector3(4.4, 1.3, 1.5), func() -> bool: return _works.speed > 0.08)
	handle("Put a hand on it", Vector3(1.2, 1.0, 0.4), Vector3(5.75, 1.6, 1.45), func(_player: Player) -> void:
		Captions.say(self, "Warm, and steady as a pulse." if _works.speed > 0.5 else "Warm. It was running a moment ago." if _works.speed > 0.02 else "Still. The iron ticks as it cools."))
	_pose()


func _wheel_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	var flat := Vector3(90, 0, 0)
	made.lathe([Vector2(2.08, -0.27), Vector2(2.46, -0.27), Vector2(2.5, -0.22), Vector2(2.5, 0.22), Vector2(2.46, 0.27), Vector2(2.08, 0.27), Vector2(2.02, 0.2), Vector2(2.02, -0.2), Vector2(2.08, -0.27)], Vector3.ZERO, "#1a4234 r0.35", flat, 72)
	for z: float in [-0.275, 0.275]: # Polished edges catch the light as they go round.
		made.lathe([Vector2(2.28, -0.006), Vector2(2.44, -0.006), Vector2(2.44, 0.006), Vector2(2.28, 0.006), Vector2(2.28, -0.006)], Vector3(0, 0, z), PlantKit.STEEL, flat, 72)
	for i: int in 8:
		var turn := i * 45.0
		var way := Vector3(-sin(deg_to_rad(turn)), cos(deg_to_rad(turn)), 0)
		made.prism(PackedVector2Array([Vector2(-0.17, 0.3), Vector2(0.17, 0.3), Vector2(0.1, 2.06), Vector2(-0.1, 2.06)]), 0.17, Vector3.ZERO, "#1a4234 r0.35", Vector3(0, 0, turn))
		made.box(Vector3(0.3, 0.12, 0.3), way * 2.0, "#1a4234 r0.35", Vector3(0, 0, turn))
		made.cylinder(0.04, 0.6, way * 2.18, PlantKit.BRASS, flat, 8)
	made.cylinder(0.42, 0.66, Vector3.ZERO, "#1a4234 r0.35", flat)
	made.cylinder(0.24, 4.2, Vector3(0, 0, -0.95), PlantKit.STEEL, flat)
	# The crank, with its weight opposite the pin.
	made.cylinder(0.36, 0.12, Vector3(0, 0, 0.87), PlantKit.STEEL, flat)
	made.prism(PackedVector2Array([Vector2(-0.2, 0), Vector2(0.2, 0), Vector2(0.14, CRANK + 0.12), Vector2(-0.14, CRANK + 0.12)]), 0.1, Vector3(0, 0, 0.87), PlantKit.STEEL)
	made.prism(PackedVector2Array([Vector2(-0.2, 0), Vector2(-0.62, -0.5), Vector2(-0.36, -0.78), Vector2(0.36, -0.78), Vector2(0.62, -0.5), Vector2(0.2, 0)]), 0.1, Vector3(0, 0, 0.87), "#8a2d1c r0.4")
	made.cylinder(0.075, 0.26, Vector3(0, CRANK, 0.98), PlantKit.BRASS, flat)
	# The turning part of the generator.
	made.cylinder(1.3, 0.8, Vector3(0, 0, -1.56), "#25282a r0.5 m0.4", flat, 40)
	for i: int in 20:
		var a := TAU * i / 20.0
		made.box(Vector3(0.24, 0.26, 0.86), Vector3(cos(a), sin(a), 0) * 1.42 + Vector3(0, 0, -1.56), "#8c4a26 r0.35 m0.6", Vector3(0, 0, rad_to_deg(a) - 90.0))
	made.cylinder(0.6, 0.12, Vector3(0, 0, -2.1), PlantKit.BRASS, flat)
	return made.build()


func _build_governor() -> void:
	_governor = pivot(Vector3(6.2, 3.95, FRONT))
	cylinder(0.03, 0.95, Vector3(0, 0.47, 0), PlantKit.STEEL, _governor)
	cylinder(0.09, 0.08, Vector3(0, 0.94, 0), PlantKit.BRASS, _governor)
	for side: float in [0.0, PI]:
		var turn := pivot(Vector3(0, 0.92, 0), _governor)
		turn.rotation.y = side
		var arm := pivot(Vector3.ZERO, turn)
		var made := BowlingAssembly.new()
		made.cylinder(0.014, 0.52, Vector3(0, -0.26, 0), PlantKit.STEEL)
		made.ball(Vector3.ONE * 0.19, Vector3(0, -0.55, 0), PlantKit.BRASS)
		part(made.build(), Vector3.ZERO, arm).visibility_range_end = 40.0
		_arms.append(arm)


func _process(delta: float) -> void:
	var speed := _works.speed
	var heard := speed > 0.03
	if heard != _chuff.playing:
		_chuff.playing = heard
		_hum.playing = heard
	if not heard and _tachometer.value < 0.01:
		return
	_chuff.pitch_scale = maxf(speed, 0.08)
	_hum.pitch_scale = maxf(speed, 0.08)
	_hum.volume_db = lerpf(-30.0, -12.0, minf(speed, 1.0))
	_tachometer.follow(speed * 0.8, delta)
	_steam.follow(_works.pressure, delta)
	_angle = fposmod(_angle + delta * TURNS * TAU * speed, TAU)
	if PlantKit.is_near(self, 60.0):
		_pose()
		_governor.rotation.y += delta * speed * 9.0
		for arm: Node3D in _arms:
			arm.rotation.z = lerpf(0.16, 0.85, clampf(speed, 0.0, 1.25))


func _pose() -> void:
	_wheel.rotation.z = _angle
	var pin := Vector2(-sin(_angle), cos(_angle)) * CRANK
	var reach := sqrt(ROD * ROD - pin.y * pin.y)
	_rod.position = CENTER + Vector3(pin.x, pin.y, 1.06)
	_rod.rotation.z = atan2(-pin.y, reach)
	_slide.position.x = pin.x + reach
