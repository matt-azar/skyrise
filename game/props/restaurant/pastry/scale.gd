extends Prop
## A balance with brass weights. Flour goes on one side by the scoop, and weights on the other.

const GRAMS: Array[int] = [125, 250, 500]
const SCOOP := 125
const MOST := 7
const ARM := 0.17
const PIVOT_AT := Vector3(0, 0.3, 0)

var scoops := 0
var on_pan: Array[bool] = [false, false, false]

var _beam: Node3D
var _pans: Array[Node3D] = []
var _flour: MeshInstance3D
var _weights: Array[Node3D] = []
var _weight_handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	const BRASS := "#b8924a r0.3 m0.85"
	rounded(Vector3(0.3, 0.03, 0.16), 0.01, Vector3(0, 0.015, 0), "#6b3a22 r0.4")
	lathe([Vector2(0, 0), Vector2(0.035, 0), Vector2(0.02, 0.02), Vector2(0.01, 0.06), Vector2(0.014, 0.15), Vector2(0.007, 0.26), Vector2(0.016, 0.275), Vector2(0, 0.29)], Vector3(0, 0.03, 0), BRASS)
	_beam = pivot(PIVOT_AT)
	tube([Vector3(-ARM, 0, 0), Vector3(-0.09, 0.018, 0), Vector3(0, 0.008, 0), Vector3(0.09, 0.018, 0), Vector3(ARM, 0, 0)], 0.006, BRASS, _beam)
	box(Vector3(0.003, 0.1, 0.003), Vector3(0, -0.05, 0.012), "#1d1a18 r0.6", _beam)
	for side: float in [-1.0, 1.0]:
		var pan := pivot(PIVOT_AT + Vector3(side * ARM, 0, 0))
		lathe([Vector2(0, 0), Vector2(0.04, 0.002), Vector2(0.066, 0.016), Vector2(0.068, 0.018), Vector2(0.04, 0.006), Vector2(0, 0.004)], Vector3(0, -0.2, 0), BRASS, pan)
		for i: int in 3:
			var way := TAU * i / 3.0
			tube([Vector3.ZERO, Vector3(cos(way) * 0.066, -0.183, sin(way) * 0.066)], 0.0012, BRASS, pan)
		_pans.append(pan)
	_flour = part(Shapes.sphere(Vector3(0.1, 0.07, 0.1), Blocks.material("#f6f1e6 r0.95"), 16), Vector3(0, -0.19, 0), _pans[0])
	for i: int in 3:
		var size := 0.013 + 0.0045 * i
		var weight := pivot(_home(i))
		lathe([Vector2(0, 0), Vector2(size, 0), Vector2(size, size * 1.9), Vector2(size * 0.4, size * 2.2), Vector2(size * 0.6, size * 2.8), Vector2(0, size * 3.0)], Vector3.ZERO, BRASS, weight)
		_weights.append(weight)
		_weight_handles.append(handle("", Vector3(0.055, 0.075, 0.07), Vector3(0, 0.03, 0), func(_player: Player) -> void:
			on_pan[i] = not on_pan[i]
			sound("hotel_clink", PIVOT_AT, -14.0, 0.8 - 0.1 * i)
			_show(), weight))
	handle("Add a scoop of flour", Vector3(0.15, 0.2, 0.15), PIVOT_AT + Vector3(-ARM, -0.13, 0), func(_player: Player) -> void:
		scoops = scoops + 1 if scoops < MOST else 0
		sound("restaurant_pastry_sift", PIVOT_AT, -16.0, 1.3)
		if scoops == 0:
			Captions.say(self, "Back in the sack.")
		_show())
	Blocks.light_from_probes(self)
	_show(true)


func _home(i: int) -> Vector3:
	return Vector3(-0.06 + 0.07 * i, 0.0, 0.13)


func capture() -> Variant:
	return {"scoops": scoops, "weights": on_pan}


func restore(state: Variant) -> void:
	var was := state as Dictionary
	scoops = clampi(int(was.get("scoops", 0)), 0, MOST)
	var weights: Array = was.get("weights", [])
	for i: int in 3:
		on_pan[i] = bool(weights[i]) if i < weights.size() else false
	_show(true)


func difference() -> int:
	var total := 0
	for i: int in 3:
		if on_pan[i]:
			total += GRAMS[i]
	return total - scoops * SCOOP


func _show(at_once := false) -> void:
	for i: int in 3:
		var weight := _weights[i]
		var parent: Node3D = _pans[1] if on_pan[i] else self
		if weight.get_parent() != parent:
			weight.get_parent().remove_child(weight)
			parent.add_child(weight)
		weight.position = Vector3(-0.028 + 0.028 * i, -0.196, 0.018 * (i % 2)) if on_pan[i] else _home(i)
		_weight_handles[i].prompt = ("Take off %d grams" if on_pan[i] else "Put on %d grams") % GRAMS[i]
	_flour.visible = scoops > 0
	_flour.scale = Vector3.ONE * (0.45 + 0.1 * scoops)
	var tilt := -clampf(difference() / 900.0, -1.0, 1.0) * 0.45 - signf(difference()) * 0.05
	if at_once:
		_tip(tilt)
		return
	var swing := create_tween()
	swing.tween_method(_tip, _beam.rotation.z, tilt, 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if difference() == 0 and scoops > 0:
		swing.tween_callback(func() -> void:
			sound("order_bell", PIVOT_AT, -18.0, 1.4)
			Captions.say(self, "%d grams. Not a grain more." % (scoops * SCOOP)))


func _tip(turn: float) -> void:
	_beam.rotation.z = turn
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		_pans[i].position = PIVOT_AT + Vector3(cos(turn) * ARM * side, sin(turn) * ARM * side, 0)
