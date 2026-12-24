extends Prop
## A counter scale. The needle swings to the weight of whatever lies on the pan,
## and the lower dial gives the postage.

const MOST := 40.0

var _needle: Node3D
var _spot: FreightSpot
var _text: Label3D
var _tween: Tween


func _ready() -> void:
	remember()
	_spot = FreightSpot.add(self, Vector3(0, 0.17, 0.06), Vector3(0.42, 0.34, 0.36), "Weigh %s")
	_spot.changed.connect(_weigh)
	var face := pivot(Vector3(0, 0.44, -0.16))
	for i: int in 9:
		var angle := lerpf(2.2, -2.2, i / 8.0)
		words(str(i * 5), 0.018, Vector3(-sin(angle) * 0.088, cos(angle) * 0.088, 0.036), Color("2a2622"), "sign", face)
	words("POUNDS", 0.012, Vector3(0, 0.035, 0.036), Color("7a2a22"), "sign", face)
	_text = words("$0.00", 0.026, Vector3(0, -0.05, 0.036), Color("7a2a22"), "typed", face)
	_needle = pivot(Vector3(0, 0, 0.039), face)
	box(Vector3(0.005, 0.085, 0.002), Vector3(0, 0.03, 0), "#8f2f22 r0.4", _needle)
	cylinder(0.009, 0.006, Vector3.ZERO, "#2a2622 r0.4", _needle).rotation.x = PI / 2.0
	_needle.rotation.z = 2.2


func capture() -> Variant:
	return _spot.capture()


func restore(state: Variant) -> void:
	_spot.restore(state)


static func rate(pounds: float) -> float:
	return ceilf(pounds) * 0.05 + 0.1


func _weigh() -> void:
	var pounds := FreightGoods.pounds(_spot.item) if _spot.item != null else 0.0
	_text.text = "$%.2f" % (rate(pounds) if pounds > 0.0 else 0.0)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_needle, "rotation:z", lerpf(2.2, -2.2, clampf(pounds / MOST, 0.0, 1.0)), 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if is_node_ready() and _spot.item != null:
		sound("freight_scale", Vector3(0, 0.3, 0), -10.0)
