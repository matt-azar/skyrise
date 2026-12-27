extends Prop
## A stock ticker under glass. It is still printing October 29.

const QUOTES: Array[String] = ["ZENITH TUNNEL  41 ... 38 ... 30", "CONSOLIDATED ICE  12 1/2 ... 9 ... 9 ... 9", "HARBOR LIGHT & POWER  77 ... 50 ... 41", "CORN  STEADY", "UMBRELLAS  UP 4", "CORN & HARBOR TRUST  NO SALE", "TAPE IS 2 HOURS LATE"]

var _tape: Node3D
var _label: Label3D
var _next := 0
var _busy := false


func _ready() -> void:
	var brass := Blocks.material("hotel_brass")
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.125, 0), Vector2(0.125, 0.012), Vector2(0.117, 0.018), Vector2(0.117, 0.03), Vector2(0.109, 0.04), Vector2(0, 0.04)]), Blocks.material("hotel_walnut"), 32), Vector3.ZERO)
	cylinder(0.088, 0.006, Vector3(0, 0.043, 0), "hotel_brass")
	for x: float in [-0.045, 0.045]: # Four turned posts carry the frame of the works.
		for z: float in [-0.03, 0.03]:
			part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.007, 0), Vector2(0.007, 0.004), Vector2(0.0035, 0.008), Vector2(0.0035, 0.05), Vector2(0.006, 0.056), Vector2(0.0035, 0.062), Vector2(0.0035, 0.098), Vector2(0.006, 0.104), Vector2(0, 0.108)]), brass, 12), Vector3(x, 0.046, z))
	for z: float in [-0.03, 0.03]:
		box(Vector3(0.102, 0.012, 0.005), Vector3(0, 0.142, z), "hotel_brass")
	for coil: float in [-0.022, 0.022]: # The magnets
		part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.017, 0), Vector2(0.017, 0.004), Vector2(0.014, 0.004), Vector2(0.014, 0.044), Vector2(0.017, 0.044), Vector2(0.017, 0.048), Vector2(0, 0.048)]), Blocks.material("#5a2418 r0.5"), 16), Vector3(coil, 0.046, 0))
	for wheel: Vector3 in [Vector3(-0.024, 0.142, 0.012), Vector3(0.024, 0.142, 0.012), Vector3(0, 0.142, -0.02)]: # Type wheels and the wheel that drives them
		part(Shapes.lathe(PackedVector2Array([Vector2(0.024, -0.005), Vector2(0.029, -0.005), Vector2(0.029, 0.005), Vector2(0.024, 0.005), Vector2(0.024, -0.005)]), brass, 24), wheel).rotation.x = PI / 2.0
		cylinder(0.005, 0.02, wheel, "steel").rotation.x = PI / 2.0
		for spoke: int in 3:
			box(Vector3(0.05, 0.0035, 0.003), wheel, "hotel_brass").rotation.z = spoke * PI / 3.0
	var roll := cylinder(0.026, 0.016, Vector3(-0.062, 0.1, 0), "#efe7cf r0.7")
	roll.rotation.x = PI / 2.0
	BarMesh.merge(self)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.105, 0), Vector2(0.105, 0.15), Vector2(0.08, 0.22), Vector2(0, 0.245)]), Blocks.material("#dcecec r0.03 a0.14")), Vector3(0, 0.04, 0))
	_tape = pivot(Vector3(0, 0.05, 0.12))
	box(Vector3(0.3, 0.02, 0.001), Vector3.ZERO, "#efe7cf r0.7", _tape)
	_label = words("CORN  STEADY", 0.012, Vector3(0, 0, 0.001), Color("26304a"), "typed", _tape)
	handle("Read the tape", Vector3(0.34, 0.32, 0.3), Vector3(0, 0.16, 0.02), func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		for i: int in 6:
			sound("vault_adding_key", Vector3(0, 0.1, 0), -10.0, 1.5 + 0.1 * (i % 2))
			await get_tree().create_timer(0.09, false).timeout
		_label.text = QUOTES[_next % QUOTES.size()]
		Captions.say(self, _label.text)
		_next += 1
		_busy = false)
	Blocks.light_from_probes(self)
