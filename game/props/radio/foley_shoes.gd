extends RadioFoley
## One good pair of shoes and three kinds of ground.

const GROUNDS: Array[String] = ["wood", "gravel", "metal"]
const STEP := 0.4
const TOP := 0.5

var ground := 0

var _shoes: Array[Node3D] = []


func effects() -> PackedStringArray:
	return ["shoes:wood", "shoes:gravel", "shoes:metal"]


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var shoe := pivot(Vector3(_middle(0) + side * 0.062, TOP, 0.0))
		TintedModel.add(shoe, "costume_oxford", "#5a2f1a r0.32", Transform3D(Basis.from_scale(Vector3(-side, 1, 1)), Vector3.ZERO))
		_shoes.append(shoe)
	for spare: Array in [[Vector3(-0.3, 0.13, 0), 0.0], [Vector3(-0.18, 0.13, 0.01), 0.14]]: # On the shelf below.
		TintedModel.add(self, "costume_oxford", "#24211e r0.25", Transform3D(Basis(Vector3.UP, spare[1]), spare[0]))
	for spare: Array in [[Vector3(0.22, 0.13, 0), 0.05], [Vector3(0.33, 0.13, 0.02), -0.21]]:
		TintedModel.add(self, "costume_pump_shoe", "#d8d0c0 r0.4", Transform3D(Basis(Vector3.UP, spare[1]), spare[0]))
	for i: int in GROUNDS.size():
		var effect := "shoes:" + GROUNDS[i]
		handle("Walk on " + GROUNDS[i], Vector3(0.36, 0.2, 0.5), Vector3(_middle(i), TOP + 0.06, 0), func(_player: Player) -> void:
			try_out(effect))
	add_card(Vector3(0, TOP - 0.02, 0.29))


func perform(effect: String) -> void:
	super(effect)
	ground = GROUNDS.find(effect.get_slice(":", 1))
	for i: int in 2:
		var shoe := _shoes[i]
		var x := _middle(ground) + (i * 2 - 1) * 0.062
		var tween := create_tween()
		tween.tween_property(shoe, "position", Vector3(x, TOP + 0.09, 0), 0.12)
		tween.tween_property(shoe, "position:y", TOP, 0.06)
	for step: int in 5:
		_take_step(_shoes[step % 2], 0.2 + step * STEP)


func _take_step(shoe: Node3D, at: float) -> void:
	var recording := "radio_step_" + GROUNDS[ground]
	var tween := create_tween()
	tween.tween_interval(at)
	tween.tween_property(shoe, "position:y", TOP + 0.075, 0.13).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(shoe, "rotation:x", -0.35, 0.13)
	tween.tween_property(shoe, "position:y", TOP + 0.012, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: sound(recording, shoe.position, 1.0, randf_range(0.93, 1.07)))
	tween.tween_property(shoe, "rotation:x", 0.0, 0.05)
	tween.parallel().tween_property(shoe, "position:y", TOP, 0.05)


static func _middle(which: int) -> float:
	return (which - 1) * 0.4

