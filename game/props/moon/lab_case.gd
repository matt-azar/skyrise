class_name MoonLabCase
extends Prop
## Dr. Calloway's tray case: fourteen places with a name on each. A rock goes only in its own.

const CELL := Vector2(0.355, 0.27)
const PAPER := "#e8e2d0 r0.9"

var _rocks: MoonLabRocks
var _bed: Node3D
var _shown: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _names: Array[Label3D] = []
var _count: Label3D
var _fifteenth: Node3D
var _was_full := false


func _ready() -> void:
	_bed = pivot(Vector3(0, 0.99, 0.0))
	_bed.rotation.x = deg_to_rad(25)
	box(Vector3(2.54, 0.02, 0.66), Vector3(0, -0.03, 0), "#33413a r0.9", _bed)
	for i: int in 8:
		box(Vector3(0.012, 0.05, 0.62), Vector3((i - 3.5) * CELL.x, 0, -0.01), "#b4b9bb r0.38 m0.75", _bed)
	for z: float in [-0.31, 0.0, 0.31]:
		box(Vector3(CELL.x * 7 + 0.012, 0.05, 0.012), Vector3(0, 0, z - 0.01), "#b4b9bb r0.38 m0.75", _bed)
	_count = words("", 0.034, Vector3(0.9, 0.83, 0.309), Color("f4efe2"), "sign")
	words("LUNAR SAMPLES     DR. I. CALLOWAY", 0.03, Vector3(-0.52, 0.827, 0.309), Color("2a2d2e"), "sign").horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	FloorManager.when_complete(_join)


func _join() -> void:
	_rocks = MoonLabRocks.of(self)
	if _rocks == null:
		return
	for i: int in _rocks.ids.size():
		var id := _rocks.ids[i]
		var cell := pivot(Vector3((i % 7 - 3) * CELL.x, 0, -0.165 + 0.31 * (i / 7)), _bed)
		box(Vector3(0.32, 0.006, 0.062), Vector3(0, -0.012, 0.106), PAPER, cell)
		var label := words(String(_rocks.kinds[id].name), 0.024, Vector3(0, -0.0085, 0.098), Color("26241f"), "typed", cell)
		label.rotation.x = -PI / 2.0
		_names.append(label)
		var number := words("S-%d" % (i + 1), 0.017, Vector3(0, -0.0085, 0.124), Color("a8371f"), "typed", cell)
		number.rotation.x = -PI / 2.0
		_handles.append(handle("", Vector3(CELL.x - 0.02, 0.1, 0.29), Vector3(0, 0.03, 0), func(player: Player) -> void: _use(player, id), cell))
		_shown.append(null)
	_rocks.changed.connect(_show)
	_rocks.hands_changed.connect(_describe)
	_was_full = _rocks.in_case() == _rocks.ids.size()
	if _was_full:
		_open_fifteenth(true)
	_show()


func _use(player: Player, id: String) -> void:
	var rock := _rocks.kinds[id]
	if _rocks.where[id] == MoonLabRocks.CASE:
		if _rocks.give(player, id):
			sound("clink", _bed.position, -8.0, 0.8)
		return
	var has := _rocks.carried()
	if has.is_empty():
		Captions.say(self, String(rock.label))
		return
	if id not in has:
		sound("wrong", _bed.position, -18.0, 0.8)
		Captions.say(self, "Not that one. The label says: " + String(rock.label))
		return
	_rocks.take_from(player, id)
	_rocks.put(id, MoonLabRocks.CASE)
	sound("moon_lab_rock", _bed.position, -4.0, 1.1)
	MoonBase.enter(self, "sample")
	var base := MoonBase.of(self)
	if base != null:
		base.tell(&"sample", {"kind": id})
	var n := _rocks.in_case()
	Captions.say(self, ("%s. That is the one.  %d of %d." % [rock.name, n, _rocks.ids.size()]) if id != "print" else "It fits exactly.  %d of %d." % [n, _rocks.ids.size()])
	if n == _rocks.ids.size() and not _was_full:
		_was_full = true
		MoonBase.enter(self, "case_full")
		get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
			sound("moon_lab_drawer", Vector3(0, 0.6, 0.3), -4.0, 0.7)
			_open_fifteenth(false)
			Captions.say(self, "A drawer slides out below. S-15, and nothing in it yet. She always wants one more."))


## All full: a drawer for one more.
func _open_fifteenth(at_once: bool) -> void:
	if _fifteenth != null:
		return
	_fifteenth = pivot(Vector3(0.32, 0.57, 0.02))
	rounded(Vector3(0.6, 0.02, 0.5), 0.005, Vector3(0, -0.1, 0), "#33413a r0.9", _fifteenth)
	rounded(Vector3(0.62, 0.28, 0.02), 0.006, Vector3(0, 0, 0.26), "#8fa392 r0.5", _fifteenth)
	for side: float in [-0.3, 0.3]:
		box(Vector3(0.012, 0.1, 0.5), Vector3(side, -0.06, 0), "#b4b9bb r0.38 m0.75", _fifteenth)
	box(Vector3(0.3, 0.004, 0.08), Vector3(0, -0.087, 0.16), PAPER, _fifteenth)
	words("S-15", 0.05, Vector3(0, -0.084, 0.16), Color("a8371f"), "typed", _fifteenth).rotation.x = -PI / 2.0
	if at_once:
		_fifteenth.position.z += 0.34
	else:
		create_tween().tween_property(_fifteenth, ^"position:z", 0.36, 1.2).set_trans(Tween.TRANS_SINE)


func _describe() -> void:
	var has := _rocks.carried()
	for i: int in _handles.size():
		var id := _rocks.ids[i]
		var name_of := String(_rocks.kinds[id].name).to_lower() if id != "print" else "one with no name"
		if _rocks.where[id] == MoonLabRocks.CASE:
			_handles[i].prompt = "Take out the " + name_of
		else:
			_handles[i].prompt = ("Read the label: " if has.is_empty() else "Put it here: ") + name_of


func _show() -> void:
	for i: int in _rocks.ids.size():
		var id := _rocks.ids[i]
		var here := _rocks.where[id] == MoonLabRocks.CASE
		if _shown[i] != null:
			_shown[i].queue_free()
			_shown[i] = null
		if here:
			var look := _rocks.model(id)
			look.scale = Vector3.ONE * 0.8
			look.position = Vector3(0, -0.02, -0.035)
			look.rotation.y = -1.1
			_handles[i].get_parent().add_child(look)
			_shown[i] = look
	var n := _rocks.in_case()
	_count.text = "%d OF %d" % [n, _rocks.ids.size()]
	_describe()
