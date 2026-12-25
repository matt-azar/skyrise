extends Prop
## The low island's drawers of supplies, twelve on each long side. All of them open,
## two at a time.

const WIDE := 0.565
const HIGH := 0.235
const LOWEST := 0.125
const FACE := 0.38
const OUT := 0.23
const MOST_OPEN := 2
const PAPER := "#ece4cc r0.9"
## [name, what it holds, its color], four to a row, the north side first.
const DRAWERS: Array[Array] = [
	["Corks, No. 1", "corks", "#b8946a"], ["Corks, No. 4", "corks", "#b08a5a"], ["Labels, White", "papers", "#ece4cc"], ["Labels, Blue", "papers", "#8fa4c8"],
	["Glass Rods", "sticks", "#c8d4d8"], ["Stoppers", "balls", "#c4d8dc"], ["Filter Paper", "papers", "#f0ece0"], ["Powder Papers", "papers", "#f4f0e4"],
	["Cotton Wool", "balls", "#f4f2ec"], ["Gauze", "papers", "#f0eee8"], ["Lint", "papers", "#e4e0d4"], ["Paper Bags", "papers", "#b89468"],
	["Twine", "string", "#c8b890"], ["Wicks", "string", "#eee6d4"], ["Rubber Bands", "rings", "#b87848"], ["Paper Clips", "rings", "#b9bcbc"],
	["Pencils", "sticks", "#d8a030"], ["Chalk", "sticks", "#f2f0e8"], ["Sealing Wax", "sticks", "#a02418"], ["Scissors", "scissors", "#b9bcbc"],
	["Spoons", "spoon", "#b9bcbc"], ["Gloves", "gloves", "#6a2a24"], ["Soap Flakes", "powder", "#f0ecdc"], ["Envelopes", "papers", "#e8dfc6"],
]

var _fronts: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _inside: Dictionary[int, Node3D] = {}
var _open: Array[int] = []
var _tray: Mesh


func _ready() -> void:
	_tray = HospitalPharmacyContents.tray(Vector3(0.5, 0.15, 0.34))
	var front := HospitalPharmacy.joined({
		HospitalPharmacy.WOOD: [[Blocks.box_mesh(Vector3(0.55, 0.22, 0.016), HospitalPharmacy.WOOD), Vector3.ZERO], [Blocks.box_mesh(Vector3(0.49, 0.16, 0.008), HospitalPharmacy.WOOD), Vector3(0, 0, 0.011)]],
		HospitalPharmacy.BRASS: [[Blocks.box_mesh(Vector3(0.2, 0.062, 0.004), HospitalPharmacy.BRASS), Vector3(0, 0.036, 0.016)], [Shapes.sphere(Vector3.ONE * 0.03, null, 10), Vector3(0, -0.04, 0.026)]],
		PAPER: [[Blocks.box_mesh(Vector3(0.184, 0.046, 0.002), PAPER), Vector3(0, 0.036, 0.0185)]],
	})
	for drawer: int in DRAWERS.size():
		var side := pivot(Vector3.ZERO)
		side.rotation.y = 0.0 if drawer >= 12 else PI
		var node := pivot(_rest(drawer), side)
		part(front, Vector3.ZERO, node)
		words(String(DRAWERS[drawer][0]), 0.022, Vector3(0, 0.036, 0.0205), HospitalPharmacy.INK, "typed", node).visibility_range_end = 4.0
		_fronts.append(node)
		var made := handle("Open: " + String(DRAWERS[drawer][0]), Vector3(0.54, 0.22, 0.03), Vector3(0, 0, 0.015), _use.bind(drawer), node)
		made.name = "Drawer%d" % drawer
		_handles.append(made)


func _rest(drawer: int) -> Vector3:
	return Vector3((drawer % 4 - 1.5) * WIDE, LOWEST + (2 - drawer / 4 % 3 + 0.5) * HIGH, FACE)


func is_open(drawer: int) -> bool:
	return drawer in _open


func _use(_player: Player, drawer: int) -> void:
	if is_open(drawer):
		_shut(drawer)
		return
	while _open.size() >= MOST_OPEN:
		_shut(_open[0])
	_open.append(drawer)
	if _inside.has(drawer):
		_inside[drawer].queue_free()
	var box_of := pivot(Vector3(0, -0.085, -0.178), _fronts[drawer])
	part(_tray, Vector3.ZERO, box_of)
	var things := HospitalPharmacyContents.make(String(DRAWERS[drawer][1]), String(DRAWERS[drawer][2]), drawer)
	things.scale = Vector3(1.6, 1.2, 0.95)
	box_of.add_child(things)
	Blocks.light_from_probes(box_of)
	_inside[drawer] = box_of
	_handles[drawer].prompt = "Shut: " + String(DRAWERS[drawer][0])
	sound("hospital_pharmacy_drawer_open", _fronts[drawer].global_position - global_position, -5.0, 0.9)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_fronts[drawer], "position:z", FACE + OUT, 0.4)


func _shut(drawer: int) -> void:
	_open.erase(drawer)
	_handles[drawer].prompt = "Open: " + String(DRAWERS[drawer][0])
	sound("hospital_pharmacy_drawer_shut", _fronts[drawer].global_position - global_position, -5.0, 0.9)
	var gone := _inside[drawer]
	var tween := create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_fronts[drawer], "position:z", FACE, 0.26)
	tween.tween_callback(func() -> void:
		if is_instance_valid(gone):
			gone.queue_free()
			if _inside.get(drawer) == gone:
				_inside.erase(drawer))
