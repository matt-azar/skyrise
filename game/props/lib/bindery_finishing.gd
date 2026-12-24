class_name LibBinderyFinishing
extends LibBinderyBench
## The right end of the island. Gold leaf goes on the cover, a hot tool stamps the
## title, and a rag takes away the gold that did not hold. Then the book needs a shelf.

const AT := Vector3(0.62, 1.0, 0.1)
const STOVE := Vector3(1.0, 1.05, -0.22)

var _book: Node3D
var _gold: MeshInstance3D
var _tool: Node3D
var _tip: MeshInstance3D
var _rag: MeshInstance3D
var _title: Label3D
var _shelves: Array[String] = []


func _ready() -> void:
	stage = "gild"
	_tool = pivot(STOVE)
	part(Ironwork.join([
		[Ironwork.spun([Vector2(0, 0.05), Vector2(0.006, 0.05), Vector2(0.006, 0.1), Vector2(0.013, 0.12), Vector2(0.015, 0.18), Vector2(0.009, 0.215), Vector2(0, 0.22)], "lib_oak_loose", 12), Vector3.ZERO],
		[Ironwork.box(Vector3(0.05, 0.05, 0.014), 0.004, "lib_brass_loose"), Vector3(0, 0.03, 0)],
	] as Array[Array]), Vector3.ZERO, _tool)
	_tip = part(Ironwork.box(Vector3(0.046, 0.006, 0.01), 0.001, "#ff8a3a g1.2"), Vector3(0, 0.003, 0), _tool)
	_rag = part(Ironwork.box(Vector3(0.07, 0.02, 0.05), 0.009, "#c9bfa6 r1"), AT + Vector3(0.2, -0.06, 0.12))
	bench("Stamp the title in gold", Vector3(1.0, 0.36, 0.8), Vector3(0.68, 1.02, 0.02), AT + Vector3(0.02, 0.42, 0.36), AT + Vector3(0.01, 0, -0.02))
	steps = [
		{"say": "Hold [E]: lay on the gold leaf, and don't breathe", "seconds": 1.1, "sound": "brush", "move": _lay},
		{"say": "Hold [E]: press the hot tool", "seconds": 2.2, "beats": 3, "sound": "stamp", "move": _stamp},
		{"say": "Hold [E]: rub away what didn't take", "seconds": 1.6, "beats": 5, "sound": "rub", "move": _rub},
		{"say": "", "pick": _pick, "start": _find_shelves, "move": func(_t: float) -> void: pass},
	]


func idle_name() -> String:
	return "the finishing bench"


func tell_step() -> void:
	if phase() == 3:
		_station.say_hint("[A] [D]  Where it will live: %s     [E]  Finish it" % LibBinderyJob.SHELVES[String(job().case)])
	else:
		super()


func _find_shelves() -> void:
	_shelves = LibBinderyJob.shelves(self)
	if not job().case in _shelves and not _shelves.is_empty():
		job().case = _shelves[0]


func _pick(x: int, y: int) -> void:
	if not _shelves.is_empty():
		job().case = _shelves[posmod(_shelves.find(String(job().case)) + x + y, _shelves.size())]


func _rest(standing: int) -> void:
	if _book != null:
		_book.queue_free()
		_book = null
	_tool.transform = Transform3D(Basis(Vector3.BACK, 0.9), STOVE + Vector3(-0.04, 0.0, 0))
	_rag.position = AT + Vector3(0.2, -0.08, 0.14)
	if standing != 0:
		return
	_find_shelves()
	var about := LibBinderyJob.entry(self, LibBinderyJob.free_number(self))
	_book = LibVolume.build(about)
	_book.position = AT
	add_child(_book)
	_title = null
	for label: Node in _book.find_children("*", "Label3D", true, false): # The last one is on the front.
		_title = label as Label3D
	var measure := LibBooks.size(about)
	_gold = part(Ironwork.box(Vector3(measure.x * 0.7, 0.0005, 0.06), 0.0, "#e6b84c r0.25 m0.9"), Vector3(_title.position.x, measure.z + 0.0018, _title.position.z), _book)
	_gold.hide()
	_title.hide()
	Blocks.light_from_probes(_book)


func _lay(t: float) -> void:
	if _book == null:
		return
	_gold.visible = t > 0.05
	_gold.scale.x = maxf(smoothstep(0.0, 1.0, t), 0.01)


func _stamp(t: float) -> void:
	if _book == null:
		return
	_gold.visible = true
	var there := AT + _gold.position
	if t <= 0.0 or t >= 1.0:
		_tool.transform = Transform3D(Basis(Vector3.BACK, 0.9), STOVE + Vector3(-0.04, 0.0, 0))
		return
	var beat := fposmod(t * 3.0, 1.0)
	var lifted := 0.07 * (1.0 - smoothstep(0.1, 0.35, beat) + smoothstep(0.75, 1.0, beat))
	_tool.transform = Transform3D(Basis.IDENTITY, there + Vector3((int(t * 3.0) - 1) * 0.028, 0.0004 + lifted, 0))


func _rub(t: float) -> void:
	if _book == null:
		return
	_gold.visible = t < 0.9
	_gold.scale = Vector3(1.0, 1.0, maxf(1.0 - t, 0.02))
	_title.visible = t > 0.12
	_title.modulate = Color("d9a83c")
	if t > 0.0 and t < 1.0:
		_rag.position = AT + _gold.position + Vector3(0.035 * sin(t * 24.0), 0.012, lerpf(-0.02, 0.025, t))
	else:
		_rag.position = AT + Vector3(0.2, -0.08, 0.14)


## The book is real now. The player holds the first copy, which is the only one.
func _done() -> void:
	var player := _station.player
	var place := LibBinderyJob.SHELVES[String(job().case)]
	var id := LibBinderyJob.finish(self)
	if id.is_empty():
		job().phase = 3
		_mine = true
		_station.leave()
		Captions.say(self, "Twelve is as many as I can keep a card for. Take one apart at the desk first. T. W.", 5.0)
		_show()
		return
	_station.leave()
	sound("lib_bindery_knock", AT, -8.0, 0.7)
	if player != null:
		Hands.of(player).take(LibVolume.make(id, self))
		get_tree().call_group(&"lib_cases", &"refresh")
	Captions.say(self, "%s. [F] to read it. Its place: %s." % [LibBooks.entry(id, self).mark, place], 6.0)
