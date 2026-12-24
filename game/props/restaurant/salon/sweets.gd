extends Prop
## Petits fours on three gilt plates. Somebody sees that there are always some.

const SPOTS: Array[Array] = [[0.012, 0.105, 6], [0.142, 0.075, 4], [0.262, 0.035, 2]] # Height, radius and how many.
const KINDS: Array[Array] = [
	["A small green cake", "Pistachio. Gone before you had decided."], ["A pink square", "Rose. It tastes the way the room looks."],
	["A coffee éclair", "One bite, with a clear conscience."], ["A lemon tart", "Sharp. Bettine was in a hurry, or in love."],
	["A chocolate dome", "It cracks, and then it forgives you."], ["A candied violet", "Mostly manners."],
]
const TICK := 7.0

var left := 12

var _cakes: Array[Node3D] = []


func _ready() -> void:
	remember()
	for tier: Array in SPOTS:
		for i: int in int(tier[2]):
			var turn := TAU * i / float(tier[2]) + float(tier[0]) * 4.0
			var cake := pivot(Vector3(sin(turn) * float(tier[1]), float(tier[0]), cos(turn) * float(tier[1])))
			cake.rotation.y = turn
			draw(cake, _cakes.size() % KINDS.size())
			_cakes.append(cake)
	handle("Take a petit four", Vector3(0.3, 0.36, 0.3), Vector3(0, 0.17, 0), _on_take)
	var timer := Timer.new()
	timer.wait_time = TICK
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var restaurant := Personne.of(self)
		if left < 12 and restaurant != null and not restaurant.is_watched(to_global(Vector3(0, 0.15, 0))):
			left += 1
			_show())
	add_child(timer)
	Blocks.light_from_probes(self)


static func draw(root: Node3D, kind: int) -> void:
	const CASE := "#efe4d0 r0.8"
	var pieces: Array[Array] = [[Ironwork.spun([Vector2(0, 0), Vector2(0.013, 0), Vector2(0.0185, 0.009), Vector2(0.0165, 0.009), Vector2(0, 0.002)], CASE, 12), Vector3.ZERO]]
	match kind:
		0, 1:
			pieces.append([Ironwork.box(Vector3(0.024, 0.019, 0.024), 0.004, "#9fb878 r0.3" if kind == 0 else "#dc9aa6 r0.3"), Vector3(0, 0.0125, 0)])
			pieces.append([Shapes.sphere(Vector3(0.008, 0.006, 0.008), Blocks.material("#6f8f4a r0.6" if kind == 0 else "#fbf3ea r0.4"), 8), Vector3(0, 0.0235, 0)])
		2:
			pieces.append([Shapes.sphere(Vector3(0.017, 0.016, 0.036), Blocks.material("#c08a4c r0.6"), 10), Vector3(0, 0.011, 0)])
			pieces.append([Shapes.sphere(Vector3(0.013, 0.007, 0.03), Blocks.material("#5a3420 r0.2"), 10), Vector3(0, 0.0175, 0)])
		3:
			pieces.append([Ironwork.spun([Vector2(0, 0.002), Vector2(0.013, 0.002), Vector2(0.0165, 0.013), Vector2(0.014, 0.013), Vector2(0, 0.011)], "#c99a58 r0.7", 14), Vector3.ZERO])
			pieces.append([Ironwork.spun([Vector2(0, 0.0125), Vector2(0.014, 0.0115)], "#f0cc4c r0.12", 14), Vector3.ZERO])
		4:
			pieces.append([Ironwork.spun([Vector2(0, 0.003), Vector2(0.014, 0.003), Vector2(0.013, 0.012), Vector2(0.008, 0.019), Vector2(0, 0.0215)], "#3a1d12 r0.12", 14), Vector3.ZERO])
			pieces.append([Shapes.sphere(Vector3(0.004, 0.003, 0.004), Blocks.material("#d8b056 r0.3 m0.9"), 6), Vector3(0, 0.0215, 0)])
		_:
			for i: int in 5:
				pieces.append([Shapes.sphere(Vector3(0.012, 0.005, 0.009), Blocks.material("#7c5aa0 r0.7"), 8), Vector3(sin(i * TAU / 5.0) * 0.007, 0.012, cos(i * TAU / 5.0) * 0.007)])
	var node := MeshInstance3D.new()
	node.mesh = Ironwork.join(pieces, "rest_salon_sweet_%d" % kind)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 10.0
	root.add_child(node)


func _on_take(player: Player) -> void:
	if left <= 0:
		Captions.say(self, "All gone. Look at something else for a while.")
		return
	left -= 1
	_show()
	var kind := left % KINDS.size()
	var held := Held.new(&"petit_four", KINDS[kind][0], Vector3(0.04, 0.03, 0.04))
	var cake := Node3D.new()
	cake.scale = Vector3.ONE * 1.4
	held.add_child(cake)
	draw(cake, kind)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.12, -0.16, -0.34))
	held.verb = "Eat"
	held.on_use = func(by: Player) -> void:
		sound("bite", Vector3.ZERO, -8.0, 1.2)
		Captions.say(self, KINDS[kind][1])
		Hands.of(by).discard()
	Hands.of(player).take(held)


func _show() -> void:
	for i: int in _cakes.size():
		_cakes[i].visible = i < left


func capture() -> Variant:
	return {"left": left}


func restore(state: Variant) -> void:
	left = clampi(int((state as Dictionary).get("left", 12)), 0, 12)
	_show()
