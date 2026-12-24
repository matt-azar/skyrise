extends CasinoVowsProp
## The wardrobe the suite comes with. Five jackets, none of them quiet. One can be put on.

const RAIL := 1.92
## Name, cloth, lapels, and what it does for you.
const JACKETS: Array[Array] = [
	["Leopard jacket", "spots", "#17130f r0.4", "It fits. That's the worrying part."],
	["Tangerine jacket", "#e2732a r0.5", "#7a2a1a r0.5", "You can be seen from the pool. From orbit, possibly."],
	["Gold lamé jacket", "#e8b23e r0.22 m0.8", "#f3ead2 r0.6", "It rustles when you think."],
	["Turquoise paisley jacket", "swirls", "#12595c r0.4", "Nobody will ask what you do for a living."],
	["Comet jacket", "stars", "#0f1830 r0.35", "Midnight blue, with every star sewn on by hand."],
]

var worn := -1
var is_open := false

var _doors: Array[Node3D] = []
var _hung: Array[Node3D] = []
var _hooks: Array[Interactable] = []
var _pulls: Array[Interactable] = []


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var door_ := pivot(Vector3(side * 0.89, 1.14, 0.3))
		rounded(Vector3(0.88, 2.02, 0.025), 0.006, Vector3(-side * 0.445, 0, 0), "walnut", door_)
		rounded(Vector3(0.7, 1.8, 0.008), 0.003, Vector3(-side * 0.445, 0, 0.0145), "#1a6a6b r0.35", door_)
		for i: int in 5:
			var ray := box(Vector3(0.007, 0.55, 0.004), Vector3(-side * 0.79, 0, 0.02) + Vector3(side * sin((i + 0.5) * PI / 5.0), cos((i + 0.5) * PI / 5.0), 0) * 0.34, GOLD, door_)
			ray.rotation.z = -side * (i + 0.5) * PI / 5.0
		ball(0.022, Vector3(-side * 0.84, -0.08, 0.035), BRASS, door_)
		merge_parts(door_)
		_pulls.append(handle("", Vector3(0.86, 2.0, 0.06), Vector3(-side * 0.445, 0, 0.0), func(_player: Player) -> void: open(not is_open), door_))
		_doors.append(door_)
	for i: int in JACKETS.size():
		var x := -0.68 + i * 0.34
		var hanger := pivot(Vector3(x, RAIL, 0.02))
		hanger.rotation.y = 0.95
		tube([Vector3(0, -0.07, 0), Vector3(0, -0.01, 0), Vector3(0.016, 0.004, 0), Vector3(0.008, 0.021, 0), Vector3(-0.01, 0.018, 0)], 0.0025, BRASS, hanger)
		tube([Vector3(-0.19, -0.13, 0), Vector3(0, -0.07, 0), Vector3(0.19, -0.13, 0)], 0.008, "walnut", hanger)
		merge_parts(hanger)
		var one := pivot(Vector3(0, -0.02, 0), hanger)
		jacket(one, i)
		_hung.append(one)
		_hooks.append(handle("", Vector3(0.32, 1.0, 0.36), Vector3(x, 1.42, 0.1), func(player: Player) -> void: _at_hanger(i, player)))
	for i: int in 2: # Two pairs of shoes, never worn.
		for side: float in [-1.0, 1.0]:
			part(Shapes.sphere(Vector3(0.09, 0.09, 0.27), Blocks.material(["#f1ebdd r0.2", "#17130f r0.12"][i]), 12), Vector3(-0.3 + i * 0.6 + side * 0.055, 0.155, 0.08))
	_show()


## Draws one jacket hanging from y = 0, facing +Z.
func jacket(at: Node3D, i: int) -> void:
	var id: String = JACKETS[i][1]
	var plain: String = {"spots": "#d9a04a r0.75", "swirls": "#3fb8b0 r0.55", "stars": "#16244a r0.6"}.get(id, id)
	var main := cloth(plain)
	part(folded([Vector2(0.215, -0.82), Vector2(0.2, -0.6), Vector2(0.185, -0.5), Vector2(0.21, -0.28), Vector2(0.215, -0.19), Vector2(0.17, -0.12), Vector2(0.075, -0.085)], Vector2(1.0, 0.34), 5, 0.07, main), Vector3.ZERO, at)
	for side: float in [-1.0, 1.0]:
		part(folded([Vector2(0.056, -0.72), Vector2(0.058, -0.45), Vector2(0.062, -0.25), Vector2(0.05, -0.15), Vector2(0.012, -0.12)], Vector2(0.95, 1.05), 4, 0.05, main), Vector3(side * 0.2, 0, 0.015), at).rotation.z = side * 0.06
		var lapel := box(Vector3(0.045, 0.36, 0.006), Vector3(side * 0.05, -0.28, 0.074), JACKETS[i][2], at)
		lapel.rotation = Vector3(-0.03, 0, side * 0.17)
		rounded(Vector3(0.1, 0.022, 0.006), 0.003, Vector3(side * 0.115, -0.6, 0.068), JACKETS[i][2], at)
	for n: int in 2:
		ball(0.009, Vector3(0.008, -0.48 - n * 0.12, 0.072), GOLD, at)
	var luck := RandomNumberGenerator.new()
	luck.seed = 40 + i
	if id in ["spots", "swirls", "stars"]: # A pattern that lies on the cloth.
		for n: int in 60:
			var turn := luck.randf() * TAU
			var y := luck.randf_range(-0.78, -0.2)
			var wide := lerpf(0.212, 0.19, smoothstep(-0.8, -0.5, y)) if y < -0.5 else lerpf(0.187, 0.214, smoothstep(-0.5, -0.25, y))
			var spot := Vector3(sin(turn) * wide * 1.02, y, cos(turn) * wide * 0.36)
			var mark := part(Shapes.sphere(Vector3(1.0, 1.0, 0.25) * luck.randf_range(0.016, 0.034) * (0.55 if id == "stars" else 1.0), Blocks.material({"spots": "#2a1a10 r0.8", "swirls": "#f3d9a0 r0.6" if n % 2 == 0 else "#0e4a50 r0.6", "stars": "#ffd68a r0.3 m0.6"}[id]), 8), spot, at)
			mark.rotation.y = atan2(spot.x * 0.36, spot.z / 0.36)
	merge_parts(at)


func capture() -> Variant:
	return [worn, is_open]


func restore(state: Variant) -> void:
	worn = int(state[0])
	is_open = bool(state[1])
	_show()


func open(now: bool) -> void:
	is_open = now
	sound("door_open" if now else "door_close", Vector3(0, 1.2, 0.3), -10.0)
	_show(false)


func _at_hanger(i: int, player: Player) -> void:
	sound("hotel_coat", Vector3(0, 1.5, 0), -6.0)
	if worn == i:
		worn = -1
		Captions.say(self, "Back on its hanger. The room feels quieter.", 3.0)
	elif Hands.has(self, "casino_vows_jacket:%d" % i):
		Hands.of(player).discard()
	elif _hung[i].visible:
		var held := Held.new(StringName("casino_vows_jacket:%d" % i), JACKETS[i][0], Vector3(0.44, 0.8, 0.16))
		var cloth_of := pivot(Vector3(0, 0.84, 0), held)
		jacket(cloth_of, i)
		held.pose = Transform3D(Basis.from_euler(Vector3(0.1, -0.35, 0)), Vector3(0.36, -0.95, -0.72))
		held.verb = "Put it on"
		held.on_use = func(by: Player) -> void:
			Hands.of(by).discard()
			if is_instance_valid(self):
				worn = i
				_show()
			Sounds.play(by, "hotel_coat", Vector3.ZERO, -6.0)
			Captions.say(by, JACKETS[i][3], 4.0)
		Hands.of(player).take(held)
		held.tree_exiting.connect(func() -> void:
			if is_inside_tree():
				_show.call_deferred())
	_show()


func _show(instant := true) -> void:
	for i: int in _hung.size():
		var out := worn == i or Hands.has(self, "casino_vows_jacket:%d" % i) if is_inside_tree() else worn == i
		_hung[i].visible = not out
		_hooks[i].prompt = "Hang up the %s" % String(JACKETS[i][0]).to_lower() if out else "Take the %s" % String(JACKETS[i][0]).to_lower()
		_hooks[i].enabled = is_open
		_hooks[i].collision_layer = Interactable.LAYER if is_open else 0
	for side: int in 2:
		_pulls[side].prompt = "Close the wardrobe" if is_open else "Open the wardrobe"
		var turn := (1.0 if side == 1 else -1.0) * (1.95 if is_open else 0.0)
		if instant:
			_doors[side].rotation.y = turn
		else:
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(_doors[side], "rotation:y", turn, 0.6)
