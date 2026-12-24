extends Prop
## A shelf of tins. Any of the front ones comes down to be read.
## The labels are the sheet drawn by tools/assets/diner_grill_labels.py, eight across two rows.

const TINS: Array[Array] = [
	["Orbit Cling Peaches", "Halves in heavy syrup. Packed by nobody in particular."], ["Mother Tarrant's Beans", "\"No relation,\" somebody has written on the lid."],
	["Big Dipper Tomatoes", "Whole and peeled. Seven to a tin."], ["Lucky Moon Pineapple", "Sliced. The moon is on the label, and it's smiling."],
	["Blue Heron Corn", "Creamed. Best before a date that has come round again."], ["Comet Cherries", "Red, with stems. For the Cherry Comet, says the shelf."],
	["Old Reliable Shortening", "Three pounds. Skip writes grocery lists on these."], ["Night Owl Coffee", "Regular grind. Opened at 10:26, by the smell."],
]
const RADIUS := 0.052
const HIGH := 0.118
const COLUMNS := 8
const SHELVES: Array[float] = [0.42, 0.83, 1.24, 1.65]

var out := -1

var _front: Array[MeshInstance3D] = []
var _uses: Array[Interactable] = []

static var _made: Dictionary[int, ArrayMesh] = {}


func _ready() -> void:
	var back := SurfaceTool.new()
	back.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in SHELVES.size():
		for column: int in COLUMNS:
			var kind := _kind(row, column)
			for deep: int in 2 if (row + column) % 3 else 1:
				back.append_from(_tin(kind), 0, Transform3D(Basis(Vector3.UP, sin(row * 5.0 + column * 3.0 + deep) * 0.35), _at(row, column) + Vector3(0.006 * sin(column * 9.0 + deep), 0, -0.115 * (deep + 1))))
			if row in [1, 2]:
				var tin := part(_tin(kind), _at(row, column))
				tin.rotation.y = sin(column * 2.0 + row) * 0.3
				_front.append(tin)
				var i := _front.size() - 1
				_uses.append(handle(String(TINS[kind][0]), Vector3(RADIUS * 2.1, HIGH + 0.02, 0.2), _at(row, column) + Vector3(0, HIGH / 2.0, 0.05), func(player: Player) -> void: _take(i, kind, player)))
	back.set_material(_label())
	part(back.commit(), Vector3.ZERO)


static func _kind(row: int, column: int) -> int:
	return (row * 3 + column / 2 * (1 if row % 2 else 3)) % TINS.size()


static func _at(row: int, column: int) -> Vector3:
	return Vector3((column - (COLUMNS - 1) / 2.0) * 0.128, SHELVES[row], 0.13)


static func _label() -> Material:
	return Blocks.material("diner_grill_labels")


## A tin whose label is one cell of the sheet. The sheet's bottom strip is bare steel.
static func _tin(kind: int) -> ArrayMesh:
	if _made.has(kind):
		return _made[kind]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 20
	var cell := Rect2(Vector2(kind % 4, kind / 4) * Vector2(0.25, 0.4609), Vector2(0.25, 0.4609))
	var outline: Array[Vector3] = [Vector3(RADIUS + 0.0015, 0.0, 0), Vector3(RADIUS + 0.0015, 0.004, 0), Vector3(RADIUS, 0.0045, 1), Vector3(RADIUS, HIGH - 0.0045, 1), Vector3(RADIUS + 0.0015, HIGH - 0.004, 0), Vector3(RADIUS + 0.0015, HIGH, 0), Vector3(RADIUS - 0.002, HIGH, 0), Vector3(RADIUS - 0.003, HIGH - 0.004, 0), Vector3(0.0, HIGH - 0.0035, 0)]
	for i: int in outline.size() - 1:
		tool.set_smooth_group(i)
		var is_paper := outline[i].z > 0.5 and outline[i + 1].z > 0.5
		for j: int in SIDES:
			var corners: Array[Array] = []
			for c: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var o := outline[c[0]]
				var a := TAU * float(c[1]) / SIDES
				var uv := Vector2(cell.position.x + cell.size.x * float(c[1]) / SIDES, cell.position.y + cell.size.y * (1.0 - (o.y - 0.0045) / (HIGH - 0.009))) if is_paper else Vector2(0.03 + 0.9 * float(c[1]) / SIDES, 0.96)
				corners.append([Vector3(sin(a + PI) * o.x, o.y, cos(a + PI) * o.x), uv])
			for corner: Array in corners:
				tool.set_uv(corner[1])
				tool.add_vertex(corner[0])
	tool.generate_normals()
	tool.set_material(_label())
	_made[kind] = tool.commit()
	return _made[kind]


func _take(i: int, kind: int, player: Player) -> void:
	var hands := Hands.of(player)
	if not _front[i].visible: # Its gap on the shelf
		if hands.item != null and hands.item.id == &"diner_tin":
			hands.discard()
		_front[i].show()
		_uses[i].prompt = String(TINS[kind][0])
		out = -1
		sound("diner_grill_tin", _front[i].position, -12.0)
		return
	if out >= 0:
		_front[out].show()
	if hands.item != null and hands.item.id == &"diner_tin":
		hands.discard()
	out = i
	_front[i].hide()
	_uses[i].prompt = "Put it back"
	var held := Held.new(&"diner_tin", String(TINS[kind][0]), Vector3(RADIUS * 2, HIGH, RADIUS * 2))
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.1, -0.19, -0.36))
	held.verb = "Read the back"
	held.on_use = func(reader: Player) -> void:
		create_tween().tween_property(held, "rotation:y", held.rotation.y + TAU, 1.2).set_trans(Tween.TRANS_SINE)
		Captions.say(reader, String(TINS[kind][1]))
	var tin := MeshInstance3D.new()
	tin.mesh = _tin(kind)
	held.add_child(tin)
	hands.take(held)
	sound("diner_grill_tin", _front[i].position, -10.0, 1.1)
