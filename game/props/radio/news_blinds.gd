extends Prop
## Window blinds. The cord closes them, then draws them up, then lets them down.

enum {OPEN, CLOSED, RAISED}

const SLATS := 28
const TOP := 2.62
const DROP := 1.98
const PROMPTS: Array[String] = ["Close the blinds", "Draw up the blinds", "Let down the blinds"]

@export var start := OPEN

var state := OPEN

var _tilt := 0.0
var _lift := 0.0
var _slats: MultiMesh
var _rail: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	add_to_group(RadioNews.WATCHED)
	_slats = MultiMesh.new()
	_slats.transform_format = MultiMesh.TRANSFORM_3D
	_slats.mesh = Blocks.box_mesh(Vector3(2.8, 0.003, 0.084), "#d8c49a r0.5")
	_slats.instance_count = SLATS
	var node := MultiMeshInstance3D.new()
	node.multimesh = _slats
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.custom_aabb = AABB(Vector3(-1.42, 0.5, -0.05), Vector3(2.84, 2.3, 0.1))
	add_child(node)
	_rail = pivot(Vector3.ZERO)
	rounded(Vector3(2.8, 0.024, 0.05), 0.006, Vector3.ZERO, "radio_walnut", _rail)
	for x: float in [-0.95, 0.95]:
		box(Vector3(0.018, 0.012, 0.054), Vector3(x, 0, 0), "#b8532a r0.7", _rail)
	_handle = handle("", Vector3(0.16, 0.8, 0.14), Vector3(1.27, 1.5, 0.08), func(_player: Player) -> void: _set_state((state + 1) % 3))
	_set_state(start, true)


func room_says() -> String:
	return "blinds" if state == CLOSED else ""


func capture() -> Variant:
	return state


func restore(saved: Variant) -> void:
	_set_state(int(saved), true)


func _set_state(new_state: int, instant := false) -> void:
	state = new_state
	_handle.prompt = PROMPTS[state]
	var tilt := 1.32 if state == CLOSED else 0.12
	var lift := 1.0 if state == RAISED else 0.0
	if instant:
		_tilt = tilt
		_lift = lift
		_arrange()
		return
	sound("radio_blinds", Vector3(0, 1.7, 0), -10.0, 1.0 if state == CLOSED else 0.85)
	var from := Vector2(_tilt, _lift)
	create_tween().tween_method(func(at: Vector2) -> void:
		_tilt = at.x
		_lift = at.y
		_arrange(), from, Vector2(tilt, lift), 0.35 if state == CLOSED else 0.9).set_trans(Tween.TRANS_SINE)


func _arrange() -> void:
	var gap := lerpf(DROP / SLATS, 0.0045, _lift)
	for i: int in SLATS:
		_slats.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, _tilt), Vector3(0, TOP - (i + 1) * gap, 0)))
	_rail.position.y = TOP - (SLATS + 1) * gap - 0.01
