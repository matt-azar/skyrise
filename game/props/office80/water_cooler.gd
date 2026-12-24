extends Prop
## A bottle, two taps and a sleeve of paper cones. The bottle glugs.

const SPOUT := 0.925
const TRAY_TOP := 0.79
const BOTTLE := 1.075 # Where the water starts.
const TALL := 0.3
const SLEEVE := Vector3(0.195, 0.86, 0.06)
const CUP_WATER := 0.045

var amount := 0.82

var _water: MeshInstance3D
var _bubbles: Array[MeshInstance3D] = []
var _levers: Array[Node3D] = []
var _taps: Array[Interactable] = []
var _stream: MeshInstance3D
var _busy := false
var _quiet := 25.0


func _ready() -> void:
	remember()
	var body := Shapes.lathe(PackedVector2Array([Vector2(0, 0.0), Vector2(0.128, 0.0), Vector2(0.128, 0.99), Vector2(0, 1.0)]), Blocks.material("#7fb4d4 r0.05 a0.45"))
	_water = part(body, Vector3(0, BOTTLE, 0))
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass := part(Shapes.lathe(PackedVector2Array([Vector2(0.03, -0.075), Vector2(0.03, -0.045), Vector2(0.06, -0.02), Vector2(0.122, 0.0), Vector2(0.134, 0.02), Vector2(0.134, 0.1),
		Vector2(0.129, 0.108), Vector2(0.134, 0.116), Vector2(0.134, 0.21), Vector2(0.129, 0.218), Vector2(0.134, 0.226), Vector2(0.134, 0.3), Vector2(0.118, 0.325), Vector2(0, 0.33)]), Blocks.material("#a8d4ea r0.03 a0.3"), 32), Vector3(0, BOTTLE, 0))
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 7:
		var bubble := part(Shapes.sphere(Vector3(1.2, 0.8, 1.2) * (0.012 + 0.006 * (i % 3)), Blocks.material("#e4f4fc r0.1 g0.25"), 10), Vector3.ZERO)
		bubble.hide()
		_bubbles.append(bubble)
	for side: int in 2: # Cold on the left, hot on the right.
		var x := -0.06 if side == 0 else 0.06
		var lever := pivot(Vector3(x, SPOUT + 0.045, 0.19))
		part(Blocks.rounded_mesh(Vector3(0.03, 0.05, 0.014), 0.005, "#2060b0 r0.35" if side == 0 else "#c02818 r0.35"), Vector3(0, 0.012, 0.012), lever)
		_levers.append(lever)
		_taps.append(handle("", Vector3(0.1, 0.18, 0.09), Vector3(x, SPOUT - 0.02, 0.21), _run.bind(side == 1)))
	_stream = cylinder(0.0035, 1.0, Vector3.ZERO, "#d8ecf4 r0.05 a0.6")
	_stream.hide()
	var stack: Array = []
	for i: int in 9:
		stack.append([Office80Cup.cone_mesh(), Office80Breaks.at(0, -0.055 + i * 0.012, 0)])
	part(Office80Breaks.join(stack), SLEEVE)
	handle("Take a paper cup", Vector3(0.1, 0.34, 0.12), SLEEVE + Vector3(0.01, 0.06, 0), func(player: Player) -> void:
		sound("page", SLEEVE, -12.0, 1.5)
		Hands.of(player).take(Office80Cup.cone()))
	loop("loop_freezer", Vector3(0, 0.3, 0), -30.0, 5.0).autoplay = true
	_show()


func capture() -> Variant:
	return amount


func restore(state: Variant) -> void:
	amount = float(state)
	if amount < 0.25: # Somebody changed the bottle.
		amount = 0.95
	_show()


func _show() -> void:
	_water.scale.y = maxf(amount * TALL, 0.004)


func _process(delta: float) -> void:
	var held := Hands.carried(self)
	for i: int in 2:
		var kind := "cold" if i == 0 else "hot"
		_taps[i].prompt = "Fill with %s water" % kind if held != null and held.data.has("water") else "Press the %s tap" % kind
	_quiet -= delta
	if _quiet <= 0.0: # It does this by itself, always when it is quiet.
		_quiet = randf_range(35.0, 90.0)
		glug(1)


func glug(count: int) -> void:
	sound("office80_glug", Vector3(0, BOTTLE + 0.1, 0), -6.0 if count > 1 else -13.0, randf_range(0.88, 1.1))
	var top := BOTTLE + amount * TALL
	for i: int in mini(count * 3 + 1, _bubbles.size()):
		var bubble := _bubbles[i]
		var spot := Vector3(sin(i * 2.4) * 0.03, BOTTLE - 0.04, cos(i * 2.4) * 0.03)
		var rise := create_tween()
		rise.tween_interval(0.1 + i * 0.16)
		rise.tween_callback(func() -> void:
			bubble.position = spot
			bubble.show())
		rise.tween_property(bubble, "position", Vector3(spot.x * 2.6, top - 0.008, spot.z * 2.6), 0.55 + amount * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		rise.tween_callback(bubble.hide)


func _run(player: Player, hot: bool) -> void:
	if _busy:
		return
	_busy = true
	var side := 1 if hot else 0
	var held := Hands.of(player).item
	var cup := held as Office80Cup
	var fills := held != null and held.data.has("water")
	var lever := _levers[side]
	if cup != null and cup.level > 0.05 and cup.drink not in ["water", "hot water"]:
		Captions.say(self, "There is still coffee in it.")
		_busy = false
		return
	var home := Transform3D.IDENTITY
	var x := lever.position.x
	if fills:
		home = await Office80Breaks.reach(player, global_transform * Transform3D(Basis.IDENTITY, Vector3(x, TRAY_TOP + 0.015, 0.205)))
	create_tween().tween_property(lever, "rotation:x", 0.55, 0.12)
	sound("office80_pour", Vector3(x, 0.85, 0.2), -9.0, 1.15)
	var low := TRAY_TOP + (0.05 if fills else 0.0)
	_stream.position = Vector3(x, (SPOUT + low) / 2.0, 0.205)
	_stream.scale = Vector3(1, SPOUT - low, 1)
	_stream.show()
	var seconds := 1.4 if fills else 0.6
	if fills:
		var start: float = held.data["water"]
		var fill := create_tween()
		fill.tween_method(func(level: float) -> void:
			if cup != null:
				cup.fill("hot water" if hot else "water", level)
			else:
				held.data["water"] = level, start, 1.0, seconds)
	await get_tree().create_timer(seconds, false).timeout
	_stream.hide()
	create_tween().tween_property(lever, "rotation:x", 0.0, 0.1)
	amount = maxf(amount - (CUP_WATER if fills else 0.01), 0.0)
	_show()
	glug(2)
	if fills:
		held.data["filled"] = true
		await Office80Breaks.withdraw(player, home)
		Hands.of(player).describe()
	_busy = false
