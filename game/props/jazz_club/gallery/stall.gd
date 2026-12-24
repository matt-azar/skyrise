class_name LullGalleryStall
extends Prop
## A stall: a door with a bolt, a seat with a lid, a high tank and a chain, paper,
## and what people wrote on the inside of the door. The front is open toward +Z.

const WIDE := 1.05
const DEEP := 1.3
const DOOR := Vector3(0.7, 1.75, 0.028)
const TANK := 2.0
const CHINA := "#eceae2 r0.1"

## "chart" has twelve bars of the blues in pencil, "names" the usual.
@export_enum("chart", "names") var written := "chart"

var flushes := 0
var lid_up := true

var _leaf: LullGalleryLeaf
var _knob: Interactable
var _lid: Node3D
var _lift: Interactable
var _water: MeshInstance3D
var _pull: Node3D
var _busy := false
var _roll: Node3D


func _ready() -> void:
	remember()
	_build_toilet()
	_leaf = LullGalleryLeaf.new()
	_leaf.position = Vector3(-DOOR.x / 2.0, 0.2, DEEP / 2.0 - 0.02)
	add_child(_leaf)
	_leaf.set_up(DOOR, 1.62)
	rounded(DOOR, 0.006, Vector3(DOOR.x / 2.0, DOOR.y / 2.0, 0), "#18203f r0.35", _leaf)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(DOOR.x - 0.16, DOOR.y - 0.2, 0.006), 0.002, Vector3(DOOR.x / 2.0, DOOR.y / 2.0, side * 0.0145), "#202a50 r0.4", _leaf)
		cylinder(0.018, 0.03, Vector3(DOOR.x - 0.05, 0.86, side * 0.028), "#c9c8c4 r0.25 m1", _leaf).rotation.x = PI / 2.0
	_write()
	_knob = handle("", Vector3(DOOR.x, DOOR.y, 0.06), Vector3(DOOR.x / 2.0, DOOR.y / 2.0, 0), func(_by: Player) -> void: swing(not _leaf.is_open), _leaf)
	_leaf.moved.connect(func(open: bool) -> void: _knob.prompt = "Close the stall" if open else "Open the stall")
	_leaf.swing(true, true)
	_roll = pivot(Vector3(WIDE / 2.0 - 0.09, 0.72, 0.18))
	cylinder(0.052, 0.11, Vector3.ZERO, "#f1ede2 r0.95", _roll).rotation.x = PI / 2.0
	handle("Take some paper", Vector3(0.14, 0.16, 0.16), Vector3(WIDE / 2.0 - 0.1, 0.72, 0.18), func(_by: Player) -> void:
		create_tween().tween_property(_roll, ^"rotation:z", _roll.rotation.z - 5.0, 0.6)
		sound("bowling_paper", _roll.position, -14.0, 1.3))
	var seat := Seat.new()
	seat.name = "Seat1"
	seat.position = Vector3(0, 0.44, -0.24)
	seat.size = Vector3(0.44, 0.6, 0.5)
	add_child(seat)
	_open_lid(lid_up, true)


func capture() -> Variant:
	return [_leaf.is_open, lid_up]


func restore(state: Variant) -> void:
	var saved := state as Array
	_leaf.swing(bool(saved[0]), true)
	_open_lid(bool(saved[1]), true)


func swing(open: bool) -> void:
	sound("door_open" if open else "door_close", _leaf.position + Vector3.UP, -16.0, 1.35)
	_leaf.swing(open)


func is_open() -> bool:
	return _leaf.is_open


func _open_lid(now: bool, instant := false) -> void:
	lid_up = now
	_lift.prompt = "Close the lid" if now else "Lift the lid"
	if instant:
		_lid.rotation.x = -1.7 if now else 0.0
		return
	create_tween().tween_property(_lid, ^"rotation:x", -1.7 if now else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	sound("click", _lid.position, -16.0, 1.2)


func flush() -> void:
	if _busy:
		return
	_busy = true
	flushes += 1
	var tug := create_tween()
	tug.tween_property(_pull, ^"position:y", TANK - 0.1, 0.15)
	tug.tween_property(_pull, ^"position:y", TANK, 0.4)
	sound("office80_pull_chain", _pull.position, -10.0)
	sound("hotel_flush", Vector3(0, 0.6, -0.3), -5.0, 0.92)
	var tween := create_tween()
	tween.tween_property(_water, ^"position:y", 0.23, 1.0)
	tween.tween_interval(2.0)
	tween.tween_property(_water, ^"position:y", 0.29, 2.6)
	tween.tween_callback(func() -> void: _busy = false)


func _build_toilet() -> void:
	var back := -DEEP / 2.0
	var middle := Vector3(0, 0, back + 0.4)
	var stretch := Vector2(1.0, 1.25)
	var china := Blocks.paint(CHINA).duplicate() as StandardMaterial3D
	china.cull_mode = BaseMaterial3D.CULL_DISABLED
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.13, 0), Vector2(0.12, 0.04), Vector2(0.09, 0.12), Vector2(0.1, 0.2), Vector2(0.16, 0.31), Vector2(0.19, 0.39), Vector2(0.185, 0.4), Vector2(0.15, 0.39), Vector2(0.13, 0.31), Vector2(0.06, 0.22), Vector2(0, 0.2)]), china, 24, stretch), middle)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.115, 0), Vector2(0.19, 0), Vector2(0.197, 0.012), Vector2(0.185, 0.024), Vector2(0.13, 0.022), Vector2(0.115, 0.01), Vector2(0.115, 0)]), Blocks.material("#0e0d10 r0.2"), 28, stretch), middle + Vector3(0, 0.403, 0))
	_water = cylinder(0.12, 0.003, middle + Vector3(0, 0.29, 0), "#8fb0b0 r0.03")
	_lid = pivot(middle + Vector3(0, 0.43, -0.23))
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.192, 0), Vector2(0.196, 0.008), Vector2(0.186, 0.018), Vector2(0, 0.022)]), Blocks.material("#0e0d10 r0.2"), 28, stretch), Vector3(0, 0, 0.23), _lid)
	_lift = handle("", Vector3(0.4, 0.1, 0.46), middle + Vector3(0, 0.45, 0), func(_by: Player) -> void: _open_lid(not lid_up))
	_pull = pivot(Vector3(0.25, TANK, back + 0.2))
	tube([Vector3(0, 0, 0), Vector3(0, -0.72, 0)], 0.003, "#b8924e r0.32 m0.9", _pull)
	lathe([Vector2(0, -0.09), Vector2(0.012, -0.086), Vector2(0.016, -0.05), Vector2(0.008, -0.02), Vector2(0, 0)], Vector3(0, -0.7, 0), CHINA, _pull)
	handle("Pull the chain", Vector3(0.14, 0.4, 0.16), Vector3(0.25, TANK - 0.72, back + 0.22), func(_by: Player) -> void: flush())


## Pencil, on the inside of the door.
func _write() -> void:
	var ink := Color("c9c3b0")
	var inside := pivot(Vector3(DOOR.x / 2.0, 0, -0.0186), _leaf)
	inside.rotation.y = PI
	var chart: Array[Array] = [
		["Blues for Nobody", 0.05, Vector3(0, 1.42, 0), 0.03],
		["F7      Bb7     F7      F7\nBb7   Bdim   F7      D7\nGm7   C7      F7      C7", 0.036, Vector3(0, 1.26, 0), -0.02],
		["wrong!  bar 6 is B dim", 0.03, Vector3(-0.06, 1.12, 0), 0.05],
		["it IS B dim", 0.034, Vector3(0.1, 1.05, 0), -0.06],
		["never in A.   C.V.", 0.034, Vector3(-0.08, 0.9, 0), 0.02],
	]
	var names: Array[Array] = [
		["Teddy was here late", 0.04, Vector3(-0.05, 1.4, 0), 0.04],
		["for a good time\nplay it slower", 0.042, Vector3(0.06, 1.22, 0), -0.05],
		["8 bars rest", 0.05, Vector3(-0.08, 1.02, 0), 0.03],
		["12 bars. 11 if Hatch counts", 0.03, Vector3(0.09, 0.88, 0), -0.08],
	]
	for note: Array in chart if written == "chart" else names:
		var label := words(note[0], note[1], note[2], ink, "hand", inside)
		label.rotation.z = note[3]
		label.shaded = true
		label.double_sided = false
		label.visibility_range_end = 5.0
