class_name LibMapsChest
extends Prop
## A plan chest of six wide drawers, each with one real sheet in it. A drawer
## slides out, and then its sheet can be held up and looked over closely.
## The frame is in tools/floors/lib_maps.py; these are the drawers. They open
## toward +Z.

const SHEETS := 6
const BOTTOM := 0.13
const STEP := 0.118
const WIDTH := 1.52
const DEPTH := 0.98
const FRONT := 0.52
const OUT := 0.66

## Which list of maps.json fills it, "west" or "east".
@export var chest := "west"
## Of the bottom drawer.
@export var number := 1

var open := -1

var _sheets: Array = []
var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _station: PropStation
var _viewer: LibMapsViewer
var _lying: MeshInstance3D
var _slide: Tween


func _ready() -> void:
	remember()
	_sheets = LibMaps.data().chests[chest]
	for i: int in SHEETS:
		_drawers.append(_make_drawer(i))
	_lying = MeshInstance3D.new()
	_lying.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_lying.visible = false
	add_child(_lying)
	_station = station("Look at the sheet", "", Vector3(WIDTH - 0.3, 0.05, OUT - 0.06), Vector3.ZERO, Vector3(0, 1.5, 0.5), Vector3(0, 0, 0.01))
	_viewer = LibMapsViewer.new()
	add_child(_viewer)
	_viewer.serve(_station)
	_show_open()


func _height(i: int) -> float: # The first in the list is the top one.
	return BOTTOM + (SHEETS - 1 - i) * STEP


func _make_drawer(i: int) -> Node3D:
	var drawer := pivot(Vector3(0, _height(i), 0))
	part(_drawer_mesh(), Vector3.ZERO, drawer)
	var sheet := LibMaps.sheet(_sheets[i])
	var tab := words(sheet.tab, 0.024, Vector3(0, 0.056, FRONT + 0.0135), LibMaps.INK, "serif", drawer)
	tab.visibility_range_end = 7.0
	_handles.append(handle("", Vector3(WIDTH, STEP - 0.012, 0.09), Vector3(0, STEP / 2.0, FRONT + 0.02), func(_player: Player) -> void: slide(-1 if open == i else i), drawer))
	return drawer


func _drawer_mesh() -> ArrayMesh:
	const KEY := "lib_maps_drawer"
	if Ironwork.has(KEY):
		return Ironwork.kept(KEY)
	const OAK := "lib_oak_loose"
	const DARK := "#4a3220 r0.65"
	var pieces: Array[Array] = [
		[Ironwork.box(Vector3(WIDTH, STEP - 0.012, 0.024), 0.005, OAK), Vector3(0, STEP / 2.0, FRONT - 0.002)],
		[Ironwork.box(Vector3(WIDTH - 0.06, 0.008, DEPTH - 0.04), 0.0, "#c9a878 r0.8"), Vector3(0, 0.012, 0.01)],
		[Ironwork.box(Vector3(WIDTH - 0.06, 0.07, 0.012), 0.0, "#c9a878 r0.8"), Vector3(0, 0.044, -DEPTH / 2.0 + 0.03)]]
	for side: float in [-1.0, 1.0]:
		pieces.append([Ironwork.box(Vector3(0.012, 0.07, DEPTH - 0.04), 0.0, "#c9a878 r0.8"), Vector3(side * (WIDTH / 2.0 - 0.036), 0.044, 0.01)])
		pieces.append([Ironwork.spun([Vector2(0.004, 0), Vector2(0.02, 0.0), Vector2(0.021, 0.003), Vector2(0.01, 0.006), Vector2(0.007, 0.014), Vector2(0.013, 0.019), Vector2(0.013, 0.024), Vector2(0, 0.027)], Ironwork.BRASS, 16),
				Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(side * 0.5, STEP / 2.0 - 0.004, FRONT + 0.01))])
		pieces.append([Ironwork.box(Vector3(0.006, 0.044, 0.004), 0.0, Ironwork.BRASS), Vector3(side * 0.135, 0.056, FRONT + 0.012)])
	for up: float in [0.034, 0.078]:
		pieces.append([Ironwork.box(Vector3(0.276, 0.005, 0.004), 0.0, Ironwork.BRASS), Vector3(0, up, FRONT + 0.012)])
	pieces.append([Ironwork.box(Vector3(0.264, 0.04, 0.001), 0.0, "#e4d9bd r0.95"), Vector3(0, 0.056, FRONT + 0.0112)])
	pieces.append([Ironwork.box(Vector3(WIDTH - 0.1, 0.004, 0.02), 0.0, DARK), Vector3(0, 0.018, DEPTH / 2.0 - 0.02)])
	return Ironwork.join(pieces, KEY)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	open = clampi(int(state), -1, SHEETS - 1)
	_show_open()
	for i: int in SHEETS:
		_drawers[i].position.z = OUT if i == open else 0.0


## Opens one drawer and shuts the other. -1 shuts them all.
func slide(which: int) -> void:
	var old := open
	open = which
	sound("lib_maps_drawer", Vector3(0, _height(maxi(which, 0)), FRONT), -8.0, 1.0 if which >= 0 else 1.12)
	if _slide != null:
		_slide.kill()
	_slide = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i: int in SHEETS:
		var goal := OUT if i == open else 0.0
		if not is_equal_approx(_drawers[i].position.z, goal):
			_slide.tween_property(_drawers[i], "position:z", goal, 0.7)
	_show_open()
	if old >= 0 and open < 0:
		_lying.reparent(_drawers[old])
		_lying.visible = true
		_slide.chain().tween_callback(func() -> void: _lying.visible = open >= 0)


func _show_open() -> void:
	for i: int in SHEETS:
		_handles[i].prompt = ("Shut" if i == open else "Open") + " drawer %d, %s" % [number + i, LibMaps.sheet(_sheets[i]).tab]
	_station.enabled = open >= 0
	_station.collision_layer = _handles[0].collision_layer if open >= 0 else 0 # Or it would hide the drawers.
	_lying.visible = open >= 0
	if open < 0:
		return
	var id: String = _sheets[open]
	var sheet := LibMaps.sheet(id)
	_station.prompt = "Look at " + sheet.title
	_station.position = Vector3(0, _height(open) + 0.075, FRONT + OUT / 2.0 - 0.02)
	_viewer.sheet = id
	var picture: Texture2D = load(LibMaps.FOLDER + "drawers/%s_small.webp" % id)
	var room := Vector2(WIDTH - 0.14, DEPTH - 0.1)
	var plane := PlaneMesh.new()
	plane.size = picture.get_size() * minf(room.x / picture.get_width(), room.y / picture.get_height())
	plane.material = LibMaps.paint(picture)
	_lying.mesh = plane
	if _lying.get_parent() != _drawers[open]:
		_lying.reparent(_drawers[open])
	_lying.position = Vector3(0, 0.022, 0.0)
	_lying.rotation = Vector3(0, 0.012, 0)
