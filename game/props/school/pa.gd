extends Prop
## The microphone on the principal's desk. Press a card's number, and it is said
## for you, in every hall, and once more from the far end.

const LINES: Array[String] = ["bus", "lost", "chairs", "summer", "you"]
const CARDS: Array[String] = ["Bus six", "The mitten", "Chairs", "Summer", "Whoever is upstairs"]

var _lit: MeshInstance3D
var _station: PropStation


func _ready() -> void:
	_lit = ball(0.008, Vector3(0.06, 0.055, 0.05), "#5a1a14 r0.3")
	_station = station("Use the microphone", "[1] - [5]  Make an announcement      [Esc]  Step back", Vector3(0.24, 0.42, 0.24), Vector3(0, 0.2, 0), Vector3(0, 0.56, 0.5), Vector3(0, 0.22, 0))
	_station.began.connect(func() -> void: Captions.offer(self, CARDS))
	_station.finished.connect(func() -> void: Captions.offer(self, []))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var picked := Captions.picked(event)
		if picked >= 0 and picked < LINES.size():
			announce(picked))


func announce(which: int) -> void:
	var school := School.of(self)
	if school == null:
		return
	sound("school_mic_key", Vector3(0.06, 0.05, 0.05), -6.0)
	fact("school_pa")
	_lit.mesh.surface_set_material(0, Blocks.material("#ff4a30 r0.3 g3"))
	await school.announce("pa_" + LINES[which], "far_" + LINES[which])
	if is_inside_tree():
		_lit.mesh.surface_set_material(0, Blocks.material("#5a1a14 r0.3"))
