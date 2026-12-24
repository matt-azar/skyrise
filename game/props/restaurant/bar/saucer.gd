extends Prop
## The cat's saucer. It is always freshly licked. A small jug stands by it. Whatever is
## poured is gone as soon as nobody looks, and the saucer has been pushed about a little.

const SAUCER_LINES: Array[String] = ["Licked clean, and still wet.", "Still wet. The tongue was a rough one.", "There is one white hair on the rim."]

var full := false
var times := 0

var _milk: MeshInstance3D
var _wet: MeshInstance3D
var _jug: Node3D
var _prints: Node3D
var _busy := false


func _ready() -> void:
	remember()
	_wet = cylinder(0.046, 0.0012, Vector3(0, 0.0082, 0), "#e9e6dc r0.02")
	_milk = cylinder(0.066, 0.003, Vector3(0, 0.0115, 0), "#f7f3e8 r0.22")
	_jug = pivot(Vector3(0.19, 0, -0.03))
	lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.044, 0.03), Vector2(0.036, 0.075), Vector2(0.04, 0.095), Vector2(0.036, 0.095), Vector2(0.032, 0.075), Vector2(0, 0.07)], Vector3.ZERO, RestDish.PLATE, _jug)
	lathe([Vector2(0.0442, 0.027), Vector2(0.0442, 0.033)], Vector3.ZERO, RestDish.RIM, _jug)
	tube([Vector3(0.036, 0.085, 0), Vector3(0.062, 0.08, 0), Vector3(0.066, 0.05, 0), Vector3(0.042, 0.025, 0)], 0.0045, RestDish.PLATE, _jug)
	_prints = pivot(Vector3.ZERO)
	for i: int in 5: # Milky paws, leaving toward the bar.
		var paw := pivot(Vector3(-0.13 - i * 0.075, 0.001, -0.05 - i * 0.055 + (0.025 if i % 2 == 0 else -0.025)), _prints)
		paw.rotation.y = 0.95
		var fade := "#efeade r0.5 a%.2f" % (0.75 - i * 0.13)
		cylinder(0.0085, 0.0008, Vector3.ZERO, fade, paw)
		for toe: int in 4:
			cylinder(0.0036, 0.0008, Vector3(-0.0095 + toe * 0.0063, 0, -0.0115 - 0.003 * float(toe in [1, 2])), fade, paw)
	handle("Look at the saucer", Vector3(0.2, 0.08, 0.2), Vector3(0, 0.04, 0), func(_player: Player) -> void:
		Captions.say(self, "Full. It will not last." if full else SAUCER_LINES[times % SAUCER_LINES.size()]))
	handle("Pour a little milk", Vector3(0.13, 0.13, 0.13), Vector3(0.19, 0.06, -0.03), func(_player: Player) -> void: pour())
	_show()
	Blocks.light_from_probes(self)


func pour() -> void:
	if full or _busy:
		Captions.say(self, "It is full. Give it a moment, and your back.")
		return
	_busy = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_jug, "transform", Transform3D(Basis(Vector3.BACK, 1.15), Vector3(0.09, 0.09, 0)), 0.4)
	tween.tween_callback(func() -> void: sound("hotel_slosh", Vector3.ZERO, -18.0, 1.5))
	tween.tween_interval(0.6)
	tween.tween_callback(func() -> void:
		full = true
		_busy = false
		_show())
	tween.tween_property(_jug, "transform", Transform3D(Basis.IDENTITY, Vector3(0.19, 0, -0.03)), 0.4)
	tween.tween_callback(_wait_for_the_cat)


func _wait_for_the_cat() -> void:
	await get_tree().create_timer(5.0, false).timeout
	var restaurant := Personne.of(self)
	if restaurant != null and full:
		restaurant.when_unseen(self, Vector3.UP * 0.05, func() -> void:
			if full:
				full = false
				times += 1
				sound("hotel_cat_bell", Vector3.ZERO, -16.0)
				_show())


func _show() -> void:
	_milk.visible = full
	_wet.visible = not full
	_prints.visible = times > 0 and not full


func capture() -> Variant:
	return {"full": full, "times": times}


func restore(state: Variant) -> void:
	full = bool((state as Dictionary).get("full", false))
	times = int((state as Dictionary).get("times", 0))
	_show()
	if full:
		_wait_for_the_cat()
