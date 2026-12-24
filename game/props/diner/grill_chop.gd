class_name DinerGrillChop
extends Prop
## A chopping board. Whole vegetables go under the knife a slice at a time, and the
## slices go into the steel pan. The origin is on the table under the board's middle.

const LONG := 0.09 ## A vegetable's length.
const SLICES := 9
const HERE := Vector3(-0.04, 0.024, 0.02)
const PAN := Vector3(0.33, 0.045, 0.0)
## Name, skin, flesh, how wide, and what the middle looks like.
const KINDS: Array[Array] = [
	["Tomato", "b81f12", "dd5336", 0.036, "c4301a"], ["Onion", "c98a3a", "f1ebdc", 0.036, "d9d2ba"], ["Pickle", "4f6a1c", "a9b552", 0.018, "c8cc80"], ["Potato", "a47a48", "efe0ae", 0.031, "efe0ae"],
]

var kind := 0
var cuts := 0
## How many whole ones were sliced.
var sliced := 0

var _station: PropStation
var _whole: MeshInstance3D
var _knife: Node3D
var _slices: Array[Node3D] = []
var _heap: Node3D
var _busy := false


func _ready() -> void:
	remember()
	_whole = part(null, HERE)
	_heap = pivot(PAN)
	_knife = pivot(Vector3.ZERO)
	var made := BowlingAssembly.new()
	const EDGE := "#c9cdd0 r0.2 m0.9"
	made.prism(PackedVector2Array([Vector2(-0.12, 0), Vector2(0.1, 0), Vector2(0.1, 0.045), Vector2(-0.05, 0.045), Vector2(-0.1, 0.028)]), 0.002, Vector3.ZERO, EDGE, Vector3(0, 90, 0))
	made.rounded(Vector3(0.018, 0.026, 0.12), 0.007, Vector3(0, 0.036, -0.155), "#4a2814 r0.5")
	part(made.build(), Vector3.ZERO, _knife)
	_knife.rotation.y = PI
	_station = station("Slice something", "[Space]  Slice   [A] [D]  Something else   [Esc]  Put the knife down", Vector3(0.62, 0.2, 0.34), Vector3(0.08, 0.1, 0), Vector3(0.06, 0.5, 0.34), Vector3(0.06, 0.03, 0.0))
	_station.field_of_view = 52.0
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(func() -> void: _rest())
	_rest()
	_show()
	_fill()


func capture() -> Variant:
	return {"sliced": sliced, "kind": kind}


func restore(state: Variant) -> void:
	sliced = int((state as Dictionary).get("sliced", 0))
	kind = int((state as Dictionary).get("kind", 0)) % KINDS.size()
	cuts = 0
	_show()
	_fill()


func _rest() -> void:
	_knife.position = Vector3(0.14, 0.027, -0.02)
	_knife.rotation = Vector3(0, PI + 0.25, PI / 2.0)


func _on_pressed(event: InputEvent) -> void:
	if _busy:
		return
	if event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		slice()
	elif cuts == 0 and (event.is_action_pressed(&"left") or event.is_action_pressed(&"right")):
		kind = posmod(kind + (1 if event.is_action_pressed(&"right") else -1), KINDS.size())
		sound("diner_grill_plop", HERE, -12.0)
		_show()


## One stroke of the knife.
func slice() -> void:
	_busy = true
	var x := _edge(cuts + 1)
	var move := create_tween().set_trans(Tween.TRANS_QUAD)
	_knife.rotation = Vector3(0, PI, 0)
	_knife.position = Vector3(HERE.x + x, 0.1, HERE.z)
	move.tween_property(_knife, "position:y", 0.0245, 0.07).set_ease(Tween.EASE_IN)
	move.tween_callback(func() -> void:
		sound("diner_grill_chop", HERE, -5.0, randf_range(0.92, 1.1))
		cuts += 1
		var cut := pivot(HERE + Vector3(x + LONG / SLICES / 2.0, _radius(x), 0))
		part(_piece(_edge(cuts), _edge(cuts - 1)), Vector3(-x - LONG / SLICES / 2.0, -_radius(x), 0), cut)
		_slices.append(cut)
		var fall := cut.create_tween().set_parallel()
		fall.tween_property(cut, "position", Vector3(HERE.x + LONG / 2.0 + 0.055 - cuts * 0.011, HERE.y + 0.006 + 0.0025 * cuts, HERE.z + 0.004 * sin(cuts * 3.0)), 0.13)
		fall.tween_property(cut, "rotation:z", -1.15, 0.13)
		_show())
	move.tween_property(_knife, "position:y", 0.09, 0.09)
	move.tween_callback(func() -> void:
		_busy = false
		if cuts >= SLICES:
			_sweep())


func _sweep() -> void:
	_busy = true
	sliced += 1
	sound("diner_grill_scrape", HERE, -14.0, 1.5)
	for i: int in _slices.size():
		var away := _slices[i].create_tween()
		away.tween_interval(0.25 + i * 0.02)
		away.tween_property(_slices[i], "position", PAN + Vector3(0, 0.05, 0), 0.22).set_trans(Tween.TRANS_SINE)
		away.tween_callback(_slices[i].queue_free)
	_slices.clear()
	await get_tree().create_timer(0.7, false).timeout
	sound("diner_grill_plop", PAN, -8.0)
	cuts = 0
	_fill()
	_show()
	_busy = false
	if sliced % 5 == 0:
		Captions.say(self, ["That's plenty. Nobody said stop, though.", "The pans are full. Somebody keeps emptying them.", "Fingers still ten."][(sliced / 5 - 1) % 3])


static func _edge(cut: int) -> float:
	return LONG / 2.0 - LONG * cut / SLICES


func _radius(x: float) -> float:
	var wide := float(KINDS[kind][3])
	return wide * pow(maxf(1.0 - pow(absf(x) / (LONG / 2.0), 2.6), 0.0), 0.5)


## The vegetable from one place along it to another, with its cut faces.
func _piece(from: float, to: float) -> ArrayMesh:
	const K := DinerGrillMesh.Kind
	var mesh := DinerGrillMesh.new()
	var high := float(KINDS[kind][3])
	mesh.at = Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0, high * 0.97, 0))
	var skin := Color(String(KINDS[kind][1]))
	var flesh := Color(String(KINDS[kind][2]))
	var core := Color(String(KINDS[kind][4]))
	var rows: Array = [[0.0, from, core, 0.3, K.PAINT, 0.2, 0.0], [_radius(from) * 0.55, from, core, 0.25, K.PAINT, 0.5, 0.0], [_radius(from) * 0.62, from, flesh, 0.25, K.PAINT, 0.1, 0.0], [_radius(from) * 0.94, from, flesh, 0.25, K.PAINT, 0.1, 0.0]]
	var steps := maxi(roundi((to - from) / 0.009), 1)
	for i: int in steps + 1:
		var x := lerpf(from, to, float(i) / steps)
		rows.append([maxf(_radius(x), 0.0006), x, skin, 0.3, K.PAINT, 0.25, 0.0])
	rows.append_array([[_radius(to) * 0.94, to, flesh, 0.25, K.PAINT, 0.1, 1.0], [_radius(to) * 0.62, to, flesh, 0.25, K.PAINT, 0.1, 1.0], [_radius(to) * 0.55, to, core, 0.25, K.PAINT, 0.5, 1.0], [0.0, to, core, 0.3, K.PAINT, 0.2, 1.0]])
	mesh.turn(DinerGrillMesh.round_shape(18, 0.03, kind), rows)
	return mesh.build()


func _show() -> void:
	_whole.visible = cuts < SLICES
	if cuts < SLICES:
		_whole.mesh = _piece(-LONG / 2.0, _edge(cuts))


func _fill() -> void:
	for old: Node in _heap.get_children():
		old.queue_free()
	for i: int in mini(sliced, 5):
		var heap := part(DinerGrillFood.piece(["tomato", "onion", "pickle"][i % 3]), Vector3(0, 0.005 * i, 0.02 * (i % 3 - 1)), _heap)
		heap.set_instance_shader_parameter(&"done", Vector2.ONE)
		heap.rotation.y = i * 2.0
