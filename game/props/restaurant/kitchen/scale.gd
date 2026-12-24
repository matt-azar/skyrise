extends Prop
## A brass balance: weights on the left, lemons on the right.

const MOST := 3

var weights := 1
var lemons := 0

var _beam: Node3D
var _pans: Array[Node3D] = []
var _things: Array[Array] = [[], []]


func _ready() -> void:
	remember()
	part(RestKitchen.join([[RestKitchen.block(Vector3(0.36, 0.035, 0.15), "#7a4a28 r0.5", 0.01), Vector3(0, 0.0175, 0)], [RestKitchen.turned([0, 0.035, 0.04, 0.035, 0.018, 0.06, 0.011, 0.12, 0.014, 0.26, 0.02, 0.27, 0.01, 0.3, 0, 0.31], RestKitchen.BRASS), Vector3.ZERO]]), Vector3.ZERO)
	_beam = pivot(Vector3(0, 0.275, 0))
	part(RestKitchen.join([[RestKitchen.bar([Vector3(-0.19, 0.0, 0), Vector3(-0.1, 0.016, 0), Vector3(0, 0.02, 0), Vector3(0.1, 0.016, 0), Vector3(0.19, 0.0, 0)], 0.007, RestKitchen.BRASS), Vector3.ZERO], [RestKitchen.bar([Vector3(0, 0.02, 0.012), Vector3(0, -0.1, 0.014)], 0.002, RestKitchen.IRON), Vector3.ZERO]]), Vector3.ZERO, _beam)
	for i: int in 2:
		var pan := pivot(Vector3.ZERO)
		_pans.append(pan)
		var parts: Array = [[RestKitchen.turned([0, -0.17, 0.04, -0.167, 0.075, -0.15, 0.072, -0.149, 0.038, -0.163, 0, -0.166], RestKitchen.BRASS), Vector3.ZERO]]
		for k: int in 3:
			parts.append([RestKitchen.bar([Vector3.ZERO, Vector3(cos(k * TAU / 3.0) * 0.073, -0.15, sin(k * TAU / 3.0) * 0.073)], 0.0013, RestKitchen.BRASS, 4), Vector3.ZERO])
		part(RestKitchen.join(parts), Vector3.ZERO, pan)
		for k: int in MOST:
			var at := Vector3(cos(k * TAU / 3.0 + 0.5) * 0.034, -0.165, sin(k * TAU / 3.0 + 0.5) * 0.034)
			_things[i].append(part(RestKitchen.turned([0, 0, 0.018, 0, 0.018, 0.026, 0.007, 0.03, 0.009, 0.04, 0, 0.042], RestKitchen.IRON, 14) if i == 0 else RestKitchen.orb(Vector3(0.062, 0.05, 0.05), "#e9cb35 r0.45", 12), at if i == 0 else at + Vector3(0, 0.028, 0), pan))
	handle("Put on a weight", Vector3(0.17, 0.3, 0.2), Vector3(-0.19, 0.19, 0), func(_player: Player) -> void:
		weights = (weights + 1) % (MOST + 1)
		_set_down())
	handle("Put on a lemon", Vector3(0.17, 0.3, 0.2), Vector3(0.19, 0.19, 0), func(_player: Player) -> void:
		lemons = (lemons + 1) % (MOST + 1)
		_set_down())
	Blocks.light_from_probes(self)
	_tip(_angle())
	_show()


func capture() -> Variant:
	return {"weights": weights, "lemons": lemons}


func restore(state: Variant) -> void:
	weights = int((state as Dictionary).get("weights", 1))
	lemons = int((state as Dictionary).get("lemons", 0))
	_show()
	_tip(_angle())


func _angle() -> float:
	return clampf((weights - lemons) * 0.13, -0.3, 0.3)


func _set_down() -> void:
	sound("hotel_clink", Vector3(0, 0.15, 0), -14.0, 0.7)
	_show()
	var from := _beam.rotation.z
	create_tween().tween_method(_tip, from, _angle(), 1.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if weights == lemons and weights > 0:
		Captions.say(self, "It balances. Somebody nods, somewhere.")


func _show() -> void:
	for k: int in MOST:
		(_things[0][k] as Node3D).visible = k < weights
		(_things[1][k] as Node3D).visible = k < lemons


func _tip(angle: float) -> void:
	_beam.rotation.z = angle
	for i: int in 2: # The pans hang straight whatever the beam does.
		_pans[i].position = _beam.position + Vector3(-0.19 if i == 0 else 0.19, 0, 0).rotated(Vector3.BACK, angle)
