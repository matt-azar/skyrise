extends LibDeskProp
## Eight pigeonholes for letters. Each has something in it, and the last is the player's.

const WIDE := 1.36
const NAMES: Array[String] = ["pym", "adeyemi", "wren", "halloran", "sorrel", "lanthorn", "night", "you"]

var _open: Document


func _ready() -> void:
	var paper: Array[Array] = []
	for i: int in 8:
		var at := hole(i)
		var plate := words(String((LibDeskWords.all().pigeonholes as Dictionary)[NAMES[i]]), 0.021, Vector3(at.x, (0.017 if i >= 4 else 0.332), 0.1665), Color("2a2010"), "serif_bold")
		plate.shaded = true
		plate.visibility_range_end = 5.0
		for k: int in 2 + i % 3:
			paper.append([Ironwork.box(Vector3(0.2 + (k * i) % 3 * 0.03, 0.004 + (i + k) % 3 * 0.004, 0.24), 0.0, ["#e4d9bd r0.95", "#d9c9a0 r0.95", "#cfc4a8 r0.95"][(i + k) % 3]), Transform3D(Basis(Vector3.UP, ((i * 3 + k * 5) % 7 - 3) * 0.05), Vector3(at.x + ((i + k) % 3 - 1) * 0.02, at.y + 0.008 + k * 0.012, 0.0))])
		handle("Read the note under “%s”" % String((LibDeskWords.all().pigeonholes as Dictionary)[NAMES[i]]), Vector3(0.31, 0.27, 0.06), Vector3(at.x, at.y + 0.15, 0.15), _read.bind(i))
	part(Ironwork.join(paper), Vector3.ZERO)


func hole(i: int) -> Vector3:
	return Vector3((i % 4 - 1.5) * WIDE / 4.0, 0.035 if i >= 4 else 0.345, 0.0)


## Which note is in a pigeonhole now.
func note(i: int) -> String:
	if NAMES[i] != "you":
		return "lib_desk/to_" + NAMES[i]
	var library := Lanthorn.of(self)
	if library != null and bool(library.memory.get("overdue_back", false)):
		return "lib_desk/to_you_overdue"
	if library != null and library.has_stamp("borrowed"):
		return "lib_desk/to_you_borrowed"
	return "lib_desk/to_you_ticket" if library != null and library.has_stamp("ticket") else "lib_desk/to_you"


func _read(player: Player, i: int) -> void:
	if is_instance_valid(_open):
		return
	_open = Document.new()
	_open.text = note(i)
	_open.position = hole(i) + Vector3(0, 0.03, 0.08)
	add_child(_open)
	_open.collision_layer = 0
	_open.finished.connect(_put_back.bind(_open), CONNECT_DEFERRED)
	_open.use(player)


func _put_back(paper: Document) -> void:
	if not is_inside_tree():
		return
	await pause(0.35)
	if is_instance_valid(paper):
		paper.queue_free()
