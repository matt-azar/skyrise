extends CasinoVowsProp
## Three brass posts and two velvet ropes. Either rope unhooks at its east end.

const APART := 1.5
const HOOK := 0.86

var _ropes: Array[Dictionary] = [] # held, loose, wall, handle, hooked


func _ready() -> void:
	remember()
	var still := pivot(Vector3.ZERO)
	for i: int in 3:
		var x := (i - 1) * APART
		lathe([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.15, 0.02), Vector2(0.05, 0.05), Vector2(0.022, 0.08), Vector2(0.022, 0.86), Vector2(0.04, 0.88), Vector2(0.04, 0.92), Vector2(0.02, 0.94), Vector2(0.045, 0.97), Vector2(0.02, 1.02), Vector2(0, 1.02)], Vector3(x, 0, 0), BRASS, still)
		Blocks.add_shape(self, "Post%d" % i, Vector3(0.2, 1.0, 0.2), Vector3(x, 0.5, 0))
	merge_parts(still)
	for i: int in 2:
		var left := (i - 1) * APART + 0.04
		var right := i * APART - 0.04
		var held: Array[Vector3] = []
		var loose: Array[Vector3] = []
		for step: int in 13:
			var share := step / 12.0
			held.append(Vector3(lerpf(left, right, share), HOOK - 0.27 * (1.0 - pow(share * 2.0 - 1.0, 2.0)), 0))
			loose.append(Vector3(left + 0.03 + 0.05 * sin(share * 4.0) + maxf(share - 0.62, 0.0) * 1.1, maxf(HOOK - share * 1.38, 0.02), 0.03 * sin(share * 7.0)))
		var wall := solid(Vector3(APART - 0.2, 0.9, 0.05), Vector3((left + right) / 2.0, 0.45, 0))
		var one := {"held": tube(held, 0.02, "#8e2630 r0.9"), "loose": tube(loose, 0.02, "#8e2630 r0.9"), "wall": wall, "hooked": true}
		one.handle = handle("", Vector3(APART - 0.3, 0.4, 0.14), Vector3((left + right) / 2.0, 0.7, 0), func(_player: Player) -> void:
			_hook(i, not bool(_ropes[i].hooked)))
		_ropes.append(one)
		_hook(i, true, true)


func capture() -> Variant:
	return _ropes.map(func(one: Dictionary) -> bool: return one.hooked)


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), 2):
		_hook(i, bool(state[i]), true)


func _hook(i: int, now: bool, instant := false) -> void:
	var one := _ropes[i]
	one.hooked = now
	(one.held as Node3D).visible = now
	(one.loose as Node3D).visible = not now
	(one.wall as CollisionShape3D).set_deferred(&"disabled", not now)
	(one.handle as Interactable).prompt = "Unhook the rope" if now else "Hook up the rope"
	if not instant:
		sound("clink", Vector3(i * APART, HOOK, 0), -8.0, 1.1 if now else 0.9)
		if not now:
			Captions.say(self, "No line tonight. Go right through.", 2.5)
