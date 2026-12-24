extends Prop
## Six lockers. Each opens on whatever its owner left.

const LEFT: Array[String] = [
	"A cap, still warm.", "Two sandwiches. One bite.", "Empty.", "A calendar. Every Thursday is crossed out.", "Work gloves, both left.", "Boots, with the coal still wet on them.",
	"A lunch pail. A note: \"Eat this one, Frank.\"", "Empty.", "A photograph of the crew. Eleven men, twelve shadows.", "A tin of hard candy. Down to the green ones.", "Empty, and very clean.", "A clean shirt, for afterward.",
	"A harmonica.", "Coal dust, and a comb.", "Empty.", "Newspaper on the shelf: the tower opens Monday.", "A coat, sleeves tied together.", "A spare key. The tag says SIX.",
	"Empty.", "A child's drawing of the big wheel. It has a face.", "A towel and a razor.", "A library book, due 1938.", "Somebody's supper, wrapped in string.", "A lady's scarf. The name tape says IVY.",
	"Slippers.", "A deck of cards, no sixes.", "Empty.", "A clock, stopped at ten past three.", "Wool socks.", "Empty. The hook is swinging.",
]

@export var first := 1

var _open: Array[bool] = [false, false, false, false, false, false]
var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in 6:
		var x := -0.992 + i * 0.397
		var hinge := pivot(Vector3(x - 0.19, 1.03, 0.25))
		var made := BowlingAssembly.new()
		made.box(Vector3(0.375, 1.82, 0.018), Vector3(0.19, 0, 0), "#2a5a48 r0.35")
		for k: int in 5:
			made.box(Vector3(0.2, 0.012, 0.004), Vector3(0.19, 0.62 + k * 0.035, 0.01), "#0e1a15 r0.8")
		made.box(Vector3(0.02, 0.12, 0.02), Vector3(0.345, 0.05, 0.014), PlantKit.BRASS)
		made.box(Vector3(0.1, 0.05, 0.004), Vector3(0.19, 0.44, 0.011), PlantKit.BRASS)
		made.text(str(first + i), 0.04, Vector3(0.19, 0.44, 0.014), "#1a1814 r0.6", "sign")
		part(made.build(), Vector3.ZERO, hinge)
		_doors.append(hinge)
		_handles.append(handle("Open locker %d" % (first + i), Vector3(0.375, 1.82, 0.07), Vector3(0.19, 0, 0.01), func(_player: Player) -> void: _swing(i, not _open[i]), hinge))
		_contents(i, Vector3(x, 0, 0))


func capture() -> Variant:
	return _open.duplicate()


func restore(state: Variant) -> void:
	for i: int in 6:
		if state[i]:
			_swing(i, true, true)


func _swing(i: int, now: bool, quietly := false) -> void:
	_open[i] = now
	_handles[i].prompt = ("Close" if now else "Open") + " locker %d" % (first + i)
	if quietly:
		_doors[i].rotation.y = -1.9 if now else 0.0
		return
	create_tween().tween_property(_doors[i], "rotation:y", -1.9 if now else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	sound("bowling_locker_open" if now else "bowling_locker_close", _doors[i].position, -10.0, randf_range(0.92, 1.05))
	if now:
		Captions.say(self, LEFT[(first + i - 1) % LEFT.size()])


## A few plain shapes that fit the words well enough in the dark of a locker.
func _contents(i: int, at: Vector3) -> void:
	var line := LEFT[(first + i - 1) % LEFT.size()]
	if line.begins_with("Empty."):
		return
	var made := BowlingAssembly.new()
	var paint: String = ["#4a4a3c r0.9", "#5a3a26 r0.8", "#6a2a22 r0.9", "#2b3a48 r0.9"][(first + i) % 4]
	if line.contains("coat") or line.contains("shirt") or line.contains("scarf") or line.contains("towel"):
		made.rounded(Vector3(0.28, 0.85, 0.12), 0.05, at + Vector3(0, 1.05, -0.05), paint)
		made.box(Vector3(0.02, 0.1, 0.02), at + Vector3(0, 1.52, -0.05), PlantKit.STEEL)
	elif line.contains("oots") or line.contains("lippers") or line.contains("ocks"):
		for x: float in [-0.08, 0.08]:
			made.rounded(Vector3(0.1, 0.26, 0.12), 0.03, at + Vector3(x, 0.25, -0.08), "#1f1712 r0.6")
			made.rounded(Vector3(0.1, 0.09, 0.27), 0.03, at + Vector3(x, 0.165, 0.0), "#1f1712 r0.6")
	else:
		made.rounded(Vector3(0.2, 0.11, 0.16), 0.02, at + Vector3(0, 1.675, 0.02), paint)
		made.rounded(Vector3(0.24, 0.16, 0.2), 0.02, at + Vector3(0, 0.2, 0), "#3a3d3a r0.6")
	part(made.build(), Vector3.ZERO).visibility_range_end = 9.0
