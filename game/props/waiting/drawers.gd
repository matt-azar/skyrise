class_name WaitingDrawers
extends Prop
## Where matters are held: hundreds of small drawers, each with a slip in it. The
## player's own has their number on it once window four has taken it.

const COLUMNS := 6
const ROWS := 12
const CELL := Vector2(0.196, 0.181)
const LOW := 0.12
const FRONT := 0.405
const BANKS := 7
const MINE := Vector3i(1, 3, 8) # Bank, column, row.

@export var bank := 0

static var _where: Dictionary[int, int] = {}

var _fronts: MultiMeshInstance3D
var _open := -1
var _drawer: Node3D
var _slip: Node3D
var _label: Label3D
var _tween: Tween


func _ready() -> void:
	var front := WaitingKit.join([[Blocks.rounded_mesh(Vector3(CELL.x - 0.008, CELL.y - 0.008, 0.014), 0.004, "#8f6540 r0.5"), Transform3D.IDENTITY],
		[Blocks.box_mesh(Vector3(0.07, 0.034, 0.003), "#e6dcc0 r0.8"), WaitingKit.at(0, 0.03, 0.0085)],
		[Blocks.box_mesh(Vector3(0.078, 0.004, 0.006), "#a88a4c r0.35 m0.8"), WaitingKit.at(0, 0.012, 0.009)],
		[Blocks.rounded_mesh(Vector3(0.022, 0.022, 0.024), 0.009, "#a88a4c r0.35 m0.8"), WaitingKit.at(0, -0.028, 0.018)]])
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = front
	many.instance_count = COLUMNS * ROWS
	for i: int in COLUMNS * ROWS:
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, _place_of(i)))
	_fronts = MultiMeshInstance3D.new()
	_fronts.multimesh = many
	_fronts.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_fronts)
	_drawer = pivot(Vector3.ZERO)
	part(front, Vector3.ZERO, _drawer)
	part(WaitingKit.join([[Blocks.box_mesh(Vector3(CELL.x - 0.03, 0.006, 0.26), "#6a4a2c r0.8"), WaitingKit.at(0, -0.07, -0.13)],
		[Blocks.box_mesh(Vector3(0.006, 0.1, 0.26), "#6a4a2c r0.8"), WaitingKit.at(-0.08, -0.03, -0.13)],
		[Blocks.box_mesh(Vector3(0.006, 0.1, 0.26), "#6a4a2c r0.8"), WaitingKit.at(0.08, -0.03, -0.13)]]), Vector3.ZERO, _drawer)
	_slip = part(Blocks.box_mesh(Vector3(0.1, 0.002, 0.07), WaitingKit.PAPER), Vector3(0.005, -0.06, -0.08), _drawer)
	_drawer.hide()
	if bank == MINE.x:
		_label = words("", 0.03, _place_of(MINE.z * COLUMNS + MINE.y) + Vector3(0, 0.03, 0.011), Color("a8362b"), "typed")
		FloorManager.when_complete(_join)
	handle("Open a drawer", Vector3(COLUMNS * CELL.x, ROWS * CELL.y, 0.08), Vector3(0, LOW + ROWS * CELL.y / 2.0 - 0.02, FRONT + 0.02), func(player: Player) -> void:
		var cell := cell_under(player)
		if cell >= 0:
			open(cell))


func _join() -> void:
	var bureau := WaitingBureau.of(self)
	if bureau != null:
		bureau.changed.connect(_show_mine)
		_show_mine()


func _show_mine() -> void:
	var bureau := WaitingBureau.of(self)
	_label.text = "%02d" % int(bureau.memory.get("number", 0)) if bureau.step() in ["held", "kept"] else ""


static func _place_of(cell: int) -> Vector3:
	return Vector3((cell % COLUMNS - (COLUMNS - 1) / 2.0) * CELL.x, LOW + (cell / COLUMNS) * CELL.y + CELL.y / 2.0 - 0.02, FRONT)


## The drawer in the middle of the player's view, or -1.
func cell_under(player: Player) -> int:
	var from := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	if way.z > -0.01:
		return -1
	var hit := from + way * ((FRONT - from.z) / way.z)
	var column := floori(hit.x / CELL.x + COLUMNS / 2.0)
	var row := floori((hit.y - LOW + 0.02) / CELL.y)
	return row * COLUMNS + column if column >= 0 and column < COLUMNS and row >= 0 and row < ROWS else -1


## What is on the slip in a drawer.
func slip_in(cell: int) -> String:
	if bank == MINE.x and cell == MINE.z * COLUMNS + MINE.y:
		var bureau := WaitingBureau.of(self)
		if bureau != null and bureau.step() == "held":
			var matter := String(bureau.memory.get("matter", ""))
			return "\u201c%s\u201d  It's dry in here, and it's in good company." % matter if matter not in ["", "-"] else "(Yours. There's nothing written on it. Somebody has put a clean cloth under it anyway.)"
		if bureau != null and bureau.step() == "kept":
			return "(Empty. They're keeping the place.)"
	if _where.is_empty():
		_scatter()
	var slot := bank * COLUMNS * ROWS + cell
	if _where.has(slot):
		return "\u201c%s\u201d" % WaitingKit.data().matters[_where[slot]]
	var others: Array = WaitingKit.data().other_drawers
	return others[posmod(hash(slot * 31 + 7), others.size())]


## Puts each written matter in a drawer of its own, where people can reach.
static func _scatter() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 74
	var matters: Array = WaitingKit.data().matters
	for i: int in matters.size():
		while true:
			var slot := dice.randi_range(0, BANKS - 1) * COLUMNS * ROWS + dice.randi_range(4, 10) * COLUMNS + dice.randi_range(0, COLUMNS - 1)
			if not _where.has(slot) and slot != MINE.x * COLUMNS * ROWS + MINE.z * COLUMNS + MINE.y:
				_where[slot] = i
				break


func open(cell: int) -> void:
	if _tween != null:
		_tween.kill()
	if _open >= 0:
		_fronts.multimesh.set_instance_transform(_open, Transform3D(Basis.IDENTITY, _place_of(_open)))
		_drawer.hide()
		sound("waiting_drawer", _place_of(_open), -14.0, 0.85)
		if cell == _open:
			_open = -1
			return
	_open = cell
	var home := _place_of(cell)
	_fronts.multimesh.set_instance_transform(cell, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), home - Vector3(0, 0, 0.1)))
	_drawer.position = home
	var words_in := slip_in(cell)
	_slip.visible = not words_in.begins_with("(Empty") and words_in != "Returned."
	_drawer.show()
	sound("waiting_drawer", home, -9.0, randf_range(0.95, 1.08))
	_tween = create_tween()
	_tween.tween_property(_drawer, "position:z", FRONT + 0.17, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Captions.say(self, words_in)
	fact("waiting_drawer")
