class_name LullCameraCustomers
extends Prop
## Pigeonholes full of folders with customers' names, waiting to be called for. Any of
## them comes out and opens. The names and slips are in data/jazz_club/camera_customers.json.
## The origin is on the wall at floor level, facing +Z.

const DATA := "res://data/jazz_club/camera_customers.json"
const COLUMNS := 7
const CELL := Vector2(0.26, 0.34)
const LOW := 0.72

var _people: Array = []
var _shown: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _out := -1
var _held: Held


func _ready() -> void:
	_people = Building.read_json(DATA).folders
	var rows := ceili(_people.size() / float(COLUMNS))
	var wide := COLUMNS * CELL.x
	var tall := rows * CELL.y
	var shelf := pivot(Vector3.ZERO)
	LullCameraKit.block(shelf, Vector3(wide + 0.04, tall + 0.04, 0.012), Vector3(0, LOW + tall / 2.0, 0.008), LullCameraKit.CHERRY)
	for i: int in rows + 1:
		LullCameraKit.block(shelf, Vector3(wide + 0.044, 0.016, 0.26), Vector3(0, LOW + i * CELL.y, 0.13), LullCameraKit.CHERRY)
	for i: int in COLUMNS + 1:
		LullCameraKit.block(shelf, Vector3(0.014, tall, 0.25), Vector3((i - COLUMNS / 2.0) * CELL.x, LOW + tall / 2.0, 0.125), LullCameraKit.CHERRY)
	for i: int in _people.size():
		var at := Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * CELL.x, LOW + (rows - 1 - i / COLUMNS) * CELL.y + 0.008, 0.13)
		LullCameraKit.block(shelf, Vector3(0.12, 0.022, 0.003), at + Vector3(0, -0.008, 0.131), "#c77a55 r0.3 m0.9", 0.001)
		var stack := pivot(at)
		for k: int in 2 + i * 5 % 4:
			var one := LullCameraKit.block(stack, Vector3(0.004, 0.27, 0.225), Vector3(-0.07 + k * 0.011, 0.137, 0.0), LullCameraPhoto.CARD if (i + k) % 4 != 0 else "#e6dabd r0.7", 0.0012)
			one.rotation.z = -0.09 - k * 0.012
		LullCameraKit.merge(stack)
		var mine := pivot(at + Vector3(0.045, 0.137, 0.012))
		LullCameraKit.block(mine, Vector3(0.0045, 0.27, 0.23), Vector3.ZERO, LullCameraPhoto.CARD, 0.0014)
		LullCameraKit.block(mine, Vector3(0.07, 0.03, 0.0012), Vector3(-0.03, 0.09, 0.116), "#e6dabd r0.8", 0.0004)
		LullCameraKit.merge(mine)
		var tag := words(_people[i].name, 0.022, Vector3(-0.03, 0.09, 0.1172), Color("#26304a"), "hand", mine)
		tag.pixel_size = minf(tag.pixel_size, 0.066 / maxf(Lettering.font("hand").get_string_size(_people[i].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x, 1.0))
		mine.rotation.z = -0.05
		_shown.append(mine)
		_handles.append(handle("Folder: " + String(_people[i].name), Vector3(CELL.x - 0.03, CELL.y - 0.04, 0.26), at + Vector3(0, 0.15, 0.02), _take.bind(i)))
	LullCameraKit.merge(shelf)
	Blocks.add_shape(self, "Shelf", Vector3(wide, LOW + tall, 0.26), Vector3(0, (LOW + tall) / 2.0, 0.13))


func _take(by: Player, i: int) -> void:
	if _out >= 0 and is_instance_valid(_held) and Hands.of(by).item == _held:
		Hands.of(by).discard()
		_back()
		return
	if _out >= 0:
		return
	var about: Dictionary = _people[i]
	_held = Held.new(&"lull_customer", "Folder, " + String(about.name), Vector3(0.29, 0.012, 0.245))
	var stand := pivot(Vector3(0, 0.006, 0), _held)
	stand.rotation.x = -PI / 2.0
	var cover := _folder(stand, about)
	var low := Transform3D(Basis.from_euler(Vector3(1.22, -0.1, 0)), Vector3(0.17, -0.17, -0.44))
	_held.pose = low
	_held.verb = "Open it"
	_held.data = {"open": false}
	var held := _held
	held.on_use = func(player: Player) -> void:
		held.data.open = not bool(held.data.open)
		held.pose = Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0)), Vector3(0, 0, -0.28)) if held.data.open else low
		held.create_tween().tween_property(cover, ^"rotation:y", -2.6 if held.data.open else 0.0, 0.45).set_trans(Tween.TRANS_SINE)
		held.create_tween().tween_property(held, ^"transform", held.pose, 0.2).set_trans(Tween.TRANS_SINE)
		held.verb = "Close it" if held.data.open else "Open it"
		Sounds.play(held, "page", Vector3.ZERO, -12.0)
		Hands.of(player).describe()
	held.tree_exited.connect(func() -> void: _check.call_deferred())
	_out = i
	_shown[i].hide()
	for one: Interactable in _handles:
		one.prompt = "Put the folder back"
	sound("page", _shown[i].position, -10.0)
	Hands.of(by).take(held)


func _folder(home: Node3D, about: Dictionary) -> Node3D:
	LullCameraKit.block(home, Vector3(0.29, 0.245, 0.003), Vector3(0, 0, -0.002), LullCameraPhoto.CARD, 0.0014)
	LullCameraKit.block(home, Vector3(0.278, 0.233, 0.001), Vector3(0, 0, 0.0002), "#e6dabd r0.8", 0.0004)
	var picture := String(about.get("picture", ""))
	if not picture.is_empty():
		var look := LullCameraPhoto.paper()
		look.set_shader_parameter(&"picture", load("res://art/textures/jazz_camera/%s.jpg" % picture))
		look.set_shader_parameter(&"seed", float(picture.hash() % 97))
		var quad := QuadMesh.new()
		quad.size = Vector2(0.24, 0.192)
		quad.material = look
		LullCameraKit.add(home, quad, Vector3(0, 0.01, 0.0012))
	var slip := pivot(Vector3(0.0, 0.0, 0.0016) if picture.is_empty() else Vector3(0.055, -0.088, 0.002), home)
	slip.rotation.z = 0.03
	LullCameraKit.block(slip, Vector3(0.17, 0.1, 0.0006) if picture.is_empty() else Vector3(0.15, 0.056, 0.0006), Vector3.ZERO, "#f1e9c8 r0.9", 0.0002)
	var note := words(about.slip, 0.0125 if picture.is_empty() else 0.0095, Vector3(0, 0, 0.0008), Color("#26304a"), "hand", slip)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.width = (0.15 if picture.is_empty() else 0.135) / note.pixel_size
	var cover := pivot(Vector3(-0.145, 0, 0.005), home)
	LullCameraKit.block(cover, Vector3(0.29, 0.245, 0.003), Vector3(0.145, 0, 0), LullCameraPhoto.CARD, 0.0014)
	LullCameraPhoto.add_crest(pivot(Vector3(0.145, 0, 0.0018), cover), 1.0)
	return cover


func _check() -> void:
	if is_inside_tree() and _out >= 0 and (not is_instance_valid(_held) or _held.is_queued_for_deletion()):
		_back()


func _back() -> void:
	_shown[_out].show()
	sound("page", _shown[_out].position, -12.0, 0.9)
	_out = -1
	for i: int in _handles.size():
		_handles[i].prompt = "Folder: " + String(_people[i].name)
