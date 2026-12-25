extends Prop
## A table of folded sweaters. One that was shaken out is folded again after a
## minute or two out of sight.

const Stock := preload("res://game/props/mall/west15/stock.gd")
const TINTS: Array[String] = ["#d86c9c r0.95", "#1f8a86 r0.95", "#f0b040 r0.95", "#6a3a62 r0.95"]
const TOP := 0.79
const TIDY_AFTER := 90.0

## The loose ones on top, and which of them are a mess.
var messy: Array = [false, false]

var _things: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []
var _unseen := 0.0


func _ready() -> void:
	remember()
	for i: int in 2:
		var x := (i - 0.5) * 0.62
		_things.append(Stock.model("folded", self, Vector3(x, TOP, 0.0), 8.0 - i * 14.0))
		_things[i].material_override = Blocks.material(TINTS[i + (2 if position.z > 10.0 else 0)])
		_handles.append(handle("", Vector3(0.42, 0.14, 0.42), Vector3(x, TOP + 0.05, 0), _toggle.bind(i)))
	_show()


func capture() -> Variant:
	return messy


func restore(state: Variant) -> void:
	messy = state as Array
	_show()


func _toggle(_player: Player, i: int) -> void:
	messy[i] = not messy[i]
	sound("museum_cloth", _things[i].position, -8.0, randf_range(0.9, 1.1))
	_show()
	var thing := _things[i]
	thing.scale = Vector3(1.0, 1.5, 1.0)
	create_tween().tween_property(thing, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK)


func _show() -> void:
	for i: int in 2:
		_things[i].mesh = Stock.mesh("crumpled" if messy[i] else "folded")
		_handles[i].prompt = "Fold the sweater" if messy[i] else "Shake out the sweater"
	_unseen = 0.0
	set_process(messy.has(true))


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var at := global_position + Vector3.UP * TOP
	if at.distance_to(camera.global_position) < 2.0 or camera.is_position_in_frustum(at):
		_unseen = 0.0
		return
	_unseen += delta
	if _unseen > TIDY_AFTER:
		messy = [false, false]
		_show()
