extends Prop
## Three steel rings on a stand that go through each other when asked.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const APART: Array[Vector3] = [Vector3(-0.27, 0.42, 0.02), Vector3(0, 0.42, 0.02), Vector3(0.27, 0.42, 0.02)]
const CHAIN: Array[Vector3] = [Vector3(0, 0.42, 0.02), Vector3(0, 0.24, 0.02), Vector3(0, 0.06, 0.02)]

var linked := false

var _rings: Array[Node3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	add_to_group(Kit.WAND)
	set_meta(&"middle", Vector3(0, 0.4, 0))
	var loop_path: Array[Vector3] = []
	for i: int in 33:
		loop_path.append(Vector3(sin(TAU * i / 32.0), cos(TAU * i / 32.0), 0) * 0.105)
	for i: int in 3:
		var ring := pivot(APART[i])
		tube(loop_path, 0.0055, "chrome", ring)
		_rings.append(ring)
	_handle = handle("", Vector3(0.8, 0.62, 0.16), Vector3(0, 0.32, 0), func(_player: Player) -> void: _link(not linked))
	_link(false, true)


func capture() -> Variant:
	return linked


func restore(state: Variant) -> void:
	_link(bool(state), true)


func waved(_player: Player) -> void:
	_link(not linked)


func _link(now: bool, instant := false) -> void:
	linked = now
	_handle.prompt = "Unlink the rings" if now else "Link the rings"
	for i: int in 3:
		var at := CHAIN[i] if now else APART[i]
		var turn := PI / 2.0 if now and i == 1 else 0.0
		if instant:
			_rings[i].position = at
			_rings[i].rotation.y = turn
			continue
		var tween := create_tween()
		tween.tween_property(_rings[i], "position", (at + _rings[i].position) / 2.0 + Vector3(0, 0.06, 0.1), 0.16).set_trans(Tween.TRANS_SINE)
		tween.tween_property(_rings[i], "position", at, 0.16).set_trans(Tween.TRANS_SINE)
		for swing: int in 5:
			tween.tween_property(_rings[i], "rotation:x", (0.22 - swing * 0.05) * (1.0 if swing % 2 == 0 else -1.0), 0.13)
		tween.tween_property(_rings[i], "rotation:x", 0.0, 0.1)
		create_tween().tween_property(_rings[i], "rotation:y", turn + TAU, 0.34).from(_rings[i].rotation.y)
	if not instant:
		sound("mall_magic_rings", Vector3(0, 0.3, 0), -10.0, 1.0 if now else 1.15)
