class_name LullFrontCalendar
extends Prop
## A tear-off calendar. It is Tuesday. Under it is another one.
## The origin is its middle, on the wall, and it faces +Z.

const SAID: Array[String] = ["Tuesday. And under it, Tuesday.", "Tuesday again.", "This one is a little thicker. No: Tuesday.", "Whoever printed these was very sure."]

var torn := 0

var _leaf: Node3D
var _busy := false


func _ready() -> void:
	remember()
	box(Vector3(0.24, 0.36, 0.01), Vector3(0, 0, 0.005), LullFront.NAVY)
	words("A. LULL & CO.", 0.022, Vector3(0, 0.15, 0.011), Color("d8b98a"), "deco")
	words("DRY GOODS & NOTIONS", 0.011, Vector3(0, 0.128, 0.011), Color("d8b98a"), "deco")
	box(Vector3(0.19, 0.26, 0.02), Vector3(0, -0.035, 0.016), "#e8dfc6 r0.9")
	_page(self, 0.0268)
	_leaf = pivot(Vector3(0, 0.095, 0.0285))
	box(Vector3(0.19, 0.26, 0.0006), Vector3(0, -0.13, 0), "#ece4cd r0.9", _leaf)
	_page(_leaf, 0.0008, -0.095)
	handle("Tear off a page", Vector3(0.24, 0.36, 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void: _tear())


func _page(root: Node3D, z: float, down := 0.0) -> void:
	words("OCTOBER 1947", 0.018, Vector3(0, 0.07 + down, z), LullFront.INK, "sign", root)
	words("14", 0.13, Vector3(0, -0.02 + down, z), Color("a8483a"), "serif_bold", root)
	words("TUESDAY", 0.03, Vector3(0, -0.125 + down, z), LullFront.INK, "sign", root)


func _tear() -> void:
	if _busy:
		return
	_busy = true
	torn += 1
	sound("jazz_front_paper", Vector3.ZERO, -8.0, 1.5)
	Captions.say(self, SAID[(torn - 1) % SAID.size()])
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_leaf, "rotation:x", -1.1, 0.3)
	tween.tween_property(_leaf, "position", Vector3(0.1, -1.2, 0.35), 0.8)
	tween.parallel().tween_property(_leaf, "rotation", Vector3(-1.6, 0.8, 0.3), 0.8)
	tween.tween_callback(func() -> void:
		_leaf.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.095, 0.0285))
		_busy = false)


func capture() -> int:
	return torn


func restore(state: Variant) -> void:
	torn = int(state)
