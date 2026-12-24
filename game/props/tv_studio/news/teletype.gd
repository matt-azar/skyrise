extends Prop
## A wire service machine. It clatters out its stories a line at a time while
## somebody is near enough to hear, and the copy can be torn off and read.

const ROWS := 25
const COLUMNS := 42
const PER_SECOND := 13.0
const NEAR := 13.0
const REST := Vector2(16.0, 42.0)

@export var wire := "metro"
@export var label := "METRO"

var _done := 0 # The last story that finished printing.
var _lines: Array = [""]
var _story: Array[String] = []
var _row := 0
var _column := 0.0
var _wait := 4.0
var _sheet: NewsSheet
var _noise: AudioStreamPlayer3D
var _lamp: MeshInstance3D
var _head: MeshInstance3D
var _torn := 0 # Where the copy that is still in the machine begins.


func _ready() -> void:
	remember()
	_noise = loop("loop_tv_teletype", Vector3(0, 0.9, 0), -11.0, 13.0)
	words(label, 0.05, Vector3(0, 0.79, 0.291), Color("f3ead3"), "round")
	_lamp = ball(0.012, Vector3(0.2, 0.83, 0.287), "#4a1410 r0.3")
	_head = box(Vector3(0.02, 0.025, 0.02), Vector3(0, 0.985, -0.01), "chrome")
	_sheet = NewsSheet.make({"lines": _lines, "columns": COLUMNS, "rows": ROWS, "size": [0.34, 0.42], "paper": "#ece6d2", "style": "wire"})
	_sheet.position = Vector3(0, 0.99, -0.03)
	_sheet.rotation.x = -0.32
	add_child(_sheet)
	handle("Tear off the wire copy", Vector3(0.5, 0.75, 0.4), Vector3(0, 1.1, 0), tear)
	_wait = 3.0 + absf(hash(wire) % 90) / 10.0
	_show_finished()


func stories() -> Array:
	return NewsDesk.data().wires[wire]


## True while it is in the middle of a story.
func is_printing() -> bool:
	return _row < _story.size()


## Starts the next story at once.
func start() -> void:
	var next: Dictionary = stories()[(_done + 1) % stories().size()]
	_story = []
	for line: String in next.lines:
		_story.append(NewsDesk.fill(self, line))
	_row = 0
	_column = 0.0
	_lines.append_array(["", "", ""] if _lines.size() > 1 else [""])
	_torn = maxi(_lines.size() - 1, 0)
	if next.get("lead", false):
		var bells := create_tween()
		for i: int in 3:
			bells.tween_callback(sound.bind("tv_bell", Vector3(0, 0.9, 0), -8.0 - i, 1.1))
			bells.tween_interval(0.22)
	_noise.play()


## Prints whatever is left of the story, without the wait.
func finish() -> void:
	while is_printing():
		_print(COLUMNS)


func tear(player: Player) -> void:
	var copy: Array = _lines.slice(_torn)
	if "".join(copy).strip_edges().is_empty():
		Captions.say(self, "Nothing on the wire yet.")
		return
	sound("tv_tear", Vector3(0, 1.05, 0), -6.0)
	var story: Dictionary = stories()[(_done + (1 if is_printing() else 0)) % stories().size()]
	var page := {"lines": copy.duplicate(), "columns": COLUMNS, "rows": 18, "size": [0.25, 0.22], "paper": "#ece6d2", "style": "wire", "headline": story.slug}
	_lines.clear()
	_lines.append("")
	_torn = 0
	_sheet.redraw()
	_wait = minf(_wait, 6.0)
	Hands.of(player).take(NewsSheet.held(page, "Wire copy"))


func capture() -> Variant:
	return _done


func restore(state: Variant) -> void:
	_done = int(state)
	_show_finished()


## A machine that has been running all day has its last story showing.
func _show_finished() -> void:
	_story = []
	_row = 0
	_lines.clear()
	for line: String in stories()[_done % stories().size()].lines:
		_lines.append(NewsDesk.fill(self, line))
	_lines.append("")
	_torn = 0
	_sheet.redraw()


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	var is_near := eye != null and eye.global_position.distance_to(global_position) < NEAR
	if not is_near:
		if _noise.playing:
			_noise.stop()
		return
	if not is_printing():
		_wait -= delta
		if _wait <= 0.0:
			_wait = randf_range(REST.x, REST.y)
			start()
		return
	if not _noise.playing:
		_noise.play()
	var before := int(_column / 3.0)
	_column += PER_SECOND * delta
	if int(_column / 3.0) != before:
		_print(3)
	_head.position.x = fmod(_column, COLUMNS) / COLUMNS * 0.28 - 0.14


func _print(letters: int) -> void:
	var line := _story[_row]
	var have := String(_lines[-1]).length()
	_lines[-1] = line.left(have + letters)
	if have + letters >= line.length():
		_row += 1
		_column = 0.0
		_lines.append("")
		while _lines.size() > ROWS - 1:
			_lines.pop_front()
			_torn = maxi(_torn - 1, 0)
	_sheet.redraw()
	_lamp.mesh.surface_set_material(0, Blocks.material("#ff5a2a g2" if _row % 2 == 0 else "#4a1410 r0.3"))
	if not is_printing():
		_noise.stop()
		_lamp.mesh.surface_set_material(0, Blocks.material("#4a1410 r0.3"))
		_done = (_done + 1) % stories().size()
		if bool(stories()[_done].get("lead", false)):
			var leads := 0
			for i: int in _done + 1:
				leads += 1 if stories()[i].get("lead", false) else 0
			NewsDesk.reach_stage(self, leads - 1)
