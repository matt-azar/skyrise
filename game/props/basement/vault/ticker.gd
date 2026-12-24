extends Prop
## A stock ticker under glass. It is still printing October 29.

const QUOTES: Array[String] = ["ZENITH TUNNEL  41 ... 38 ... 30", "CONSOLIDATED ICE  12 1/2 ... 9 ... 9 ... 9", "HARBOR LIGHT & POWER  77 ... 50 ... ?", "CORN  STEADY", "UMBRELLAS  UP 4", "CORN & HARBOR TRUST  SEE BELOW", "TAPE IS RUNNING LATE. VERY LATE"]

var _tape: Node3D
var _label: Label3D
var _next := 0
var _busy := false


func _ready() -> void:
	cylinder(0.12, 0.04, Vector3(0, 0.02, 0), "hotel_walnut")
	cylinder(0.055, 0.09, Vector3(0, 0.09, 0), "hotel_brass")
	for side: float in [-1.0, 1.0]:
		var reel := cylinder(0.04, 0.02, Vector3(side * 0.03, 0.17, 0), "hotel_brass")
		reel.rotation.x = PI / 2.0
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
