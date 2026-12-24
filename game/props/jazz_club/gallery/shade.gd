extends Prop
## Frosted glass over the lower part of a window, and a roller shade over all of it.

const WIDE := 1.74
const TOP := 3.27
const LOW := 0.4

var up := false

var _cloth: Node3D
var _pull: Interactable
var _ring: Node3D


func _ready() -> void:
	remember()
	_cloth = pivot(Vector3(0, TOP - 0.04, 0.075))
	box(Vector3(WIDE, 1.0, 0.006), Vector3(0, -0.5, 0), "#b9a67e r0.95", _cloth)
	_ring = pivot(Vector3(0, LOW, 0.08))
	rounded(Vector3(WIDE + 0.02, 0.03, 0.02), 0.006, Vector3.ZERO, "#5a3a22 r0.5", _ring)
	tube([Vector3(0, 0, 0.012), Vector3(0, -0.12, 0.014)], 0.0025, "#e6dabd r0.6", _ring)
	_pull = handle("", Vector3(0.7, 0.7, 0.1), Vector3(0, 1.35, 0.11), func(_by: Player) -> void:
		sound("jazz_gallery_shade", Vector3(0, 2.0, 0.1), -8.0, 1.0 if not up else 0.8)
		_put(not up))
	_put(false, true)


func capture() -> Variant:
	return up


func restore(state: Variant) -> void:
	_put(bool(state), true)


func _put(now: bool, instant := false) -> void:
	up = now
	_pull.prompt = "Pull down the shade" if now else "Raise the shade"
	var long := 0.12 if now else TOP - LOW
	if instant:
		_reach(long)
		return
	create_tween().tween_method(_reach, _cloth.scale.y, long, 0.35 if now else 0.9).set_trans(Tween.TRANS_CUBIC)


func _reach(long: float) -> void:
	_cloth.scale.y = long
	_ring.position.y = TOP - 0.04 - long
