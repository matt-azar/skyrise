extends Prop
## The chapter clerk's dictating machine. Tolliver read the minutes into it, for the canons who lost
## their glasses on the voyage.

const LINES: Array[String] = ["stones", "hens", "elevator", "draft", "close"]

var _roll: Node3D
var _voice: Voice
var _next := 0
var _until := 0.0


func _ready() -> void:
	_roll = pivot(Vector3(0, 0.128, -0.02))
	var made := BowlingAssembly.new()
	made.cylinder(0.028, 0.165, Vector3.ZERO, "#5b3f22 r0.35", Vector3(0, 0, 90))
	made.box(Vector3(0.12, 0.001, 0.001), Vector3(0, 0.0281, 0), "#2e1f12 r0.8")
	made.cylinder(0.008, 0.2, Vector3.ZERO, CathedralCloister.BRASS, Vector3(0, 0, 90), 10)
	part(made.build(), Vector3.ZERO, _roll)
	var horn := BowlingAssembly.new()
	horn.tube([Vector3(0.02, 0.15, 0.0), Vector3(0.02, 0.21, 0.03), Vector3(0.0, 0.25, 0.07)], 0.007, CathedralCloister.BRASS)
	horn.lathe([Vector2(0.008, 0), Vector2(0.014, 0.04), Vector2(0.03, 0.09), Vector2(0.062, 0.12), Vector2(0.058, 0.12), Vector2(0.026, 0.088), Vector2(0.006, 0.0)], Vector3(0.0, 0.25, 0.07), CathedralCloister.BRASS, Vector3(62, 0, 0))
	part(horn.build(), Vector3.ZERO)
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0.15), -2.0)
	handle("Play the minutes", Vector3(0.32, 0.34, 0.26), Vector3(0, 0.17, 0.02), func(_player: Player) -> void:
		if _voice.is_speaking():
			_voice.quiet()
			return
		_voice.speak("cathedral_cloister/" + LINES[_next])
		_next = (_next + 1) % LINES.size())


func _process(delta: float) -> void:
	if _voice.playing:
		_roll.rotate_x(delta * 3.0)
