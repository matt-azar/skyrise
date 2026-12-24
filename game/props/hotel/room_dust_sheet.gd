class_name HotelDustSheet
extends Prop
## A sheet over furniture, to pull off. What is under it can be used after that.

## Three numbers, since floor data has no vectors.
@export var size: Array = [0.9, 0.95, 0.9]
@export var pulled := false
@export var cloth := "#c4bdac r1"
## Said once when it comes off, if anything.
@export var finding := ""
## Where the sheet lands.
@export var lands: Array = [0, 0, 0.9]

var _sheet: MeshInstance3D
var _heap: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	var big := Vector3(size[0], size[1], size[2])
	var down := Vector3(lands[0], lands[1], lands[2])
	remember()
	_sheet = part(HotelParts.shared("dust_sheet %s %s" % [big, cloth], func() -> Array: return [HotelParts.sheet(big, cloth)]), Vector3.ZERO)
	_heap = part(HotelParts.shared("dust_heap " + cloth, func() -> Array:
		return [HotelParts.sheet(Vector3(0.45, 0.1, 0.35), cloth), [Shapes.sphere(Vector3(0.6, 0.18, 0.42), Blocks.material(cloth)), Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.08, 0.04, 0.03))],
				[Shapes.sphere(Vector3(0.34, 0.2, 0.3), Blocks.material(cloth)), Transform3D(Basis(Vector3.UP, 1.1), Vector3(-0.12, 0.08, -0.05))]]), down)
	_handle = handle("Pull off the sheet", big + Vector3(0.1, 0.06, 0.1), Vector3(0, big.y / 2.0, 0), func(_player: Player) -> void:
		pulled = true
		HotelParts.allow(_handle, false)
		sound("hotel_sheets", Vector3(0, big.y, 0), -4.0, 0.8)
		var fall := create_tween().set_parallel()
		fall.tween_property(_sheet, "position", down, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(_sheet, "scale", Vector3(0.5, 0.12, 0.5), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.chain().tween_callback(_show)
		if not finding.is_empty():
			Captions.say(self, finding))
	_show()


func capture() -> Variant:
	return pulled


func restore(saved: Variant) -> void:
	pulled = bool(saved)
	_show()


func _show() -> void:
	_sheet.visible = not pulled
	_heap.visible = pulled
	HotelParts.allow(_handle, not pulled)
