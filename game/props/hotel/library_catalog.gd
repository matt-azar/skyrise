extends Prop
## The card catalog. Every drawer slides out and shows the card at the front.

const COLUMNS := 4
const ROWS := 4
const SIZE := Vector3(0.27, 0.15, 0.3)
const CARDS: Array[Array] = [
	["A to AL", "ALASKA, Travels in. Top shelf."],
	["AM to BE", "BEES, The Keeping of. Two volumes. Volume two is missing."],
	["BI to CA", "BIRDS of the Upper Floors. Due back on the 14th."],
	["CE to CO", "CHESS, Openings and endings."],
	["CR to DO", "DOORS and locks, Repair of. 14 entries."],
	["DR to EL", "ELEVATORS, A short history of."],
	["EM to FO", "EVENHOLM, The. See also: HOTELS."],
	["FR to GR", "GHOST stories. Ask at the desk."],
	["GU to HO", "HOTELS, Management of. On loan since 1931."],
	["HU to IV", "INSECTS of New York State."],
	["JA to LA", "LAMPS, Oil and gas."],
	["LE to MA", "MAPS. The atlas is on the large table."],
	["ME to NO", "NAPOLEON, Life of. Four volumes."],
	["OB to RA", "The drawer is full of keys. None of them have tags."],
	["RE to ST", "STAIRCASES, Building of."],
	["SU to Z", "WINDOWS, Washing of. With diagrams."],
]

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _open: Dictionary[int, bool] = {}


func _ready() -> void:
	remember()
	for i: int in CARDS.size():
		var home := Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * (SIZE.x + 0.025), 1.22 - (i / COLUMNS) * (SIZE.y + 0.022), 0.21)
		var drawer := pivot(home)
		part(_front(), Vector3.ZERO, drawer)
		box(Vector3(SIZE.x - 0.03, 0.09, 0.3), Vector3(0, -0.012, -0.16), "#efe6cf r0.9", drawer)
		box(Vector3(SIZE.x - 0.01, 0.075, 0.31), Vector3(0, -0.03, -0.16), "hotel_walnut", drawer)
		var label := words(CARDS[i][0], 0.02, Vector3(0, 0.03, 0.0125), Color("33291c"), "typed", drawer)
		label.visibility_range_end = 3.5
		_handles.append(handle("Open " + String(CARDS[i][0]), SIZE * Vector3(1, 1, 0.2), Vector3.ZERO, func(_player: Player) -> void: _slide(i), drawer))
		_drawers.append(drawer)


func capture() -> Variant:
	return _open.keys()


func restore(state: Variant) -> void:
	for i: Variant in state as Array:
		_open[int(i)] = true
		_drawers[int(i)].position.z = 0.45


func _slide(i: int) -> void:
	var now := not _open.has(i)
	if now:
		_open[i] = true
		Captions.say(self, CARDS[i][1])
	else:
		_open.erase(i)
	_handles[i].prompt = ("Close " if now else "Open ") + String(CARDS[i][0])
	sound("hotel_lib_drawer", _drawers[i].position, -9.0, randf_range(0.95, 1.1))
	create_tween().tween_property(_drawers[i], "position:z", 0.45 if now else 0.21, 0.35).set_trans(Tween.TRANS_SINE)


static var _shared: ArrayMesh


## The same mesh for every drawer, so they are drawn together.
func _front() -> Mesh:
	if _shared == null:
		_shared = ArrayMesh.new()
		for piece: Array in [
			[Blocks.rounded_mesh(Vector3(SIZE.x, SIZE.y, 0.02), 0.004, "hotel_walnut"), Vector3.ZERO],
			[Blocks.box_mesh(Vector3(0.13, 0.042, 0.002), "hotel_gold"), Vector3(0, 0.03, 0.0105)],
			[Blocks.box_mesh(Vector3(0.12, 0.032, 0.002), "#efe6cf r0.9"), Vector3(0, 0.03, 0.0112)],
			[Shapes.sphere(Vector3.ONE * 0.026, Blocks.material("hotel_brass"), 12), Vector3(0, -0.035, 0.022)],
		]:
			var tool := SurfaceTool.new()
			tool.append_from(Shapes.loose(piece[0] as Mesh), 0, Transform3D(Basis.IDENTITY, piece[1]))
			tool.set_material((piece[0] as Mesh).surface_get_material(0))
			tool.commit(_shared)
	return _shared
