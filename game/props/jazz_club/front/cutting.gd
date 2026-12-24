class_name LullFrontCutting
extends Prop
## The cutting place on the shop's counter. Cloth is drawn off a bolt along the brass
## rule and cut with the long shears. The origin is on the counter's top, and +Z is the customer's side.

const BOLT_X := -0.56
const EDGE := -0.42 # Where the shears go, and the rule starts.
const YARD := 0.914
const SNIPS := 5
const LONGEST := 20 # Quarters of a yard.
const PULL := 3.2 # Quarters a second.
const REMARKS: Array[String] = ["He would have cut it a thumb short.", "Straight as a hymn.", "Selvage to selvage.", "The bolt looks no smaller."]

var kind := 0
var drawn := 0.0 # Quarters of a yard.
var snips := 0
var sold := 0 # Quarters, ever.

var _station: PropStation
var _bolt: MeshInstance3D
var _cloth: Node3D
var _flat: MeshInstance3D
var _folds: MeshInstance3D
var _gash: MeshInstance3D
var _shears: Node3D
var _blades: Array[Node3D] = []
var _tween: Tween
var _busy := false
var _sounded := 0


func _ready() -> void:
	remember()
	_bolt = part(null, Vector3(BOLT_X - 0.05, 0.002, 0))
	_cloth = pivot(Vector3(BOLT_X, 0.003, 0))
	_flat = part(null, Vector3.ZERO, _cloth)
	_folds = part(null, Vector3.ZERO, _cloth)
	_gash = box(Vector3(0.012, 0.004, 1.0), Vector3(EDGE, 0.006, 0), "jazz_lacquer")
	_make_shears()
	_station = station("Measure and cut some cloth", "", Vector3(1.7, 0.34, 0.62), Vector3(0, 0.15, 0), Vector3(-0.02, 0.8, 0.52), Vector3(-0.02, 0.0, -0.03))
	_station.pressed.connect(_pressed)
	_station.began.connect(_say)
	_station.finished.connect(_rest)
	set_process(false)
	_show()


func _process(delta: float) -> void:
	if not _station.in_use() or snips > 0 or _busy or not _station.is_held():
		return
	var before := floori(drawn)
	drawn = minf(drawn + PULL * delta, LONGEST)
	if floori(drawn) > before:
		if floori(drawn) >= _sounded + 2:
			_sounded = floori(drawn)
			sound("jazz_front_pull", Vector3(BOLT_X, 0, 0), -9.0, randf_range(0.95, 1.08))
		_say()
	_show()


func _pressed(event: InputEvent) -> void:
	if _busy:
		return
	if (event.is_action_pressed(&"left") or event.is_action_pressed(&"right")) and snips == 0:
		kind = wrapi(kind + (1 if event.is_action_pressed(&"right") else -1), 0, LullFront.CLOTHS.size())
		drawn = 0.0
		_sounded = 0
		sound("jazz_front_fold", Vector3(BOLT_X, 0, 0), -9.0)
		_show()
		_say()
	elif event.is_action_pressed(&"back"):
		_snip()


func quarters() -> int:
	return clampi(roundi(drawn), 0, LONGEST)


func _snip() -> void:
	if quarters() < 1:
		sound("jazz_front_snip", Vector3(EDGE, 0, 0), -10.0, 1.2)
		Captions.say(self, "Nothing between the blades but afternoon.")
		return
	snips += 1
	sound("jazz_front_snip", Vector3(EDGE, 0, 0), -3.0, randf_range(0.95, 1.05))
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_part_blades, 0.42, 0.0, 0.2)
	_tween.parallel().tween_property(_shears, "position:z", _blade_at(snips), 0.22)
	_tween.tween_method(_part_blades, 0.0, 0.42, 0.12)
	_show()
	_say()
	if snips >= SNIPS:
		_finish_piece()


func _finish_piece() -> void:
	_busy = true
	await get_tree().create_timer(0.45, false).timeout
	if not is_inside_tree():
		return
	var length := quarters()
	sold += length
	sound("jazz_front_fold", Vector3.ZERO, -5.0)
	var piece := LullFront.cloth(self, kind, length)
	var player := _station.player if _station.in_use() else get_tree().get_first_node_in_group(&"player") as Player
	drawn = 0.0
	snips = 0
	_sounded = 0
	_busy = false
	_station.leave()
	_rest()
	if player != null:
		Hands.of(player).take(piece)
		Captions.say(self, "%s, %d cents. %s" % [piece.title, ceili(length * int(LullFront.CLOTHS[kind][2]) / 4.0), REMARKS[sold % REMARKS.size()]], 5.0)
	fact("jazz_front_cloth")


func _say() -> void:
	set_process(true)
	if snips > 0:
		_station.say_hint("[S]  Snip")
	else:
		var length := quarters()
		_station.say_hint("[A] [D]  %s      [Space]  Draw it off%s" % [String(LullFront.CLOTHS[kind][0]).capitalize(), "      [S]  Cut " + LullFront.yards(length) if length > 0 else ""])


func _rest() -> void:
	set_process(false)
	if not is_inside_tree():
		return
	_part_blades(0.0)
	_shears.transform = Transform3D(Basis(Vector3.UP, 1.9), Vector3(0.62, 0.012, 0.2))
	_show()


func _blade_at(cuts: int) -> float:
	return 0.36 - 0.13 * cuts


func _show() -> void:
	var paint: String = LullFront.CLOTHS[kind][1]
	_bolt.mesh = Shapes.prism(LullFront.bolt_outline(0.2, 0.09), 0.56, Blocks.material(paint))
	var out := minf(drawn / 4.0, 1.0) * YARD
	var length := EDGE - BOLT_X + maxf(out, 0.03)
	_flat.mesh = Blocks.box_mesh(Vector3(length, 0.004, 0.54), paint)
	_flat.position = Vector3(length / 2.0, 0.002, 0)
	var piled := maxf(drawn / 4.0 - 1.0, 0.0)
	_folds.visible = piled > 0.0
	if piled > 0.0:
		_folds.mesh = Blocks.rounded_mesh(Vector3(0.18, 0.012 + piled * 0.014, 0.54), 0.005, paint)
		_folds.position = Vector3(length - 0.09, 0.006 + piled * 0.007, 0)
	_gash.visible = snips > 0
	_gash.scale.z = maxf(snips * 0.115, 0.01)
	_gash.position.z = 0.285 - snips * 0.0575
	if _station != null and _station.in_use() and drawn > 0.4 and snips == 0:
		_shears.transform = Transform3D(Basis.IDENTITY, Vector3(EDGE, 0.016, _blade_at(0)))


func _make_shears() -> void:
	_shears = pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var blade := pivot(Vector3.ZERO, _shears)
		part(Shapes.prism(PackedVector2Array([Vector2(-0.011, 0.0), Vector2(0.011, 0.0), Vector2(0.002, 0.17), Vector2(-0.002, 0.17)]), 0.0025, Blocks.material(LullFront.NICKEL)), Vector3(0, side * 0.0015, 0), blade).rotation.x = -PI / 2.0
		tube([Vector3(0, 0, 0), Vector3(-side * 0.012, 0, 0.05), Vector3(-side * 0.018, 0, 0.075)], 0.006, LullFront.BLACK, blade)
		var ring: Array[Vector3] = []
		for i: int in 13:
			ring.append(Vector3(-side * 0.032 + cos(TAU * i / 12.0) * 0.021, 0, 0.108 + sin(TAU * i / 12.0) * 0.034))
		tube(ring, 0.0055, LullFront.BLACK, blade)
		_blades.append(blade)
	cylinder(0.006, 0.008, Vector3.ZERO, LullFront.BRASS, _shears)
	_shears.transform = Transform3D(Basis(Vector3.UP, 1.9), Vector3(0.62, 0.012, 0.2))


func _part_blades(angle: float) -> void:
	_blades[0].rotation.y = angle / 2.0
	_blades[1].rotation.y = -angle / 2.0


func capture() -> Dictionary:
	return {"kind": kind, "sold": sold}


func restore(state: Dictionary) -> void:
	kind = clampi(int(state.get("kind", 0)), 0, LullFront.CLOTHS.size() - 1)
	sold = int(state.get("sold", 0))
	_show()
