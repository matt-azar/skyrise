class_name LullFrontRope
extends Prop
## A velvet rope between two brass posts, which can be unhooked. The posts are at x = ±0.55.

const HALF := 0.55
const HOOK := 0.9

var hooked := true

var _rope: MeshInstance3D
var _bar: StaticBody3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_rope = part(null, Vector3.ZERO)
	_bar = StaticBody3D.new()
	add_child(_bar)
	Blocks.add_shape(_bar, "Shape", Vector3(HALF * 2.0, 0.5, 0.05), Vector3(0, 0.68, 0))
	_handle = handle("", Vector3(HALF * 2.0, 0.4, 0.12), Vector3(0, 0.76, 0), func(_player: Player) -> void:
		sound("jazz_front_tag", Vector3(HALF, HOOK, 0), -9.0, 0.7)
		_show(not hooked))
	_show(true)


func _show(now: bool) -> void:
	hooked = now
	_handle.prompt = "Unhook the rope" if now else "Hook the rope"
	_bar.collision_layer = 1 if now else 0
	var path: Array[Vector3] = []
	for i: int in 13:
		var t := i / 12.0
		if now:
			path.append(Vector3(lerpf(-HALF + 0.04, HALF - 0.04, t), HOOK - 0.22 * (1.0 - pow(t * 2.0 - 1.0, 2.0)), 0))
		else: # Hanging from the one post, its end on the floor.
			path.append(Vector3(-HALF + 0.045 + 0.05 * sin(minf(t * 1.3, 1.0) * PI * 0.5) + maxf(t - 0.78, 0.0) * 1.1, maxf(HOOK - t * 1.12, 0.022), 0.03 * sin(t * 5.0)))
	_rope.mesh = Shapes.tube(PackedVector3Array(path), 0.02, Blocks.material("#1d2850 r0.9"), 8)


func capture() -> bool:
	return hooked


func restore(state: Variant) -> void:
	_show(bool(state))
