extends Prop
## What somebody pinned up in their cubicle. Stands at the cubicle's own
## origin. All of it is cut from one sheet, art/artwork/pins.jpg, and cubicles
## with the same things share a mesh, so together they cost a few draw calls.

const SIDE_X := -1.147 # The faces of the cubicle's walls.
const BACK_Z := -0.4725
## Meters across, and what is said about each up close.
const THINGS: Dictionary[String, Array] = {
	"card_arch": [0.105, "Washington Arch, in the snow. Nothing is written on the back."],
	"card_hudson": [0.105, "The Hudson. \"Thinking of you all up there.\""],
	"card_elevated": [0.105, "The elevated railroad. It was taken down before anyone here was born."],
	"card_library": [0.105, "The library. \"Your book is still overdue.\""],
	"card_liberty": [0.105, "Liberty. \"You can see your window from here.\""],
	"card_bridge": [0.166, "Brooklyn Bridge, late afternoon. Postmarked, but the date is smudged."],
	"calendar": [0.2, "The days stop being crossed off on the 17th. The 24th is circled."],
	"tower": [0.23, "\"Where Mom works.\" One window is colored in."],
	"cat": [0.23, "A cat, or a very small horse."],
	"team": [0.21, "All of us, Accounts. Nobody is in the picture."],
	"beach": [0.16, "Two deck chairs. Nobody is in them, either."],
	"chair": [0.08, "A photograph of this chair."],
	"note_plant": [0.076, "Water the fern."],
	"note_ext": [0.076, "An extension number: 489."],
	"note_ivy": [0.076, "Back in 5 minutes. The glue has dried out."],
}
## [thing, along the wall, height, degrees out of true]. Things on the side
## wall are measured toward the aisle, and on the back wall to the right.
const DESKS: Array[Dictionary] = [
	{"side": [["tower", 0.0, 1.12, 2.0], ["card_arch", 0.27, 1.12, -3.0], ["card_library", 0.42, 1.09, 1.5]], "back": [["note_plant", 0.45, 1.1, -4.0]]},
	{"side": [["calendar", 0.1, 1.1, 0.0], ["note_ivy", 0.33, 1.16, 3.0]], "back": []},
	{"side": [["card_hudson", -0.1, 1.12, -2.0], ["card_liberty", 0.05, 1.14, 1.0], ["card_elevated", 0.2, 1.1, 3.0], ["card_bridge", 0.39, 1.13, -1.0]], "back": []},
	{"side": [["team", 0.05, 1.1, -1.5]], "back": [["note_ext", 0.42, 1.12, 5.0]]},
	{"side": [["cat", 0.0, 1.1, -2.5], ["beach", 0.26, 1.12, 2.0]], "back": [["calendar", 0.62, 1.08, 0.0]]},
	{"side": [["team", -0.05, 1.12, 2.0], ["calendar", 0.22, 1.1, 0.0], ["chair", 0.42, 1.08, -6.0]], "back": []},
	{"side": [["beach", 0.05, 1.14, 0.0], ["card_bridge", 0.27, 1.1, 2.0]], "back": [["note_ivy", 0.4, 1.14, -3.0]]},
	{"side": [["note_ext", 0.0, 1.14, -4.0]], "back": []},
	{"side": [], "back": []}, # Already cleared out.
]

static var _meshes: Dictionary[int, ArrayMesh] = {}

var desk := 0
var looking_at := -1

var _items: Array[Transform3D] = []
var _names: Array[String] = []
var _station: PropStation
var _tween: Tween


func _ready() -> void:
	desk = OfficeItems.number_of(self) * 5 % DESKS.size()
	for item: Array in DESKS[desk].side:
		_place(item, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(SIDE_X, item[2], item[1])))
	for item: Array in DESKS[desk].back:
		_place(item, Transform3D(Basis.IDENTITY, Vector3(item[1], item[2], BACK_Z)))
	if _items.is_empty():
		return
	if not _meshes.has(desk):
		_meshes[desk] = _pin_up()
	var node := part(_meshes[desk], Vector3.ZERO)
	node.visibility_range_end = 16.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_station()


func names() -> Array[String]:
	return _names


## Steps along to the next thing, and after the last one out again.
func look(next: int) -> void:
	looking_at = next
	Captions.say(self, THINGS[_names[next]][1])
	var from := _station.view.transform
	var close := _items[next] * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.34))
	var to := _station.transform.affine_inverse() * Transform3D(close.basis.orthonormalized(), close.origin)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(func(done: float) -> void: _station.view.transform = from.interpolate_with(to, done), 0.0, 1.0, 0.4)


static func size_of(id: String) -> Vector2:
	var cut: Array = ArtMesh.data().pins[id]
	var across := float(THINGS[id][0])
	return Vector2(across, across * float(cut[3]) / float(cut[2]))


func _place(item: Array, at: Transform3D) -> void:
	_items.append(at * Transform3D(Basis(Vector3.BACK, deg_to_rad(item[3])), Vector3.ZERO))
	_names.append(item[0])


func _pin_up() -> ArrayMesh:
	var made := ArtMesh.new()
	for i: int in _items.size():
		var cut: Array = ArtMesh.data().pins[_names[i]]
		var size := size_of(_names[i])
		var at := _items[i]
		made.print_at(at * Vector3(0, 0, 0.0015), size, Rect2(cut[0] / 1024.0, cut[1] / 1024.0, cut[2] / 1024.0, cut[3] / 1024.0), at.basis)
		if not _names[i].begins_with("note"):
			made.block(at * Vector3(0, size.y / 2.0 - 0.009, 0.005), Vector3(0.009, 0.009, 0.008), ["#b8402e r0.4", "#c98a2b r0.4", "#2f5a8a r0.4"][i % 3], at.basis)
	return made.finish(ArtMesh.material("pins", 0.7))


func _add_station() -> void:
	var middle := Vector3.ZERO
	var bounds: Array[AABB] = []
	for board: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		var found := AABB()
		for i: int in _items.size():
			if _items[i].basis.z.dot(board) > 0.9:
				var size := size_of(_names[i])
				var reach := _items[i].basis.x.abs() * size.x + _items[i].basis.y.abs() * size.y + board * 0.04
				var around := AABB(_items[i].origin - reach / 2.0, reach)
				found = around if found.size == Vector3.ZERO else found.merge(around)
		if found.size != Vector3.ZERO:
			bounds.append(found)
	middle = bounds[0].get_center()
	var out := _items[0].basis.z
	_station = station("Look at what's pinned up", "[E]  Look closer      [Esc]  Step away", bounds[0].size, middle, middle + out * 0.55, middle)
	for more: AABB in bounds.slice(1):
		Blocks.add_shape(_station, "Back", more.size, more.get_center() - middle)
	var start := _station.view.transform
	_station.field_of_view = 50.0
	_station.event_name = &"item_read"
	_station.began.connect(func() -> void:
		looking_at = -1
		_station.view.transform = start)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"interact"):
			if looking_at + 1 < _items.size():
				look(looking_at + 1)
			else:
				_station.leave())
