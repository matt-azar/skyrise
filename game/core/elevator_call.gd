class_name ElevatorCall
extends Prop
## The two buttons that call the elevator, on a brass plate. Faces +Z, and is narrow
## enough for the frame of the doorway, where nothing on a floor can stand in front.

signal called

const SIZE := Vector2(0.082, 0.2)
const LIT := "#ffb84d g2.6"
const UNLIT := "#f4e6c8 r0.5 g0.35"

var _arrows: Array[MeshInstance3D] = []


func _ready() -> void:
	rounded(Vector3(SIZE.x, SIZE.y, 0.006), 0.0028, Vector3(0, 0, 0.001), ElevatorPanel.BRASS)
	rounded(Vector3(SIZE.x - 0.01, SIZE.y - 0.01, 0.008), 0.003, Vector3(0, 0, 0.002), "#3a2c20 r0.34 m0.75")
	var button := handle("Call elevator", Vector3(0.13, 0.24, 0.06), Vector3(0, 0, 0.006), func(_player: Player) -> void: called.emit())
	button.name = "Button"
	var caps: Array[Node3D] = []
	for way: float in [1.0, -1.0]:
		var cap := pivot(Vector3(0, way * 0.043, 0.005), self)
		caps.append(cap)
		var turned := pivot(Vector3.ZERO, cap)
		turned.rotation.x = PI / 2.0
		turned.scale = Vector3.ONE * 0.92
		part(ElevatorPanel.ring_mesh(), Vector3.ZERO, turned)
		part(ElevatorPanel.face_mesh(), Vector3.ZERO, turned)
		var outline := PackedVector2Array([Vector2(-0.0105, -0.0085 * way), Vector2(0, 0.0095 * way), Vector2(0.0105, -0.0085 * way)])
		_arrows.append(part(Shapes.prism(outline, 0.001, Blocks.material(UNLIT)), Vector3(0, 0, 0.0082), cap))
	button.used.connect(func(_player: Player) -> void:
		Sounds.play(self, "button", Vector3.ZERO, -14.0)
		var push := create_tween()
		for cap: Node3D in caps:
			push.parallel().tween_property(cap, "position:z", 0.002, 0.05)
		push.chain().tween_interval(0.02)
		for cap: Node3D in caps:
			push.parallel().tween_property(cap, "position:z", 0.005, 0.12))


## Lit from the call until the elevator is there.
func light(on: bool) -> void:
	for arrow: MeshInstance3D in _arrows:
		arrow.material_override = Blocks.material(LIT if on else UNLIT)
