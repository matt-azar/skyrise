class_name RomeCampWhetstone
extends Prop
## A sword and a stone. Long, even strokes, one way and then the other.

const STROKES := 14
const HINT := "[A] [D]  Draw the blade, first one way and then the other, slowly      [Esc]  Put it down"
const DONE := "[Space]  Try the edge on a straw      [A] [D]  More      [Esc]  Put it down"
const TOP := 0.612

var edge := 0.0
var cuts := 0

var _station: PropStation
var _sword: Node3D
var _bright: MeshInstance3D
var _shine: StandardMaterial3D
var _straw: Array[MeshInstance3D] = []
var _tween: Tween
var _side := 0
var _since := 9.0
var _busy := false


func _ready() -> void:
	_sword = pivot(Vector3(0.05, TOP, 0.04))
	var blade := PackedVector2Array([Vector2(-0.34, 0), Vector2(-0.27, 0.024), Vector2(0.16, 0.026), Vector2(0.16, -0.026), Vector2(-0.27, -0.024)])
	var turned := Vector3(90, 0, 0)
	part(RomeCampKit.merge([[Shapes.prism(blade, 0.006, Blocks.material("#6d7276 r0.42 m0.8")), RomeCampKit.put(Vector3.ZERO, turned)], [Blocks.box_mesh(Vector3(0.38, 0.0075, 0.006), "#4d5256 r0.5 m0.8"), RomeCampKit.put(Vector3(-0.04, 0, 0))],
			[Blocks.rounded_mesh(Vector3(0.03, 0.03, 0.085), 0.01, RomeCampKit.WOOD), RomeCampKit.put(Vector3(0.175, 0, 0))], [Shapes.tube(PackedVector3Array([Vector3(0.19, 0, 0), Vector3(0.29, 0, 0)]), 0.014, Blocks.material("#c6b590 r0.5"), 8), RomeCampKit.put(Vector3.ZERO)],
			[Shapes.sphere(Vector3(0.045, 0.045, 0.05), Blocks.material(RomeCampKit.WOOD), 12), RomeCampKit.put(Vector3(0.305, 0, 0))]]), Vector3.ZERO, _sword)
	words("M . BRVTVS", 0.013, Vector3(-0.02, 0.0045, 0.0), Color("22262a"), "serif_bold", _sword).rotation_degrees = Vector3(-90, 0, 0)
	_shine = StandardMaterial3D.new()
	_shine.albedo_color = Color("e8eef2")
	_shine.metallic = 0.9
	_shine.roughness = 0.12
	_shine.emission_enabled = true
	_shine.emission = Color("b8c8d8")
	_bright = box(Vector3(0.42, 0.0066, 0.003), Vector3(-0.06, 0, 0.0245), "#e8eef2", _sword)
	_bright.material_override = _shine
	for i: int in 2: # One straw, in the two pieces it is about to be.
		var half := pivot(Vector3.ZERO)
		var piece := tube([Vector3(0, 0, 0), Vector3(0, 0, 0.09 if i == 0 else -0.09)], 0.0022, "#d2b66c r1", half)
		piece.visible = false
		_straw.append(piece)
	_station = station("Put an edge on the sword", HINT, Vector3(0.6, 0.2, 0.4), Vector3(0, 0.67, 0.03), Vector3(0, 1.14, 0.42), Vector3(0, TOP, 0.0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_side = 0
		if edge >= 1.0:
			_station.say_hint(DONE))
	_station.finished.connect(func() -> void:
		_station.hint = HINT
		_pose(Vector3(0.05, TOP, 0.04), Vector3.ZERO, 0.3))
	remember()
	_show()


func _process(delta: float) -> void:
	_since += delta


func _on_pressed(event: InputEvent) -> void:
	if event.is_echo() or _busy:
		return
	if event.is_action_pressed(&"left"):
		stroke(-1)
	elif event.is_action_pressed(&"right"):
		stroke(1)
	elif RomeCampKit.fire(event) and edge >= 1.0:
		_cut()


func stroke(way: int) -> void:
	if way == _side:
		_station.say_hint("The other way now. It has two sides.")
		return
	var hurried := _since < 0.32
	_side = way
	_since = 0.0
	sound("rome_camp_stone_%d" % (0 if way < 0 else 1), Vector3(0, TOP, 0), -4.0, (1.18 if hurried else 1.0) + edge * 0.12)
	_pose(Vector3(0.05 + way * 0.13, TOP, 0.03 + way * 0.012), Vector3(way * 0.16, way * 0.12, 0), 0.26 if hurried else 0.5)
	if hurried:
		_spark()
		_station.say_hint("Slower. It is a sword, not a saw.")
		return
	var before := edge
	edge = minf(edge + 1.0 / STROKES, 1.0)
	if edge > 0.999:
		edge = 1.0
	_show()
	if edge == 1.0 and before < 1.0:
		Captions.say(self, "An edge you could be proud of, if you did not think about it.")
		_station.say_hint(DONE)


func _pose(to: Vector3, tilt: Vector3, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_sword, ^"position", to, seconds)
	_tween.tween_property(_sword, ^"rotation", tilt, seconds)


func _spark() -> void:
	for i: int in 5:
		var spark := ball(0.0025, Vector3(randf_range(-0.05, 0.05), TOP + 0.01, 0.05), "#ffd27a g4")
		var fly := create_tween()
		fly.tween_property(spark, ^"position", spark.position + Vector3(randf_range(-0.15, 0.15), randf_range(0.02, 0.12), randf_range(0.02, 0.14)), 0.25)
		fly.tween_callback(spark.queue_free)


func _cut() -> void:
	_busy = true
	cuts += 1
	for i: int in 2:
		_straw[i].visible = true
		(_straw[i].get_parent() as Node3D).transform = Transform3D(Basis.IDENTITY, Vector3(-0.08, TOP + 0.13, 0.03))
	_pose(Vector3(0.0, TOP + 0.24, 0.03), Vector3(0, 0, 0.1), 0.35)
	await get_tree().create_timer(0.5, false).timeout
	_pose(Vector3(0.02, TOP + 0.03, 0.03), Vector3(PI / 2.0, 0, 0.0), 0.14)
	sound("rome_camp_slice", Vector3(0, TOP, 0), -4.0)
	for i: int in 2:
		var fall := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var half := _straw[i].get_parent() as Node3D
		fall.tween_property(half, ^"position", Vector3(-0.08, TOP - 0.03, 0.09 if i == 0 else -0.06), 0.45)
		fall.tween_property(half, ^"rotation", Vector3(0.5 if i == 0 else -0.6, 0.4, 0), 0.45)
	await get_tree().create_timer(0.7, false).timeout
	Captions.say(self, ["The straw did not notice.", "Two straws. Then four. It is only arithmetic.", "“Hold then my sword,” somebody will say, before tomorrow is over."][mini(cuts - 1, 2)])
	_pose(Vector3(0.05, TOP, 0.04), Vector3.ZERO, 0.5)
	_side = 0
	_busy = false


func _show() -> void:
	_bright.visible = edge > 0.02
	_bright.scale = Vector3(0.15 + 0.85 * edge, 1, 0.4 + edge)
	_shine.emission_energy_multiplier = 0.35 * edge


func capture() -> Dictionary:
	return {"edge": edge, "cuts": cuts}


func restore(state: Dictionary) -> void:
	edge = float(state.get("edge", 0.0))
	cuts = int(state.get("cuts", 0))
	_show()
