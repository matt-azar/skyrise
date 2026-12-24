class_name RomeStreetFeast
extends Prop
## The poet's table: the end of a loaf and a bowl of water. In his dream it is another
## table, laid for Caesar, whose chair has only his mantle in it.

const GROUP := &"rome_street_feast"
const CUPS: Array[Vector3] = [Vector3(-0.55, 0.785, 0.16), Vector3(-0.18, 0.785, 0.2), Vector3(0.2, 0.785, 0.17), Vector3(0.56, 0.785, 0.14)]
const BRASS := "#b8923f r0.3 m0.85"
const WINE := "#4a0812 r0.1"

var _plain: Node3D
var _laid: Node3D
var _wine: Array[Node3D] = []
var _cups: Array[Node3D] = []
var _stain: MeshInstance3D
var _glow: OmniLight3D


func _ready() -> void:
	add_to_group(GROUP)
	_plain = pivot(Vector3.ZERO)
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0.006), Vector2(0.03, 0), Vector2(0.07, 0.04), Vector2(0.08, 0.06), Vector2(0.072, 0.06), Vector2(0.03, 0.012), Vector2(0, 0.012)], Vector3(-0.3, 0.76, 0.06), RomeStreetVessel.CLAY)
	made.cylinder(0.066, 0.002, Vector3(-0.3, 0.806, 0.06), "#6d7a80 r0.08")
	made.ball(Vector3(0.13, 0.07, 0.1), Vector3(0.12, 0.79, 0.1), "#8a5a30 r0.8")
	made.cylinder(0.045, 0.004, Vector3(0.185, 0.795, 0.1), "#d8c8a0 r0.9", Vector3(0, 0, 90))
	part(made.build(), Vector3.ZERO, _plain)


## Lays the table for the dream, or clears it away. It is only built when it is dreamt.
func dream(now: bool) -> void:
	_plain.visible = not now
	if _laid != null:
		_laid.queue_free()
		_laid = null
	if not now:
		return
	_laid = pivot(Vector3.ZERO)
	_wine.clear()
	_cups.clear()
	var linen := Blocks.material("#e6dcc4 r0.9")
	var over: Array[Vector3] = [Vector3(0, 0.776, 0.405), Vector3(0, 0.783, 0.38), Vector3(0, 0.784, 0.1), Vector3(0, 0.784, -0.2), Vector3(0, 0.783, -0.38), Vector3(0, 0.6, -0.41)]
	_laid.add_child(RomeStreet.cloth(over, Vector3.RIGHT, 1.66, linen, 0.0))
	var hem: Array[Vector3] = [Vector3(0, 0.778, 0.405), Vector3(0, 0.74, 0.412), Vector3(0, 0.6, 0.42), Vector3(0, 0.3, 0.43)]
	_laid.add_child(RomeStreet.cloth(hem, Vector3.RIGHT, 1.66, linen, 0.02, 5.0))
	# His chair, at the far side, with his mantle and his laurel.
	var chair := BowlingAssembly.new()
	chair.rounded(Vector3(0.66, 0.1, 0.5), 0.03, Vector3(0, 0.5, -0.72), BRASS)
	chair.rounded(Vector3(0.7, 1.05, 0.08), 0.03, Vector3(0, 1.02, -0.98), BRASS)
	for x: float in [-0.34, 0.34]:
		chair.ball(Vector3.ONE * 0.1, Vector3(x, 1.58, -0.98), BRASS)
		chair.rounded(Vector3(0.07, 0.07, 0.5), 0.02, Vector3(x, 0.78, -0.74), BRASS)
	# What there was to eat.
	for x: float in [-0.36, 0.38]:
		chair.lathe([Vector2(0, 0.02), Vector2(0.05, 0), Vector2(0.06, 0.03), Vector2(0.17, 0.05), Vector2(0.18, 0.062), Vector2(0, 0.05)], Vector3(x, 0.785, -0.08), BRASS, Vector3.ZERO, 26)
	for i: int in 34:
		var turn := i * 2.4
		var out := 0.105 * sqrt(i / 34.0)
		chair.ball(Vector3.ONE * 0.036, Vector3(-0.36 + cos(turn) * out, 0.865 + (0.105 - out) * 0.6, -0.08 + sin(turn) * out), ["#3a1838 r0.25", "#5a2440 r0.25"][i % 2], Vector3.ZERO, 8)
	for i: int in 9:
		var turn := i * 2.4
		chair.ball(Vector3(0.075, 0.07, 0.075), Vector3(0.38 + cos(turn) * 0.075 * float(i > 0), 0.87 + (0.05 if i < 3 else 0.0), -0.08 + sin(turn) * 0.075), ["#a83a24 r0.35", "#c9902e r0.4"][i % 2], Vector3.ZERO, 12)
	for i: int in 22: # Laurel, on the back of the chair.
		var turn := PI * (1.12 + 0.76 * 0.5) - TAU * 0.88 * i / 21.0
		chair.ball(Vector3(0.075, 0.026, 0.012), Vector3(cos(turn) * 0.15, 1.36 + sin(turn) * 0.15, -0.9), ["#5c7a3a r0.5", "#7d9248 r0.5"][i % 2], Vector3(0, 0, rad_to_deg(turn) + (62.0 if i % 2 == 0 else 118.0)), 8)
	part(chair.build(), Vector3.ZERO, _laid)
	var mantle: Array[Vector3] = [Vector3(0, 0.14, -0.4), Vector3(0, 0.35, -0.42), Vector3(0, 0.55, -0.46), Vector3(0, 0.59, -0.55), Vector3(0, 0.6, -0.75), Vector3(0, 0.66, -0.9), Vector3(0, 0.9, -0.925), Vector3(0, 1.15, -0.925)]
	mantle.reverse()
	_laid.add_child(RomeStreet.cloth(mantle, Vector3.RIGHT, 0.6, Blocks.material("rome_crimson"), 0.022, 3.5))
	for i: int in CUPS.size():
		var cup := pivot(CUPS[i], _laid)
		var goblet := BowlingAssembly.new()
		goblet.lathe([Vector2(0, 0.004), Vector2(0.036, 0), Vector2(0.034, 0.008), Vector2(0.008, 0.02), Vector2(0.007, 0.06), Vector2(0.014, 0.068), Vector2(0.036, 0.085), Vector2(0.043, 0.125), Vector2(0.041, 0.155), Vector2(0.038, 0.155), Vector2(0.036, 0.1), Vector2(0, 0.08)], Vector3.ZERO, BRASS, Vector3.ZERO, 22)
		part(goblet.build(), Vector3.ZERO, cup)
		var wine := cylinder(0.037, 0.002, Vector3(0, 0.09, 0), WINE, cup)
		wine.scale = Vector3(0.5, 1, 0.5)
		_wine.append(wine)
		_cups.append(cup)
	_stain = cylinder(0.5, 0.002, CUPS[1] + Vector3(0.1, 0.0005, -0.1), "#5a0a14 r0.35", _laid)
	_stain.scale = Vector3(0.01, 1, 0.01)
	for x: float in [-0.68, 0.02, 0.7]:
		var stick := BowlingAssembly.new()
		stick.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.012, 0.02), Vector2(0.01, 0.2), Vector2(0.03, 0.22), Vector2(0, 0.215)], Vector3(x, 0.785, -0.24), BRASS)
		stick.cylinder(0.011, 0.12, Vector3(x, 1.06, -0.24), "#e8d8a8 r0.5")
		part(stick.build(), Vector3.ZERO, _laid)
		RomeFlame.add(_laid, Vector3(x, 1.115, -0.24), 0.08)
	_glow = lamp(Vector3(0, 1.75, 0.35), Color("ffc070"), 1.5, 4.5, _laid)
	Blocks.light_from_probes(_laid)


## The cups fill by themselves. Then one falls over. `still` says if anyone is dreaming.
func serve(still: Callable) -> void:
	for i: int in CUPS.size():
		await get_tree().create_timer(1.15, false).timeout
		if not still.call() or _laid == null:
			return
		sound("rome_street_pour", CUPS[i], -10.0, 0.85 + i * 0.06)
		var tween := create_tween().set_parallel()
		tween.tween_property(_wine[i], "position:y", 0.147, 0.9)
		tween.tween_property(_wine[i], "scale", Vector3.ONE, 0.9)
	await get_tree().create_timer(1.8, false).timeout
	if not still.call() or _laid == null:
		return
	sound("rome_street_cup_falls", CUPS[1], -5.0)
	_wine[1].hide()
	var fall := create_tween()
	fall.tween_property(_cups[1], "rotation", Vector3(-1.0, 0, -1.45), 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	fall.parallel().tween_property(_cups[1], "position:y", 0.825, 0.3)
	fall.parallel().tween_property(_stain, "scale", Vector3(0.62, 1, 0.42), 2.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	fall.parallel().tween_property(_glow, "light_color", Color("c8442c"), 2.6)
	await get_tree().create_timer(2.6, false).timeout
