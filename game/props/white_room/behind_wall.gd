extends Prop
## The wall of questions. A and D go from card to card. What the player told the
## machine is written under the questions it has asked.

const SIZE := Vector2(4.0, 2.0)
const GRID := Vector2i(6, 3)
const NEAR := 0.86

var _station: PropStation
var _card := -1
var _notes: Array[Label3D] = []
var _room: WhiteRoom


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = WhiteRoomKit.picture("questions", 0.2)
	part(quad, Vector3(0, 0, 0.025))
	box(Vector3(SIZE.x + 0.08, SIZE.y + 0.08, 0.04), Vector3.ZERO, WhiteRoomKit.DARK)
	var asked: Array = WhiteRoomKit.data().questions
	for i: int in asked.size():
		var note := words("", 0.085, _middle(i) + Vector3(-0.02, -0.17, 0.004), Color("a8402c"), "hand")
		note.visibility_range_end = 9.0
		_notes.append(note)
	_station = station("Read the questions", "[WASD]  Another card      [Space]  Closer, farther      [Esc]  Step back",
			Vector3(SIZE.x, SIZE.y, 0.06), Vector3(0, 0, 0.01), Vector3(0, 0, 2.1), Vector3.ZERO)
	_station.field_of_view = 58.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_card = -1
		_show())
	_room = WhiteRoom.of(self)
	if _room != null:
		_room.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"makers_answer":
				_write())
		_room.restored.connect(_write)
	set_process(false)


func _middle(i: int) -> Vector3:
	return Vector3((i % GRID.x + 0.5) / GRID.x * SIZE.x - SIZE.x / 2.0, SIZE.y / 2.0 - (i / GRID.x + 0.5) / GRID.y * SIZE.y, 0.025)


func _write() -> void:
	var answers: Dictionary = _room.memory.get(WhiteRoomAsker.KEPT, {})
	var asked: Array = WhiteRoomKit.data().questions
	for i: int in asked.size():
		var said: String = answers.get(asked[i].id, "")
		_notes[i].text = "It says " + said + "." if not said.is_empty() else ""


func _on_pressed(event: InputEvent) -> void:
	var step := 0
	if event.is_action_pressed(&"right"):
		step = 1
	elif event.is_action_pressed(&"left"):
		step = -1
	elif event.is_action_pressed(&"back"):
		step = GRID.x
	elif event.is_action_pressed(&"forward"):
		step = -GRID.x
	elif event.is_action_pressed(&"fire") and _station.is_held():
		_card = -1 if _card >= 0 else 0
		_show()
		return
	if step != 0:
		_card = 0 if _card < 0 else posmod(_card + step, GRID.x * GRID.y)
		sound("page", _middle(_card), -22.0, 1.3)
		_show()


func _show() -> void:
	set_process(true)


func _process(delta: float) -> void:
	if not _station.in_use():
		set_process(false)
		return
	var to := Vector3(0, 0, 2.1) if _card < 0 else _middle(_card) + Vector3(0, 0, NEAR)
	_station.view.position = _station.view.position.lerp(to - _station.position, 1.0 - exp(-9.0 * delta))
