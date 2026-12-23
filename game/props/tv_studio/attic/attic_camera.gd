extends Prop
## Camera six, which films the puppet stage. Its lens zooms, its lamp shows when
## it is on air, and it has a small screen on its back.

const ID := &"cam6"
const WIDE := 21.0
const TIGHT := 12.0

@export var target := Vector3(0, 1.42, 5.2) ## The point it looks at, from its own foot.

var tight := false

var _head: Node3D
var _camera: Camera3D
var _tally: MeshInstance3D
var _net: TvNet
var _handle: Interactable


func _ready() -> void:
	remember()
	_head = pivot(Vector3(0, 1.5, 0))
	AtticKit.rounded(_head, Vector3(0.26, 0.27, 0.5), 0.03, Vector3(0, 0, -0.02), "#c4bba6 r0.45")
	for i: int in 3:
		AtticKit.box(_head, Vector3(0.264, 0.018, 0.4), Vector3(0, -0.05 - i * 0.024, -0.03), [AtticKit.ORANGE, AtticKit.MUSTARD, AtticKit.TEAL][i])
	AtticKit.lathe(_head, [Vector2(0.075, 0), Vector2(0.075, 0.1), Vector2(0.088, 0.11), Vector2(0.088, 0.17), Vector2(0.07, 0.17), Vector2(0.06, 0.12), Vector2(0, 0.12)], Vector3(0, 0.0, 0.22), "#17181c r0.35", Vector3(PI / 2.0, 0, 0))
	AtticKit.ball(_head, Vector3(0.12, 0.12, 0.03), Vector3(0, 0, 0.345), "#1c2038 r0.05")
	for side: float in [-1.0, 1.0]:
		AtticKit.tube(_head, [Vector3(side * 0.08, -0.12, -0.2), Vector3(side * 0.16, -0.16, -0.35), Vector3(side * 0.2, -0.14, -0.55)], 0.011, "#17181c r0.4")
		AtticKit.ball(_head, Vector3(0.034, 0.034, 0.12), Vector3(side * 0.2, -0.14, -0.56), "#17181c r0.8")
	AtticKit.rounded(_head, Vector3(0.3, 0.2, 0.14), 0.02, Vector3(0, 0.02, -0.33), "#17181c r0.6")
	AtticKit.rounded(_head, Vector3(0.1, 0.045, 0.06), 0.01, Vector3(0, 0.155, 0.1), "#17181c r0.6")
	AtticKit.fuse(_head)
	var number := words("6", 0.13, Vector3(0.1315, 0.055, 0.05), Color("14213d"), "bold", _head)
	number.rotation.y = PI / 2.0
	_tally = AtticKit.rounded(_head, Vector3(0.085, 0.03, 0.05), 0.008, Vector3(0, 0.185, 0.1), "#4a1410 r0.3")
	var screen := TvScreen.make(ID, Vector2(0.25, 0.14))
	screen.position = Vector3(0, 0.02, -0.402)
	screen.rotation.y = PI
	_head.add_child(screen)
	var mount := pivot(Vector3(0, 0, 0.36), _head)
	mount.rotation.y = PI
	_aim()
	_net = TvNet.of(self)
	_camera = _net.add_camera(ID, "Camera 6: The Attic Window", mount, WIDE)
	_net.on_air_changed.connect(func(_live: bool) -> void: _show())
	_net.program_changed.connect(_show)
	_handle = handle("", Vector3(0.34, 0.34, 0.6), Vector3.ZERO, func(_by: Player) -> void:
		tight = not tight
		sound("click", Vector3.UP * 1.5, -8.0)
		_show(), _head)
	_show()
	_camera.fov = TIGHT if tight else WIDE


func capture() -> Variant:
	return tight


func restore(state: Variant) -> void:
	tight = bool(state)
	_show()


func _aim() -> void:
	_head.basis = Basis.looking_at(target - _head.position, Vector3.UP, true)


func _show() -> void:
	_handle.prompt = "Pull camera 6 out wide" if tight else "Push camera 6 in close"
	if is_instance_valid(_camera):
		create_tween().tween_property(_camera, "fov", TIGHT if tight else WIDE, 1.0).set_trans(Tween.TRANS_SINE)
	var live := is_instance_valid(_net) and _net.on_air and _net.program == ID
	(_tally.mesh as ArrayMesh).surface_set_material(0, Blocks.material("#ff3a24 g3" if live else "#4a1410 r0.3"))
