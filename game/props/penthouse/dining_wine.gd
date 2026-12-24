extends PenthouseKitchenProp
## A decanter on a tray, with glasses to fill from it.

const FULL := 0.12

var left := 1.0

var _wine: MeshInstance3D
var _decanter: Node3D
var _handle: Interactable
var _busy := false


func _ready() -> void:
	remember()
	show_mesh(PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.52, 0.012, 0.3), 0.005, "marble_black"), Vector3(0, 0.006, 0)],
		[PenthouseLarder.bent([Vector3(-0.25, 0.012, -0.09), Vector3(-0.29, 0.04, -0.06), Vector3(-0.29, 0.04, 0.06), Vector3(-0.25, 0.012, 0.09)], 0.006, "pent_brass"), Vector3.ZERO],
		[PenthouseLarder.bent([Vector3(0.25, 0.012, -0.09), Vector3(0.29, 0.04, -0.06), Vector3(0.29, 0.04, 0.06), Vector3(0.25, 0.012, 0.09)], 0.006, "pent_brass"), Vector3.ZERO]]))
	_decanter = pivot(Vector3(-0.13, 0.013, 0))
	_wine = show_mesh(PenthouseLarder.cached("decanted", func() -> Mesh:
		return PenthouseLarder.turned([Vector2(0, 0), Vector2(0.066, 0), Vector2(0.07, 0.25), Vector2(0.062, 0.75), Vector2(0.044, 1.0), Vector2(0, 1.0)], "#38060e r0.05", 24)), Vector3(0, 0.008, 0), _decanter)
	show_mesh(PenthouseLarder.cached("decanter", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0.07, 0), Vector2(0.076, 0.006), Vector2(0.076, 0.045), Vector2(0.07, 0.05), Vector2(0.068, 0.09), Vector2(0.06, 0.095), Vector2(0.052, 0.13), Vector2(0.024, 0.165), Vector2(0.02, 0.23), Vector2(0.032, 0.25)], "#dfeae6 r0.03 a0.12", 12), Vector3.ZERO],
		[PenthouseLarder.disc(0.022, 0.012, "pent_brass"), Vector3(0, 0.2, 0)],
		[Shapes.prism(PenthouseTable.fan(0.05, 170.0, 10), 0.014, Blocks.material("#dfeae6 r0.03 a0.5")), Vector3(0, 0.252, 0)], [PenthouseLarder.disc(0.018, 0.02, "#dfeae6 r0.03 a0.5"), Vector3(0, 0.245, 0)]])), Vector3.ZERO, _decanter)
	_handle = handle("Pour a glass", Vector3(0.18, 0.32, 0.18), Vector3(-0.13, 0.16, 0), _pour)
	for i: int in 4:
		_add_glass(i)
	keep_fresh()
	mind_visits()
	_show()


func capture() -> Variant:
	return left


func restore(state: Variant) -> void:
	left = float(state)
	_show()


func _add_glass(index: int) -> void:
	PenthouseLarder.offer(self, PenthouseLarder.glass(), Vector3(0.05 + (index % 2) * 0.1, 0.012, 0.06 - (index / 2) * 0.12), self, 0.0, _add_later.bind(index))


## Another glass is there the next time.
func _add_later(index: int) -> void:
	set_meta(StringName("glass%d" % index), true)


func _left_alone() -> void:
	left = 1.0
	for i: int in 4:
		if has_meta(StringName("glass%d" % i)):
			remove_meta(StringName("glass%d" % i))
			_add_glass(i)
	_show()


func _refresh() -> void:
	var held := Hands.carried(self)
	_handle.enabled = not _busy
	if left < 0.1:
		_handle.prompt = "Look at the decanter"
	elif PenthouseLarder.can_fill(held):
		_handle.prompt = "Fill your " + String(held.data.holds)
	else:
		_handle.prompt = "Pour a glass of wine"


func _pour(player: Player) -> void:
	if left < 0.1:
		Captions.say(self, "Empty. Leave some for Ivy next time.")
		return
	var hands := Hands.of(player)
	var held := hands.item
	if not PenthouseLarder.can_fill(held):
		held = PenthouseLarder.glass()
		hands.take(held)
	_busy = true
	sound("penthouse_kitchen_pour", _decanter.position, -8.0, 0.9)
	var tip := create_tween()
	tip.tween_property(_decanter, "rotation:z", -0.5, 0.3).set_trans(Tween.TRANS_SINE)
	tip.parallel().tween_property(_decanter, "position:y", 0.1, 0.3)
	tip.tween_interval(0.9)
	tip.tween_property(_decanter, "rotation:z", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	tip.parallel().tween_property(_decanter, "position:y", 0.013, 0.3)
	left = maxf(left - 0.2, 0.0)
	await tip.finished
	if not is_inside_tree():
		return
	_busy = false
	PenthouseLarder.pour(held, "wine", 0.8)
	hands.describe()
	_show()


func _show() -> void:
	_wine.visible = left > 0.05
	_wine.scale.y = maxf(FULL * left, 0.001)
	_refresh()
