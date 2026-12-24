extends Prop
## Venetian blinds for a window. The cord raises and lowers them, and stops
## them halfway. The wand tilts the slats.
##
## The origin is on the ground at the window's middle, facing into the room.
## All the slats are one MultiMesh, touched only while something moves.

@export var width := 2.6
## How high the window is, from `sill`.
@export var height := 2.25
@export var sill := 0.45
## How far in front of the origin they hang.
@export var offset := 0.06
## 0 is all the way down, 1 all the way up.
@export_range(0.0, 1.0) var raised := 0.0
## Degrees: 0 lets the light in, 78 is shut, -78 is shut the other way.
@export_range(-78.0, 78.0) var tilt := 25.0
@export var color := "#d8cdb0 r0.5"

const DEEP := 0.05
const STEP := 0.044
const STACKED := 0.0036
const TILTS: Array[float] = [0.0, 40.0, 78.0]
const SPEED := 0.55 # Meters a second.

static var _slats: Dictionary[String, ArrayMesh] = {}

var _rows: MultiMeshInstance3D
var _rail: MeshInstance3D
var _ladders: MeshInstance3D
var _wand: Node3D
var _tassel: Node3D
var _count := 0
var _top := 0.0
var _goal := 0.0
var _moving := false
var _went_up := false
var _rattle: AudioStreamPlayer3D
var _cord_handle: Interactable
var _wand_handle: Interactable


func _ready() -> void:
	remember()
	_top = sill + height - 0.05
	_count = int((height - 0.09) / STEP)
	var wide := width - 0.05
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _slat(wide, color)
	many.instance_count = _count
	_rows = MultiMeshInstance3D.new()
	_rows.multimesh = many
	_rows.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_rows.custom_aabb = AABB(Vector3(-width / 2.0, sill, offset - 0.04), Vector3(width, height, 0.08))
	add_child(_rows)
	var left := -wide / 2.0
	part(Office80Breaks.join([
		[Blocks.box_mesh(Vector3(wide, 0.042, 0.056), color), Office80Breaks.at(0, _top + 0.026, offset)],
		[Blocks.box_mesh(Vector3(0.02, 0.05, 0.062), "#a89c80 r0.6"), Office80Breaks.at(left, _top + 0.025, offset)],
		[Blocks.box_mesh(Vector3(0.02, 0.05, 0.062), "#a89c80 r0.6"), Office80Breaks.at(-left, _top + 0.025, offset)]]), Vector3.ZERO)
	_rail = part(Blocks.rounded_mesh(Vector3(wide, 0.014, 0.05), 0.005, color), Vector3.ZERO)
	var tapes: Array = []
	for x: float in ([-0.38, 0.0, 0.38] if width > 1.6 else [-0.34, 0.34]):
		for z: float in [-0.027, 0.027]:
			tapes.append([Blocks.box_mesh(Vector3(0.004, 1.0, 0.0012), "#ece4cc r0.9"), Office80Breaks.at(x * width, -0.5, offset + z)])
	_ladders = part(Office80Breaks.join(tapes), Vector3(0, _top + 0.01, 0))
	_ladders.visibility_range_end = 15.0
	_wand = pivot(Vector3(left + 0.12, _top + 0.01, offset + 0.035))
	part(Office80Breaks.join([[Blocks.cylinder_mesh(Vector3(0.008, 0.95, 0.008), "#e8e4d8 r0.2 a0.75"), Office80Breaks.at(0, -0.5, 0)],
		[Blocks.cylinder_mesh(Vector3(0.013, 0.08, 0.013), "#e8e4d8 r0.3"), Office80Breaks.at(0, -0.96, 0)]]), Vector3.ZERO, _wand).visibility_range_end = 15.0
	_wand.rotation.x = -0.02
	_tassel = pivot(Vector3(-left - 0.12, _top + 0.01, offset + 0.036))
	part(Office80Breaks.join([[Blocks.cylinder_mesh(Vector3(0.0035, 1.05, 0.0035), "#ece4cc r0.9"), Office80Breaks.at(-0.004, -0.525, 0)],
		[Blocks.cylinder_mesh(Vector3(0.0035, 1.05, 0.0035), "#ece4cc r0.9"), Office80Breaks.at(0.004, -0.525, 0)],
		[Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.004), Vector2(0.007, 0.04), Vector2(0.0, 0.045)]), Blocks.material("#b5562a r0.6")), Office80Breaks.at(0, -1.09, 0)]]), Vector3.ZERO, _tassel).visibility_range_end = 15.0
	var hands_at := clampf(_top - 0.75, 1.1, 1.6)
	_cord_handle = handle("", Vector3(0.18, 1.0, 0.09), Vector3(-left - 0.12, hands_at, offset + 0.05), func(_player: Player) -> void: pull())
	_wand_handle = handle("Tilt the slats", Vector3(0.18, 1.0, 0.09), Vector3(left + 0.12, hands_at, offset + 0.05), func(_player: Player) -> void: twist())
	_goal = raised
	_went_up = raised > 0.5
	_place()
	set_process(false)


func capture() -> Variant:
	return [_goal if _moving else raised, tilt]


func restore(state: Variant) -> void:
	raised = float(state[0])
	tilt = float(state[1])
	_goal = raised
	_went_up = raised > 0.5
	_place()


## A slat, slightly arched and seen from both sides, one mesh for each width.
static func _slat(wide: float, paint: String) -> ArrayMesh:
	var key := "%.3f %s" % [wide, paint]
	if _slats.has(key):
		return _slats[key]
	var skin := (Blocks.material(paint) as StandardMaterial3D).duplicate() as StandardMaterial3D
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(skin)
	var steps := 4
	for face: float in [1.0, -1.0]: # A top and an underside, so both are lit right.
		for i: int in steps:
			var ends: Array[Vector3] = []
			var ways: Array[Vector3] = []
			for k: int in 2:
				var t := float(i + k) / steps * 2.0 - 1.0
				ends.append(Vector3(0, 0.005 * (1.0 - t * t) + face * 0.0003, t * DEEP / 2.0))
				ways.append(Vector3(0, 1, t * 0.4).normalized() * face)
			var corners: Array = [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]
			if face < 0.0:
				corners.reverse()
			for corner: Array in corners:
				tool.set_normal(ways[corner[1]])
				tool.add_vertex(ends[corner[1]] + Vector3(corner[0] * wide / 2.0, 0, 0))
	_slats[key] = tool.commit()
	return _slats[key]


func _rail_height() -> float:
	return lerpf(sill + 0.012, _top - _count * STACKED - 0.012, raised)


## Where the cord and wand have a slat, counted from the top: hanging from its
## ladder, or lying on the pile that the bottom rail lifts.
func slat_at(i: int) -> Transform3D:
	var hung := _top - 0.012 - (i + 0.5) * STEP
	var piled := _rail_height() + 0.012 + (_count - 1 - i) * STACKED
	var lying := smoothstep(-0.03, 0.012, piled - hung) # Flat once it lands.
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(tilt) * (1.0 - lying)), Vector3(0, maxf(hung, piled), offset))


func _place() -> void:
	var rail := _rail_height()
	for i: int in _count:
		_rows.multimesh.set_instance_transform(i, slat_at(i))
	_rail.position = Vector3(0, rail, offset)
	_ladders.scale.y = _top - rail
	_tassel.scale.y = 1.0 + raised * minf(0.35, height * 0.2)
	_cord_handle.prompt = "Stop the blinds" if _moving else ("Lower the blinds" if _went_up else "Raise the blinds")


## Starts them moving, or stops them where they are.
func pull() -> void:
	if _moving:
		_stop()
		return
	_went_up = not _went_up
	if raised <= 0.01:
		_went_up = true
	elif raised >= 0.99:
		_went_up = false
	_goal = 1.0 if _went_up else 0.0
	_moving = true
	if _rattle == null: # Most blinds are never touched.
		_rattle = loop("loop_office80_blinds", Vector3(0, sill + height * 0.6, offset), -6.0, 16.0)
	_rattle.pitch_scale = 1.0 if _went_up else 1.18
	_rattle.play()
	set_process(true)


func _stop() -> void:
	_moving = false
	set_process(false)
	_rattle.stop()
	sound("office80_blinds_stop", Vector3(0, _rail.position.y, offset), -6.0, randf_range(0.93, 1.07))
	_place()


func _process(delta: float) -> void:
	raised = move_toward(raised, _goal, delta * SPEED / height * (1.0 if _went_up else 1.5))
	_place()
	if is_equal_approx(raised, _goal):
		_stop()


## The next of open, half and shut, turning back at the end.
func twist() -> void:
	var next := 0
	for i: int in TILTS.size():
		if tilt < TILTS[i] - 1.0:
			next = i
			break
	sound("office80_slats", Vector3(0, sill + height * 0.5, offset), -8.0, randf_range(0.95, 1.06))
	var turn := create_tween().set_trans(Tween.TRANS_SINE)
	turn.tween_method(func(now: float) -> void:
		tilt = now
		_place(), tilt, TILTS[next], 0.55)
	create_tween().tween_property(_wand, "rotation:y", _wand.rotation.y + TAU, 0.55)
