extends Prop
## A sailor's open chest: the lid lifts, and what he kept is inside.

const HIGH := 0.40
const OPENED := 1.6 # Just past upright, so that the lid clears the wall behind it.

@export var line := "Two shirts, a book, a bottle, and a whale cut into the lid."

var is_open := false

var _lid: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, HIGH, -0.24))
	part(HotelParts.shared("moby_inn_lid", func() -> Array:
		return [_dome(0.98, 0.0, 0.0, "#5a4028 r0.7"), _dome(0.05, -0.34, 0.006, MobyInnParts.IRON), _dome(0.05, 0.34, 0.006, MobyInnParts.IRON)]), Vector3.ZERO, _lid)
	# Rope beckets at the ends, and the lock
	part(HotelParts.shared("moby_inn_beckets", func() -> Array:
		var made: Array = [HotelParts.box(0.09, 0.1, 0.014, 0, 0.27, 0.247, MobyInnParts.IRON, 0.006), HotelParts.box(0.012, 0.035, 0.006, 0, 0.29, 0.256, "#0c0a08 r1")]
		for end: float in [-1.0, 1.0]:
			made.append(HotelParts.tube([Vector3(end * 0.46, 0.31, -0.085), Vector3(end * 0.525, 0.22, -0.05), Vector3(end * 0.525, 0.22, 0.05), Vector3(end * 0.46, 0.31, 0.085)], 0.013, "#9a8458 r0.9"))
			made.append(HotelParts.box(0.02, 0.07, 0.22, end * 0.466, 0.28, 0, "#4b3420 r0.75", 0.005))
		return made), Vector3.ZERO)
	MobyInnParts.panel(self, Vector2(0.42, 0.21), Vector3(0, -0.004, 0.25), MobyInnParts.engraved(2), _lid).rotation.x = PI / 2.0
	_handle = handle("", Vector3(1.0, 0.16, 0.54), Vector3(0, 0.36, 0.02), func(_player: Player) -> void:
		_swing(not is_open)
		sound("moby_inn_creak_1" if is_open else "moby_inn_log", Vector3(0, HIGH, 0), -10.0)
		if is_open:
			Captions.say(self, line))
	_swing(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the chest" if now else "Open the chest"
	var turn := -OPENED if now else 0.0
	if instant:
		_lid.rotation.x = turn
	else:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_lid, "rotation:x", turn, 0.8)


## A lid that rises to a low crown. It lies from its hinge toward +Z, its underside at 0.
static func _dome(long: float, x: float, proud: float, material: String) -> Array:
	var side := PackedVector2Array([Vector2(-proud, -proud), Vector2(0.52 + proud, -proud), Vector2(0.52 + proud, 0.035 + proud), Vector2(0.47, 0.062 + proud),
		Vector2(0.36, 0.082 + proud), Vector2(0.26, 0.088 + proud), Vector2(0.16, 0.082 + proud), Vector2(0.05, 0.062 + proud), Vector2(-proud, 0.035 + proud)])
	return [Shapes.prism(side, long, Blocks.material(material)), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(x, 0.0, 0.0))]
