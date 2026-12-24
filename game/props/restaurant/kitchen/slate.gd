extends Prop
## The blackboard with the evening's work. A course is struck out once it has been served.

const NAMES: Array[Array] = [["oysters", "Oysters. Gaspard"], ["consomme", "Consommé. Clear, or not at all"], ["sole", "Sole. Turn it ONCE"], ["sorbet", "Sorbet. Gaspard has the ice"], ["duck", "Duck. Mind the press"], ["cheese", "Cheese. Do not wake the blue one"], ["souffle", "Soufflé. Nobody opens the oven"]]

var _lines: Dictionary[String, Label3D] = {}
var _strokes: Dictionary[String, MeshInstance3D] = {}
var _foot: Label3D


func _ready() -> void:
	part(RestKitchen.join([[RestKitchen.block(Vector3(1.7, 1.12, 0.03), RestKitchen.DARK, 0.01), Vector3(0, 0, 0.015)], [RestKitchen.block(Vector3(1.6, 1.02, 0.006), "#1b2220 r0.95"), Vector3(0, 0, 0.031)], [RestKitchen.block(Vector3(1.0, 0.02, 0.07), RestKitchen.DARK, 0.006), Vector3(0, -0.565, 0.05)], [RestKitchen.block(Vector3(0.07, 0.014, 0.014), "#f4f1e6 r0.95", 0.006), Vector3(0.2, -0.548, 0.06)], [RestKitchen.block(Vector3(0.11, 0.03, 0.045), "#6a5a48 r0.95", 0.006), Vector3(-0.2, -0.54, 0.055)]]), Vector3.ZERO)
	var chalk := Color("ece6d4")
	words("TONIGHT", 0.1, Vector3(0, 0.42, 0.036), Color("e2b65c"), "deco")
	for i: int in NAMES.size():
		var line := words(NAMES[i][1], 0.082, Vector3(-0.72, 0.29 - i * 0.098, 0.036), chalk, "hand")
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_lines[NAMES[i][0]] = line
		var stroke := box(Vector3(0.62, 0.007, 0.001), Vector3(-0.42, 0.284 - i * 0.098, 0.038), "#ece6d4 r0.95")
		stroke.rotation.z = 0.012 * (1 - 2 * (i % 2))
		_strokes[NAMES[i][0]] = stroke
	_foot = words("", 0.075, Vector3(0, -0.435, 0.036), Color("e2b65c"), "hand")
	handle("The evening's work", Vector3(1.6, 1.0, 0.08), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		var restaurant := Personne.of(self)
		var done := restaurant.count_served() if restaurant != null else 0
		Captions.say(self, "Seven courses, one cover." if done == 0 else "Everything has gone out. Nothing has come back." if done == 7 else "%d gone out, %d to go. One cover." % [done, 7 - done]))
	FloorManager.when_complete(_listen)
	Blocks.light_from_probes(self)
	_show()


func _listen() -> void:
	var restaurant := Personne.of(self)
	if restaurant == null:
		return
	restaurant.served.connect(func(_course: String, _quality: float) -> void: _show())
	restaurant.restored.connect(_show)
	_show()


func _show() -> void:
	var restaurant := Personne.of(self)
	for id: String in _lines:
		var done := restaurant != null and restaurant.has_served(id)
		_strokes[id].visible = done
		_lines[id].modulate = Color("8f9288") if done else Color("ece6d4")
	_foot.text = "All of it. He ate all of it." if restaurant != null and restaurant.has_star() else "Covers: 1. As usual."
