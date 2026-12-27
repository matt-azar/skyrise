class_name LibChildrenTrain
extends Prop
## A wooden train with a letter block on each wagon. Type a word, and it takes it round
## by the tunnel.

const MOST := 8
const TOP := 0.52
const GAP := 0.092
const EDGE := 0.056
const HOME := -0.39 ## The engine's x at rest.
const TUNNEL := 0.62
const HINT := "[A]–[Z]  Add a letter      [Backspace]  Remove      [Enter]  Send the train      [Esc]  Leave"
const INKS: Array[String] = ["8a2620", "27477f", "2f5a38", "a0701c"]

var word := "READ"

var _station: PropStation
var _engine: Node3D
var _wagons: Array[Node3D] = []
var _letters: Array[Label3D] = []
var _trip := -1.0 # 0 to 2 while the train is out: into the tunnel, and in again at the start.


func _ready() -> void:
	remember()
	for z: float in [-0.022, 0.022]:
		box(Vector3(1.36, 0.008, 0.008), Vector3(0, TOP + 0.004, z), "#8a6238 r0.6")
	for i: int in 23:
		box(Vector3(0.018, 0.003, 0.075), Vector3(-0.66 + i * 0.06, TOP + 0.0015, 0), "#5a3f26 r0.7")
	# Two tunnels made of books, one at each end of the table
	for side: float in [-1.0, 1.0]:
		_tunnel(side)
	_make_engine()
	for i: int in MOST:
		_make_wagon(i)
	_station = station("Spell a word", HINT, Vector3(1.3, 0.26, 0.3), Vector3(0, TOP + 0.12, 0), Vector3(0, TOP + 0.4, 0.82), Vector3(0, TOP + 0.05, 0))
	_station.field_of_view = 50.0
	_station.pressed.connect(_on_pressed)
	_show()
	_place(0.0)


## Two books on their long edges, and one across them.
func _tunnel(side: float) -> void:
	var sides := "Red Blue" if side < 0 else "Green Oxblood"
	for i: int in 2:
		var z := -0.085 if i == 0 else 0.085
		# On its front edge, along the track, its spine up.
		var book := part(LibThings.mesh("books", sides.get_slice(" ", i)), Vector3(side * TUNNEL, TOP, z))
		var size := book.mesh.get_aabb()
		book.basis = Basis(Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT)
		book.scale = Vector3(0.14 / size.size.x, 1.0, 0.9)
		book.position += Vector3(0, size.end.x * book.scale.x, size.size.y / 2.0)
	var roof := part(LibThings.mesh("books", "Plum" if side > 0 else "Ochre"), Vector3(side * TUNNEL, TOP + 0.1405, 0))
	roof.scale = Vector3(1.45, 1.1, 1.2)
	roof.rotation.y = side * 0.06 + (PI if side > 0 else 0.0)
	box(Vector3(0.004, 0.13, 0.13), Vector3(side * (TUNNEL + 0.08), TOP + 0.07, 0), "#14110f r1")


func _make_engine() -> void:
	_engine = pivot(Vector3.ZERO)
	part(LibThings.mesh("train", "Engine"), Vector3.ZERO, _engine)


func _make_wagon(i: int) -> void:
	var wagon := pivot(Vector3.ZERO)
	part(LibThings.mesh("train", "Wagon"), Vector3.ZERO, wagon)
	var block := pivot(Vector3(0, 0.031 + EDGE / 2, 0), wagon)
	block.name = "Block"
	var cube := part(LibThings.mesh("train", "Block"), Vector3.ZERO, block)
	cube.scale = Vector3.ONE * EDGE / 0.052
	cube.set_surface_override_material(1, Blocks.material("#%s r0.6" % INKS[i % 4]))
	_letters.append(words("A", 0.04, Vector3(0, 0, EDGE / 2 + 0.001), Color(INKS[i % 4]), "serif_bold", block))
	_wagons.append(wagon)


func _on_pressed(event: InputEvent) -> void:
	if not (event is InputEventKey and event.is_pressed() and not event.is_echo()) or _trip >= 0.0:
		return
	var code := (event as InputEventKey).physical_keycode
	if code >= KEY_A and code <= KEY_Z and word.length() < MOST:
		word += OS.get_keycode_string((event as InputEventKey).keycode if (event as InputEventKey).keycode >= KEY_A and (event as InputEventKey).keycode <= KEY_Z else code)
		sound("lib_children_block", Vector3(0, TOP, 0), -7.0, randf_range(0.92, 1.1))
	elif code == KEY_SPACE and word.length() > 0 and word.length() < MOST:
		word += " "
	elif code == KEY_BACKSPACE and not word.is_empty():
		word = word.left(-1)
		sound("lib_children_block", Vector3(0, TOP, 0), -10.0, 0.8)
	elif code in [KEY_ENTER, KEY_KP_ENTER]:
		send()
	_show()


## Sends the train through the tunnels and home.
func send() -> void:
	if _trip >= 0.0 or word.strip_edges().is_empty():
		return
	_trip = 0.0
	sound("lib_children_owl", Vector3(-0.4, TOP, 0), -9.0, 1.5)
	sound("lib_children_crank", Vector3(0, TOP, 0), -14.0, 1.2)


func is_out() -> bool:
	return _trip >= 0.0


func _show() -> void:
	for i: int in MOST:
		var here := i < word.length() and word[i] != " "
		(_wagons[i].get_node(^"Block") as Node3D).visible = here
		if here:
			_letters[i].text = word[i]


func _process(delta: float) -> void:
	if _trip < 0.0:
		return
	_trip += delta * 0.42
	if _trip >= 2.0:
		_trip = -1.0
		_place(0.0)
		sound("lib_children_block", Vector3(HOME, TOP, 0), -9.0, 0.7)
	else:
		var out := smoothstep(0.0, 1.0, _trip) if _trip < 1.0 else 1.0 - smoothstep(0.0, 1.0, _trip - 1.0)
		_place(-out * 1.12 if _trip < 1.0 else out * 1.12)


## The train goes left, and comes in again from the right.
func _place(shift: float) -> void:
	for i: int in MOST + 1:
		var car: Node3D = _engine if i == 0 else _wagons[i - 1]
		var x := HOME + i * GAP + shift
		car.position = Vector3(x, TOP, 0)
		car.visible = absf(x) < TUNNEL + 0.06


func capture() -> Variant:
	return word


func restore(state: Variant) -> void:
	word = String(state).left(MOST)
	_trip = -1.0
	_show()
	_place(0.0)
