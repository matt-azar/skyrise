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
		_make_shoe(shoe, side)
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


## A brown brogue, a little worn. The toe points at +Z.
func _make_shoe(shoe: Node3D, side: float) -> void:
	const HIDE := "#5a2f1a r0.32"
	const SOLE := "#2a1a10 r0.7"
	var outline := PackedVector2Array()
	for i: int in 24:
		var turn := TAU * i / 24.0
		var along := cos(turn)
		var wide := lerpf(0.034, 0.045, smoothstep(-0.6, 0.5, along)) * (1.0 if along < 0.6 else 0.94)
		outline.append(Vector2(sin(turn) * wide + side * 0.004 * maxf(along, 0.0), along * 0.142))
	var sole := part(Shapes.prism(outline, 0.011, Blocks.material(SOLE)), Vector3(0, 0.022, 0), shoe)
	sole.rotation.x = PI / 2.0
	rounded(Vector3(0.062, 0.02, 0.062), 0.006, Vector3(0, 0.01, -0.105), SOLE, shoe)
	var shaft := PackedVector2Array([Vector2(0.038, 0), Vector2(0.0385, 0.03), Vector2(0.031, 0.066), Vector2(0.0275, 0.071), Vector2(0.0245, 0.066), Vector2(0.027, 0.02), Vector2(0, 0.018)])
	part(Shapes.lathe(shaft, Blocks.material(HIDE), 24, Vector2(1, 1.95)), Vector3(0, 0.026, -0.062), shoe)
	part(Shapes.sphere(Vector3(0.082, 0.09, 0.19), Blocks.material(HIDE)), Vector3(side * 0.002, 0.028, 0.044), shoe)
	part(Shapes.sphere(Vector3(0.076, 0.062, 0.08), Blocks.material("#4a2412 r0.28")), Vector3(side * 0.003, 0.032, 0.099), shoe)
	var tongue := rounded(Vector3(0.036, 0.008, 0.08), 0.003, Vector3(0, 0.083, 0.006), "#4a2412 r0.4", shoe)
	tongue.rotation.x = 0.42
	for i: int in 4:
		var lace := rounded(Vector3(0.04, 0.005, 0.005), 0.002, Vector3(0, 0.092 - i * 0.0075, -0.014 + i * 0.016), "#1a100a r0.9", shoe)
		lace.rotation.x = 0.42
	fuse(shoe)
