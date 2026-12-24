extends PenthouseTerraceProp
## Breakfast for two, one half of it eaten. The coffee is hot.

const TOP := 0.755
const POT := Vector3(0.06, TOP, -0.05)
const CUPS: Array[Vector3] = [Vector3(-0.32, TOP, 0.12), Vector3(0.33, TOP, -0.14)]
const TOAST: Array[Vector3] = [Vector3(-0.045, TOP, 0.24), Vector3(-0.005, TOP, 0.24), Vector3(0.035, TOP, 0.24)]

var _cups: Array[Node3D] = []
var _full := [0.4, 0.0]
var _pot: Node3D
var _busy := false


func _ready() -> void:
	_pot = pivot(POT)
	lathe([Vector2(0, 0), Vector2(0.052, 0), Vector2(0.055, 0.012), Vector2(0.05, 0.02), Vector2(0.056, 0.09), Vector2(0.048, 0.15), Vector2(0.036, 0.175), Vector2(0.038, 0.18), Vector2(0.03, 0.195), Vector2(0.01, 0.202), Vector2(0.008, 0.215), Vector2(0.012, 0.224), Vector2(0, 0.23)], Vector3.ZERO, "pent_brass", _pot)
	tube([Vector3(0.05, 0.07, 0), Vector3(0.085, 0.1, 0), Vector3(0.095, 0.165, 0)], 0.009, "pent_brass", _pot)
	tube([Vector3(-0.045, 0.15, 0), Vector3(-0.095, 0.15, 0), Vector3(-0.1, 0.06, 0), Vector3(-0.054, 0.045, 0)], 0.008, "pent_walnut", _pot)
	steam(POT + Vector3(0.09, 0.2, 0), 0.01, 0.1, 5, 0.09, 0.1)
	for i: int in 2:
		var cup := pivot(CUPS[i])
		lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.072, 0.012), Vector2(0.074, 0.015), Vector2(0.03, 0.006), Vector2(0, 0.006)], Vector3.ZERO, "#efe8d8 r0.25", cup)
		lathe([Vector2(0.018, 0.006), Vector2(0.03, 0.02), Vector2(0.041, 0.05), Vector2(0.043, 0.064), Vector2(0.04, 0.064), Vector2(0.037, 0.05), Vector2(0.026, 0.022), Vector2(0, 0.016)], Vector3.ZERO, "#efe8d8 r0.25", cup)
		tube([Vector3(0.038, 0.054, 0), Vector3(0.062, 0.05, 0), Vector3(0.056, 0.026, 0), Vector3(0.032, 0.025, 0)], 0.004, "#efe8d8 r0.25", cup)
		cup.rotation.y = 0.7 + i * 2.4
		var coffee := cylinder(0.036, 0.002, Vector3(0, 0.05, 0), "#1e0f07 r0.1", cup)
		coffee.name = "Coffee"
		_cups.append(cup)
		handle("Drink the coffee", Vector3(0.16, 0.12, 0.16), CUPS[i] + Vector3(0, 0.05, 0), func(_player: Player) -> void: _drink(i)).name = "Cup%d" % i
	handle("Pour the coffee", Vector3(0.15, 0.25, 0.13), POT + Vector3(0, 0.12, 0), func(_player: Player) -> void: _pour())
	for i: int in TOAST.size():
		var slice := pivot(TOAST[i])
		rounded(Vector3(0.012, 0.1, 0.1), 0.005, Vector3(0, 0.062, 0), "#a86a30 r0.95", slice)
		rounded(Vector3(0.013, 0.086, 0.086), 0.005, Vector3(0, 0.062, 0), "#d8a860 r0.95", slice)
		handle("Take some toast", Vector3(0.036, 0.12, 0.12), Vector3(0, 0.06, 0), func(player: Player) -> void:
			slice.queue_free()
			Hands.of(player).take(_toast()), slice)
	_show()


func _show() -> void:
	for i: int in 2:
		var coffee := _cups[i].get_node(^"Coffee") as Node3D
		coffee.visible = _full[i] > 0.05
		coffee.position.y = 0.022 + 0.034 * _full[i]
		coffee.scale = Vector3(0.72 + 0.32 * _full[i], 1, 0.72 + 0.32 * _full[i])


func _drink(which: int) -> void:
	if _full[which] < 0.05:
		Captions.say(self, "Empty, and clean. It was never used." if which == 1 else "Empty. There is more in the pot.")
		return
	_full[which] = maxf(_full[which] - 0.45, 0.0)
	sound("slurp", CUPS[which], -14.0, 0.9)
	_show()


## Tops up whichever cup needs it more.
func _pour() -> void:
	var which := 0 if _full[0] <= _full[1] else 1
	if _busy or _full[which] > 0.85:
		return
	_busy = true
	var over := CUPS[which] + Vector3(0, 0.12, 0)
	var way := over - POT
	var turn := -atan2(way.z, way.x)
	var from := over - Basis(Vector3.UP, turn) * Vector3(0.14, 0.0, 0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_pot, "position", from, 0.6)
	tween.parallel().tween_property(_pot, "rotation", Vector3(0, turn, -0.95), 0.7)
	tween.tween_callback(func() -> void: sound("penthouse_terrace_pour", over, -10.0, 1.5))
	tween.tween_method(func(level: float) -> void:
		_full[which] = level
		_show(), float(_full[which]), 1.0, 1.4)
	tween.tween_property(_pot, "position", POT, 0.6)
	tween.parallel().tween_property(_pot, "rotation", Vector3.ZERO, 0.5)
	tween.tween_callback(func() -> void:
		_busy = false
		sound("click", POT, -14.0, 0.7))


func _toast() -> Held:
	var held := Held.new(&"toast", "Toast", Vector3(0.1, 0.02, 0.1))
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.16, -0.18, -0.42))
	rounded(Vector3(0.1, 0.012, 0.1), 0.005, Vector3(0, 0.006, 0), "#a86a30 r0.95", held)
	rounded(Vector3(0.086, 0.013, 0.086), 0.005, Vector3(0, 0.007, 0), "#d8a860 r0.95", held)
	held.verb = "Eat"
	held.data = {"bites": 3}
	held.on_use = func(player: Player) -> void:
		held.data.bites -= 1
		Sounds.play(player.camera, "bite", Vector3(0, -0.1, -0.3), -12.0, 1.1)
		held.scale = Vector3(1.0, 1.0, held.data.bites / 3.0 + 0.05)
		if held.data.bites == 0:
			Hands.of(player).discard()
	return held
