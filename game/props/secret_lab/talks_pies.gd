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
	var parts: Array = [[LabTalksKit.soft(Vector3(0.38, 0.026, 0.36), 0.006, LabTalksKit.ALUMINUM), Vector3(0, 0.013, 0)], [LabTalksKit.soft(Vector3(0.38, 0.022, 0.36), 0.006, LabTalksKit.ALUMINUM), Vector3(0, 0.545, 0)]]
	for x: float in [-0.182, 0.182]:
		for z: float in [-0.172, 0.172]:
			parts.append([LabTalksKit.box(Vector3(0.012, 0.52, 0.012), "chrome"), Vector3(x, 0.28, z)])
	for y: float in SHELVES.slice(1):
		parts.append([LabTalksKit.box(Vector3(0.36, 0.006, 0.34), "#b8c8c6 r0.1 m0.3"), Vector3(0, y - 0.004, 0)])
	for i: int in 3:
		parts.append([LabTalksKit.printed(KINDS[i], 0.02), Vector3(-0.0, SHELVES[i] + 0.012, 0.17)])
		parts.append([LabTalksKit.lathe([[0, 0], [0.12, 0], [0.135, 0.02], [0.137, 0.02], [0.122, 0.002], [0, 0.002]], "#a9afae r0.35 m0.8", 24), Vector3(0, SHELVES[i], 0)])
		var pie := MultiMesh.new()
		pie.transform_format = MultiMesh.TRANSFORM_3D
		pie.mesh = LabTalksFood.wedge(KINDS[i])
		pie.instance_count = SLICES
		for n: int in SLICES:
			var turn := Basis(Vector3.UP, TAU * n / 8.0 + 0.5)
			pie.set_instance_transform(n, Transform3D(turn, turn * Vector3(0, 0, -0.056)))
		var node := MultiMeshInstance3D.new()
		node.multimesh = pie
		node.position = Vector3(0, SHELVES[i] + 0.004, 0)
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		node.visibility_range_end = 14.0
		add_child(node)
		_pies[KINDS[i]] = pie
		_handles[KINDS[i]] = handle("", Vector3(0.32, 0.13, 0.24), Vector3(0, SHELVES[i] + 0.07, 0.03), _take.bind(KINDS[i]))
	part(LabTalksKit.join(parts), Vector3.ZERO)
	var glass: Array = [] # The sides are one see-through mesh.
	for x: float in [-0.184, 0.184]:
		glass.append([LabTalksKit.box(Vector3(0.003, 0.5, 0.33), LabTalksKit.GLASS), Vector3(x, 0.28, 0)])
	part(LabTalksKit.join(glass), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_door = pivot(Vector3(-0.182, 0.28, 0.176))
	part(LabTalksKit.box(Vector3(0.36, 0.5, 0.004), LabTalksKit.GLASS), Vector3(0.182, 0, 0), _door).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part(LabTalksKit.join([[LabTalksKit.box(Vector3(0.364, 0.01, 0.01), "chrome"), Vector3(0.182, 0.25, 0)], [LabTalksKit.box(Vector3(0.364, 0.01, 0.01), "chrome"), Vector3(0.182, -0.25, 0)], [LabTalksKit.lathe([[0, 0], [0.006, 0], [0.012, 0.014], [0.008, 0.022], [0, 0.024]], "chrome", 12), LabTalksKit.at(0.34, 0, 0.002, Vector3(PI / 2.0, 0, 0))]]), Vector3.ZERO, _door)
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
	if KINDS.all(func(one: String) -> bool: return int(left[one]) == 0): # He was ready for this.
		Captions.say(self, "All gone. There's a note under the last tin: \"Good.\"", 4.0)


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
