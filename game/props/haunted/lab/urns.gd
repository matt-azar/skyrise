class_name HauntedLabUrns
extends HauntedProp
## Five urns on a shelf, none of them what you think. Lift a lid.

const GAP := 0.34
const INSIDE: Array[Array] = [
	["AUNT PRU", "Peppermints. Aunt Pru is well, and lives in Yonkers."], ["ASSORTED", "Buttons."], ["COL. BRAND", "Tea. It says so underneath: brand, Colonel's."],
	["DO NOT OPEN", "A note: I asked nicely."], ["SMALL CHANGE", "Forty cents. For the ferryman, or the streetcar."],
]

var _lids: Array[Node3D] = []
var _homes: Array[float] = []
var _busy: Array[bool] = [false, false, false, false, false]


func _ready() -> void:
	for i: int in INSIDE.size():
		var at := Vector3((i - 2) * GAP, 0, 0)
		var clay: String = ["haunted_silver", "#3a4a48 r0.25", "haunted_brass", "#1c1a1e r0.2", "#6a3a30 r0.35"][i]
		var tall := 1.0 + 0.13 * float(i % 3)
		var outline: Array[Vector2] = []
		for spot: Vector2 in [Vector2(0, 0), Vector2(0.055, 0), Vector2(0.057, 0.012), Vector2(0.03, 0.03), Vector2(0.034, 0.045), Vector2(0.075, 0.09), Vector2(0.09, 0.14), Vector2(0.08, 0.185), Vector2(0.052, 0.215), Vector2(0.06, 0.225), Vector2(0.05, 0.224), Vector2(0, 0.2)]:
			outline.append(spot * Vector2(1.0, tall))
		lathe(outline, at, clay)
		for side: float in [-1.0, 1.0]:
			tube([at + Vector3(side * 0.055, 0.21 * tall, 0), at + Vector3(side * 0.105, 0.2 * tall, 0), at + Vector3(side * 0.112, 0.16 * tall, 0), at + Vector3(side * 0.086, 0.13 * tall, 0)] as Array[Vector3], 0.006, clay)
		var lid := pivot(at + Vector3(0, 0.223 * tall, 0))
		lathe([Vector2(0.063, 0), Vector2(0.063, 0.008), Vector2(0.04, 0.026), Vector2(0.012, 0.036), Vector2(0.011, 0.046), Vector2(0.019, 0.058), Vector2(0.012, 0.074), Vector2(0, 0.078)], Vector3.ZERO, clay, lid)
		_lids.append(lid)
		_homes.append(lid.position.y)
		rounded(Vector3(0.1, 0.03, 0.003), 0.001, at + Vector3(0, 0.02, 0.075), "#e4d8b4 r0.9")
		words(String(INSIDE[i][0]), 0.0135, at + Vector3(0, 0.02, 0.078), Color("2a1c10"), "typed")
		handle("Lift the lid", Vector3(0.2, 0.34, 0.2), at + Vector3(0, 0.15, 0), _lift.bind(i))


func _lift(_by: Player, i: int) -> void:
	sound("hotel_china", _lids[i].position, -16.0, 0.8)
	Captions.say(self, String(INSIDE[i][1]))
	if _busy[i]:
		return
	_busy[i] = true
	var home := _homes[i]
	var up := create_tween()
	up.tween_property(_lids[i], ^"position:y", home + 0.09, 0.25).set_trans(Tween.TRANS_SINE)
	up.parallel().tween_property(_lids[i], ^"rotation:z", 0.4, 0.25)
	up.tween_interval(1.4)
	up.tween_property(_lids[i], ^"position:y", home, 0.25).set_trans(Tween.TRANS_SINE)
	up.parallel().tween_property(_lids[i], ^"rotation:z", 0.0, 0.25)
	up.tween_callback(func() -> void: _busy[i] = false)
