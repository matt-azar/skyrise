class_name RestDiningLectern
extends Prop
## The evening's menu on a lectern. A course can be ordered here, and a gilt lily
## marks each one that has been served.

const ROW := 0.056
const INK := Color("1d2a2c")
const FAINT := Color("7a6a4c")
const WHERE: Dictionary[String, String] = {"larder": "in the cold larder", "kitchen": "in the kitchen", "carts": "at a trolley in this room", "pastry": "in the pastry kitchen"}

var ordered: Array[String] = []

var _title: Label3D
var _names: Dictionary[String, Label3D] = {}
var _marks: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}
var _star: Node3D


func _ready() -> void:
	remember()
	var page := pivot(Vector3(0, 1.176, 0.012)) # Lies on the slope of the board.
	page.rotation.x = deg_to_rad(38.0 - 90.0)
	box(Vector3(0.52, 0.62, 0.004), Vector3.ZERO, "#efe8d6 r0.8", page)
	for y: float in [0.297, -0.297]:
		box(Vector3(0.5, 0.004, 0.001), Vector3(0, y, 0.003), "#1f6468 r0.6", page)
	rounded(Vector3(0.6, 0.02, 0.03), 0.006, Vector3(0, -0.335, 0.012), "rest_wood_loose", page)
	_title = words("This Evening", 0.062, Vector3(0, 0.242, 0.004), Color("14565c"), "script", page)
	var courses := Personne.COURSES.keys()
	for i: int in courses.size():
		var id: String = courses[i]
		var y := 0.155 - ROW * i
		var label := words("", 0.036, Vector3(-0.19, y, 0.004), INK, "serif_italic", page)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_names[id] = label
		var mark := pivot(Vector3(-0.222, y, 0.004), page)
		for k: int in 3:
			rounded(Vector3(0.007, 0.028, 0.003), 0.001, Vector3((k - 1) * 0.008, 0, 0), "#b08a45 r0.34 m0.85", mark).rotation.z = -(k - 1) * 0.5
		_marks[id] = mark
		_handles[id] = handle("", Vector3(0.5, ROW * 0.94, 0.03), Vector3(0, y, 0.01), func(_player: Player) -> void: order(id), page)
	_star = pivot(Vector3(0, -0.262, 0.005), page)
	for i: int in 3:
		for k: int in 5:
			rounded(Vector3(0.008, 0.026, 0.003), 0.001, Vector3((i - 1) * 0.05 - sin(k * TAU / 5.0) * 0.009, cos(k * TAU / 5.0) * 0.009, 0), "#b08a45 r0.34 m0.85", _star).rotation.z = k * TAU / 5.0
	Blocks.light_from_probes(self)
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.restored.connect(_show)
		restaurant.served.connect(func(_course: String, _quality: float) -> void: _show())
		restaurant.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"menu" or what == &"star":
				_show())
	_show()


## Sends a course to whoever makes it.
func order(id: String) -> void:
	var restaurant := Personne.of(self)
	if restaurant != null and restaurant.has_served(id):
		Captions.say(self, "This course has already been served.")
		return
	if id in ordered:
		Captions.say(self, "This course is already ordered. It is made %s." % WHERE[Personne.COURSES[id][1]])
		return
	ordered.append(id)
	sound("restaurant_dining_pencil", Vector3(0, 1.2, 0), -6.0)
	if restaurant != null:
		restaurant.tell(&"ticket", {"course": id})
	if ordered.size() == 1:
		RestDiningTube.answer(self, "order")
	else:
		Captions.say(self, "It is made %s." % WHERE[Personne.COURSES[id][1]])
	_show()


func capture() -> Variant:
	return ordered


func restore(state: Variant) -> void:
	ordered.clear()
	for id: Variant in state as Array:
		if Personne.COURSES.has(String(id)):
			ordered.append(String(id))
	_show()


func is_marked(id: String) -> bool:
	return _marks[id].visible


func _show() -> void:
	var restaurant := Personne.of(self)
	var printed: Dictionary = restaurant.memory.get("menu", {}) if restaurant != null else {}
	var title := String(printed.get("title", ""))
	_title.text = "This Evening" if title.is_empty() else title
	_title.pixel_size = 0.062 / 64.0 * minf(1.0, 20.0 / maxf(_title.text.length(), 1.0))
	for id: String in _names:
		var served := restaurant != null and restaurant.has_served(id)
		_names[id].text = String(Personne.COURSES[id][0]) + ("     ordered" if id in ordered and not served else "")
		_names[id].modulate = FAINT if served else INK
		_marks[id].visible = served
		var course := String(Personne.COURSES[id][0])
		_handles[id].prompt = course + ", served" if served else course + ", ordered" if id in ordered else "Order the " + course.to_lower()
	for i: int in _star.get_child_count(): # Two of them are old. The third is for tonight.
		(_star.get_child(i) as Node3D).visible = i < 10 or (restaurant != null and restaurant.has_star())
