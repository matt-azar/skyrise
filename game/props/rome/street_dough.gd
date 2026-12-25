class_name RomeStreetDough
extends Prop
## The baker's table. Knead the dough with both hands, then cut the loaf in eight.
## It goes straight into the oven.

enum Step {KNEAD, CUT}

const PUSHES := 10
const SPIN := 1.5 # How fast the board turns under the knife, in radians a second.
const AT := Vector3(0, 0.875, 0.06)
const RISEN := 0.85 # The dough, beside a baked loaf.

var step := Step.KNEAD
var pushes := 0
var cuts := 0
var crooked := 0.0

var _station: PropStation
var _dough: Node3D
var _lump: MeshInstance3D
var _knife: Node3D
var _side := 0
var _squash := 0.0
var _busy := 0.0


func _ready() -> void:
	_station = station("Make a loaf", "", Vector3(0.9, 0.5, 0.6), Vector3(0, 1.0, 0.1), Vector3(0, 1.45, 0.5), Vector3(0, 0.88, 0.02))
	_station.field_of_view = 55.0
	_station.began.connect(_begin)
	_station.pressed.connect(_press)
	_station.finished.connect(func() -> void: set_process(false))
	_dough = pivot(AT)
	_lump = part(RomeFinds.mesh(RomeStreetLoaf.FIND), Vector3.ZERO, _dough)
	_lump.scale = Vector3.ONE * RISEN
	var paint := (_lump.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	paint.albedo_color = RomeStreetLoaf.color(0.0)
	_lump.material_override = paint
	_knife = pivot(Vector3(0.34, 0.885, 0.16))
	var made := BowlingAssembly.new()
	made.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.21, 0.02), Vector2(0.19, 0.04), Vector2(0, 0.036)]), 0.003, Vector3.ZERO, "#8b8d8c r0.35 m0.7")
	made.rounded(Vector3(0.11, 0.03, 0.02), 0.008, Vector3(-0.055, 0.02, 0), "rome_timber_moving")
	part(made.build(), Vector3.ZERO, _knife)
	_rest_knife()
	set_process(false)


func _begin() -> void:
	set_process(true)
	_say()


func _say() -> void:
	_station.say_hint("[A] [D]  Knead, one hand and then the other" if step == Step.KNEAD else "[Space]  Cut across as the mark comes level")


func _press(event: InputEvent) -> void:
	if event.is_echo():
		return
	if step == Step.KNEAD:
		var side := 1 if event.is_action_pressed(&"right") else -1 if event.is_action_pressed(&"left") else 0
		if side != 0 and side != _side:
			knead(side)
	elif event.is_action_pressed(&"fire") and _busy <= 0.0:
		cut()


func knead(side: int) -> void:
	_side = side
	pushes += 1
	_squash = 1.0
	sound("rome_street_dough", AT, -8.0, randf_range(0.9, 1.1))
	if pushes >= PUSHES:
		step = Step.CUT
		cuts = 0
		crooked = 0.0
		_lump.hide()
		_shape()
		_say()


## Cuts right across. The four cuts should be an eighth of a turn apart.
func cut() -> void:
	var off := absf(wrapf(_dough.rotation.y, -PI / 8.0, PI / 8.0)) if cuts > 0 else 0.0
	crooked += off
	cuts += 1
	_busy = 0.35
	sound("rome_street_crust", AT, -12.0, 1.4)
	_shape()
	if cuts == 4:
		_finish()


func _finish() -> void:
	Captions.say(self, "The eight pieces are nearly equal." if crooked < 0.45 else "Some of the eight pieces are much bigger than others.")
	await get_tree().create_timer(0.8, false).timeout
	var oven := get_tree().get_first_node_in_group(RomeStreetOven.GROUP) as RomeStreetOven
	if oven == null or not oven.put_in():
		Captions.say(self, "There is no room in the oven. Take out a loaf first.")
	else:
		Captions.say(self, "The loaf is in the oven. Take it out when it is golden brown.", 4.0)
	_station.leave()
	step = Step.KNEAD
	pushes = 0
	_side = 0
	for old: Node in _dough.get_children():
		if old != _lump:
			old.queue_free()
	_dough.rotation = Vector3.ZERO
	_lump.scale = Vector3.ONE * RISEN
	_lump.show()
	_rest_knife()


func _shape() -> void:
	for old: Node in _dough.get_children():
		if old != _lump:
			old.queue_free()
	var loaf := RomeStreetLoaf.build(0.0, cuts, 0.05)
	_dough.add_child(loaf)
	Blocks.light_from_probes(loaf)


func _rest_knife() -> void:
	_knife.transform = Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0.5, 0)), Vector3(0.36, 0.875, 0.14))


func _process(delta: float) -> void:
	_busy = maxf(_busy - delta, 0.0)
	if step == Step.KNEAD:
		_squash = move_toward(_squash, 0.0, delta * 3.0)
		var flat := sin(_squash * PI) * 0.45
		_lump.scale = Vector3(1.05 + flat * 0.5, 0.8 - flat, 1.05 + flat * 0.3) * RISEN
		_lump.position = Vector3(_side * flat * 0.06, 0, 0)
		_dough.rotation.y += _side * delta * _squash * 1.6
	elif _busy <= 0.0:
		_dough.rotation.y += SPIN * delta
	if step == Step.CUT:
		_knife.transform = Transform3D(Basis.IDENTITY, AT + Vector3(-0.1, 0.02 if _busy > 0.15 else 0.085, 0))
