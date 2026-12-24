class_name PlantUnknown
extends Prop
## The machine in Room 5-E. Nobody ordered it, nobody has identified it, and it
## is on no circuit. It was here before the walls. It runs a little faster when
## the power is off, and it stops for anyone who touches it.

const CENTER := Vector3(0, 4.1, 0)
const PINS := 24

var touched := 0
var count := 71046

var _rings: Array[Node3D] = []
var _pins: Array[MeshInstance3D] = []
var _heart: MeshInstance3D
var _glow: OmniLight3D
var _voice: AudioStreamPlayer3D
var _counter: Label3D
var _weight: Node3D
var _works: PlantWorks
var _time := 0.0
var _pace := 1.0
var _hold := 0.0


func _ready() -> void:
	remember()
	_works = PlantWorks.of(self)
	_build_still()
	var radii: Array[float] = [2.5, 2.1, 1.7]
	for i: int in 3:
		var ring := pivot(CENTER)
		var made := BowlingAssembly.new()
		var r := radii[i]
		made.lathe([Vector2(r - 0.09, -0.1), Vector2(r, -0.12), Vector2(r + 0.05, 0), Vector2(r, 0.12), Vector2(r - 0.09, 0.1), Vector2(r - 0.09, -0.1)], Vector3.ZERO, ["#7a5a2c r0.35 m0.8", "#3b3f40 r0.4 m0.7", "#9a5a35 r0.3 m0.8"][i], Vector3.ZERO, 72)
		for k: int in 36: # Marks for a scale that nobody uses.
			var a := TAU * k / 36.0
			made.box(Vector3(0.012, 0.13 if k % 3 == 0 else 0.07, 0.012), Vector3(cos(a), 0, sin(a)) * (r + 0.045), "#e0cf9a r0.5", Vector3(0, -rad_to_deg(a), 0))
		for side: float in [-1.0, 1.0]:
			made.ball(Vector3.ONE * 0.3, Vector3(side * (r + 0.02), 0, 0), "#2a2c2c r0.35 m0.6")
			made.cylinder(0.05, 0.44, Vector3(side * (r + 0.2), 0, 0), "#7a5a2c r0.35 m0.8", Vector3(0, 0, 90))
		part(made.build(), Vector3.ZERO, ring)
		_rings.append(ring)
	_heart = part(Shapes.sphere(Vector3.ONE * 0.9, null, 28), CENTER)
	_heart.material_override = StandardMaterial3D.new()
	var skin := _heart.material_override as StandardMaterial3D
	skin.albedo_color = Color("#0b0a09")
	skin.metallic = 0.9
	skin.roughness = 0.12
	skin.emission_enabled = true
	skin.emission = Color("#ff9a3c")
	for i: int in PINS: # A wave runs round these for ever.
		var a := TAU * i / PINS
		var pin := part(Blocks.cylinder_mesh(Vector3(0.09, 0.9, 0.09), "#a5a9a8 r0.25 m0.85"), Vector3(sin(a) * 1.75, 1.3, cos(a) * 1.75))
		pin.visibility_range_end = 40.0
		_pins.append(pin)
	_weight = pivot(Vector3(0, 0, -2.9))
	var weight := BowlingAssembly.new()
	weight.lathe([Vector2(0, 0), Vector2(0.22, 0.05), Vector2(0.22, 0.9), Vector2(0.1, 1.05), Vector2(0, 1.05)], Vector3.ZERO, "#7a5a2c r0.35 m0.8")
	weight.cylinder(0.02, 6.0, Vector3(0, 4.0, 0), "#2a2c2c r0.4 m0.6")
	part(weight.build(), Vector3.ZERO, _weight)
	_counter = words("", 0.1, Vector3(0, 1.02, 2.33), Color("e9d9a8"), "typed")
	_glow = lamp(CENTER + Vector3(0, 0.2, 0), Color("ffa552"), 1.6, 9.0)
	_glow.distance_fade_begin = 40.0
	_voice = loop("loop_plant_unknown", CENTER, -3.0, 34.0)
	_voice.unit_size = 6.0
	handle("Touch it", Vector3(1.6, 1.1, 0.4), Vector3(0, 0.95, 2.35), _on_touched)
	_show_count()


func capture() -> Variant:
	return {"touched": touched, "count": count}


func restore(state: Variant) -> void:
	touched = int(state.touched)
	count = int(state.count)
	_show_count()


func _build_still() -> void:
	var made := BowlingAssembly.new()
	var iron := "#1c1d1d r0.5 m0.4"
	made.lathe([Vector2(0, 0), Vector2(2.75, 0), Vector2(2.75, 0.18), Vector2(2.45, 0.22), Vector2(2.45, 0.5), Vector2(2.2, 0.56), Vector2(2.2, 0.98), Vector2(1.4, 1.0), Vector2(0.75, 1.15), Vector2(0.5, 1.5), Vector2(0.42, 2.2), Vector2(0.3, 2.5), Vector2(0.3, 2.62), Vector2(0, 2.62)], Vector3.ZERO, iron, Vector3.ZERO, 48)
	made.lathe([Vector2(2.46, 0.5), Vector2(2.52, 0.5), Vector2(2.52, 0.55), Vector2(2.46, 0.55)], Vector3.ZERO, "#7a5a2c r0.35 m0.8", Vector3.ZERO, 48)
	made.lathe([Vector2(0.45, 0), Vector2(0.52, 0), Vector2(0.52, 0.06), Vector2(0.45, 0.06)], Vector3(0, 1.7, 0), "#7a5a2c r0.35 m0.8")
	for i: int in 3: # Arms that hold the outer ring.
		var a := deg_to_rad(90.0 + i * 120.0)
		var way := Vector3(sin(a), 0, cos(a))
		made.tube([way * 2.3 + Vector3(0, 0.5, 0), way * 3.1 + Vector3(0, 1.6, 0), way * 3.25 + Vector3(0, 3.0, 0), way * 3.0 + Vector3(0, 4.1, 0)], 0.09, iron, 10)
		made.ball(Vector3.ONE * 0.36, way * 3.0 + Vector3(0, 4.1, 0), "#7a5a2c r0.35 m0.8")
	# A shaft into the ceiling, which on the floor above is nowhere.
	made.cylinder(0.12, 3.6, Vector3(0, 8.2, 0), "#a5a9a8 r0.25 m0.85")
	made.lathe([Vector2(0.12, 0), Vector2(0.5, 0.3), Vector2(0.62, 0.34), Vector2(0.62, 0.4)], Vector3(0, 9.6, 0), "#7a5a2c r0.35 m0.8")
	made.box(Vector3(0.66, 0.22, 0.12), Vector3(0, 1.02, 2.26), iron)
	made.box(Vector3(0.54, 0.13, 0.02), Vector3(0, 1.02, 2.315), "#0b0a08 r0.3")
	made.cylinder(0.07, 0.03, Vector3(0, 0.75, 2.27), "#7a5a2c r0.35 m0.8", Vector3(90, 0, 0))
	part(made.build(), Vector3.ZERO)
	var shape := CollisionShape3D.new()
	var round_body := CylinderShape3D.new()
	round_body.radius = 2.75
	round_body.height = 2.6
	shape.shape = round_body
	shape.position.y = 1.3
	add_child(shape)
	for i: int in 3:
		var a := deg_to_rad(90.0 + i * 120.0)
		Blocks.add_shape(self, "Arm%d" % i, Vector3(0.5, 4, 0.5), Vector3(sin(a) * 3.1, 2, cos(a) * 3.1))


func _on_touched(_player: Player) -> void:
	touched += 1
	_hold = 3.2
	fact("plant_unknown_touched")
	Captions.say(self, ["It stops.", "It stops. It is warm where your hand is.", "It stops, a moment before you reach it.", "It waits. It has all the time there is."][mini(touched - 1, 3)])


func _process(delta: float) -> void:
	if not PlantKit.is_near(self, 40.0):
		if _voice.playing:
			_voice.stop()
		return
	if not _voice.playing:
		_voice.play(randf() * 4.0)
	_hold -= delta
	var wanted := 0.0 if _hold > 0.0 else (1.0 if _works.basement.power() else 1.7) + (0.35 if _works.below else 0.0)
	_pace = move_toward(_pace, wanted, delta * (4.0 if _hold > 0.0 else 0.6))
	var before := floori(_time / 4.0)
	_time += delta * _pace
	if floori(_time / 4.0) != before:
		count += 1
		_show_count()
		sound("plant_detent", Vector3(0, 1, 2.2), -16.0, 0.7)
	_rings[0].rotation = Vector3(0.45 * sin(_time * 0.21), _time * 0.17, 0.3 + 0.2 * sin(_time * 0.13))
	_rings[1].rotation = Vector3(_time * 0.29, 0.4, _time * 0.11)
	_rings[2].rotation = Vector3(0.6, -_time * 0.37, _time * 0.23)
	for i: int in PINS:
		_pins[i].position.y = 1.18 + 0.32 * sin(_time * 1.4 + TAU * 2.0 * i / PINS)
	_weight.position.y = 1.4 + 1.1 * sin(_time * 0.19)
	var beat := 0.5 + 0.5 * sin(_time * 0.8)
	var bright := (0.25 + 0.5 * beat) * (0.25 + 0.75 * minf(_pace, 1.0)) * (1.0 if _works.basement.power() else 2.2)
	(_heart.material_override as StandardMaterial3D).emission_energy_multiplier = bright
	_glow.light_energy = 0.6 + bright * 2.0
	_voice.pitch_scale = maxf(0.4 + 0.6 * _pace, 0.3)
	_voice.volume_db = lerpf(-40.0, -3.0, clampf(_pace, 0.0, 1.0))


func _show_count() -> void:
	_counter.text = "%07d" % count
