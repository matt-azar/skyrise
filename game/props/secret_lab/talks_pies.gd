extends Prop
## Three pies in a glass case, cut in eight.

const KINDS: Array[String] = ["cherry", "apple", "lemon"]
const SLICES := 7 # One had gone already.
const SHELVES: Array[float] = [0.03, 0.2, 0.37]

var left: Dictionary = {"cherry": 7, "apple": 7, "lemon": 7}
var is_open := false

var _pies: Dictionary[String, MultiMesh] = {}
var _handles: Dictionary[String, Interactable] = {}
var _door: Node3D
var _door_handle: Interactable


func _ready() -> void:
	remember()
	LabTalksKit.model(self, "pie_case")
	var parts: Array = []
	for i: int in 3:
		parts.append([LabTalksKit.printed(KINDS[i], 0.02), Vector3(0, SHELVES[i] + 0.0115, 0.1725)])
		var pie := MultiMesh.new()
		pie.transform_format = MultiMesh.TRANSFORM_3D
		pie.mesh = LabTalksKit.model_mesh("pie_" + KINDS[i])
		pie.instance_count = SLICES
		for n: int in SLICES:
			var turn := Basis(Vector3.UP, TAU * n / 8.0 + 0.5)
			pie.set_instance_transform(n, Transform3D(turn))
		var node := MultiMeshInstance3D.new()
		node.multimesh = pie
		node.position = Vector3(0, SHELVES[i] + 0.004, 0)
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		node.visibility_range_end = 14.0
		add_child(node)
		_pies[KINDS[i]] = pie
		_handles[KINDS[i]] = handle("", Vector3(0.32, 0.13, 0.24), Vector3(0, SHELVES[i] + 0.07, 0.03), _take.bind(KINDS[i]))
	part(LabTalksKit.join(parts), Vector3.ZERO)
	_door = pivot(Vector3(-0.182, 0.28, 0.176))
	LabTalksKit.model(_door, "pie_door")
	_door_handle = handle("", Vector3(0.36, 0.5, 0.03), Vector3(0.182, 0, 0.012), func(_player: Player) -> void:
		is_open = not is_open
		sound("lab_talks_case", Vector3(0, 0.3, 0.17), -8.0, 1.0 if is_open else 0.9)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", -1.95 if is_open else 0.0, 0.4)
		_name(), _door)
	_show()


func capture() -> Variant:
	return {"left": left, "open": is_open}


func restore(state: Variant) -> void:
	for pie: String in KINDS:
		left[pie] = int((state.get("left", {}) as Dictionary).get(pie, SLICES))
	is_open = bool(state.get("open", false))
	_show()


func _take(player: Player, pie: String) -> void:
	if int(left[pie]) <= 0:
		return
	left[pie] = int(left[pie]) - 1
	sound("lab_talks_plate", Vector3(0, 0.2, 0.1), -8.0)
	LabTalksFood.serve(player, LabTalksFood.new(pie))
	_show()


func _show() -> void:
	for pie: String in KINDS:
		_pies[pie].visible_instance_count = int(left[pie])
	_door.rotation.y = -1.95 if is_open else 0.0
	_name()


func _name() -> void:
	_door_handle.prompt = "Shut the case" if is_open else "Open the case"
	for pie: String in KINDS:
		_handles[pie].enabled = is_open and int(left[pie]) > 0
		_handles[pie].prompt = "Take some %s pie" % pie
