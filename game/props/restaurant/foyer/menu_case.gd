extends Prop
## The menu by the door, in a lit case. It follows whatever was printed in the office last.

const FRONT := 0.041

var lit := true

var _title: Label3D
var _motto: Label3D
var _switch: Interactable
var _bulbs: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	var ink := Color("2a2018")
	_title = words("", 0.062, Vector3(0, 1.88, FRONT), Color("14565c"), "script")
	words("The menu of the evening", 0.024, Vector3(0, 1.815, FRONT), Color("7a5a2a"), "serif_italic")
	var names := PackedStringArray()
	for course: String in Personne.COURSES:
		names.append(Personne.COURSES[course][0])
	words("\n".join(names), 0.032, Vector3(0, 1.585, FRONT), ink, "script").line_spacing = 4.0
	_motto = words("", 0.023, Vector3(0, 1.3, FRONT), Color("7a5a2a"), "serif_italic")
	_motto.width = 0.44 / _motto.pixel_size
	_motto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words("Prices are given on request, and forgotten.", 0.016, Vector3(0, 1.225, FRONT), ink, "serif_italic")
	var pane := box(Vector3(0.5, 0.78, 0.002), Vector3(0, 1.57, 0.058), "#dcebe4 r0.05 a0.1")
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]:
		_bulbs.append(ball(0.028, Vector3(side * 0.1, 2.085, 0.12), "#fff0c8 g3"))
	var look := station("Read the menu", "[Esc]  Step back", Vector3(0.5, 0.78, 0.03), Vector3(0, 1.57, 0.06), Vector3(0, 1.57, 0.95), Vector3(0, 1.57, 0))
	look.event_name = &"item_read"
	look.field_of_view = 55.0
	_switch = handle("", Vector3(0.4, 0.14, 0.18), Vector3(0, 2.11, 0.1), func(_player: Player) -> void:
		lit = not lit
		sound("click", Vector3(0, 2.1, 0.1), -10.0)
		_show())
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.restored.connect(_show)
		restaurant.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"menu":
				_show())
	_show()
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = bool(state)
	_show()


func _show() -> void:
	var restaurant := Personne.of(self)
	var printed: Dictionary = restaurant.memory.get("menu", {}) if restaurant != null else {}
	_title.text = String(printed.get("title", "Personne"))
	_title.pixel_size = 0.062 / 64.0 * minf(1.0, 14.0 / maxf(_title.text.length(), 1.0))
	_motto.text = String(printed.get("motto", "Served to everybody. Eaten by nobody."))
	for bulb: MeshInstance3D in _bulbs:
		bulb.set_surface_override_material(0, null if lit else Blocks.material("#8a8472 r0.3"))
	_switch.prompt = "Switch the light off" if lit else "Switch the light on"
