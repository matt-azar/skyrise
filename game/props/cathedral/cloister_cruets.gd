extends Prop
## Two cruets on a tray, one for wine and one for water. The player fills them for the next service.

const PLACES := {"wine": Vector3(-0.055, 0.006, 0), "water": Vector3(0.055, 0.006, 0)}
const PAINT := {"wine": "#5a1220 r0.08", "water": "#c4d6da r0.05"}

var filled := false

var _inside: Array[Node3D] = []
var _touch: Interactable


func _ready() -> void:
	remember()
	for id: String in PLACES:
		var cruet := part(LibThings.mesh("cloister_cruets", "cruet", "cathedral"), PLACES[id])
		cruet.rotation.y = PI if id == "wine" else 0.0
		var level := BowlingAssembly.new()
		level.lathe([Vector2(0, 0.012), Vector2(0.0225, 0.0125), Vector2(0.0275, 0.019), Vector2(0.0315, 0.040), Vector2(0.0285, 0.062), Vector2(0.0225, 0.0725), Vector2(0, 0.0725)], Vector3.ZERO, PAINT[id], Vector3.ZERO, 20)
		_inside.append(part(level.build(), PLACES[id]))
	_touch = handle("", Vector3(0.26, 0.2, 0.2), Vector3(0, 0.09, 0), _use)
	_show()


func _use(_player: Player) -> void:
	filled = not filled
	sound("greenhouse_pour", Vector3(0, 0.1, 0), -18.0, 1.7)
	Captions.say(self, "One cruet has wine, and the other has water." if filled else "The cruets are empty.")
	_show()


func _show() -> void:
	for level: Node3D in _inside:
		level.visible = filled
	_touch.prompt = "Empty the cruets" if filled else "Fill the cruets"


func capture() -> Dictionary:
	return {"filled": filled}


func restore(state: Dictionary) -> void:
	filled = bool(state.get("filled", false))
	_show()
