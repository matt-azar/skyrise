extends Prop
## The pick-and-mix wall: two rows of clear bins with lids, and a rail of bags.

const Kit := preload("res://game/props/mall/east15/kit.gd")
const Candy := preload("res://game/props/mall/east15/candy.gd")

const ACROSS := 7
const PITCH := 0.42
const ROWS: Array[float] = [0.62, 1.17] # The undersides of the bins.
const HIGH := 0.36
const DEEP := 0.4
const FRONT := 0.16 # Of the lower bins. The upper ones stand further back.
const BACK := 0.12
const HEAP := 104

var _lids: MultiMesh


func _ready() -> void:
	Kit.gather(self)
	var heaps: Dictionary[String, Array] = {}
	var dice := RandomNumberGenerator.new()
	dice.seed = 1961
	var frame := Kit.new()
	var glass := Kit.new()
	for i: int in Candy.KINDS.size():
		var kind := Candy.KINDS[i]
		var at := _place(i)
		var tints := String(kind[1]).split(",")
		if not heaps.has(kind[2]):
			heaps[kind[2]] = []
		var full := dice.randf_range(0.15, 0.24)
		for n: int in HEAP:
			var x := dice.randf_range(-0.16, 0.16)
			var z := dice.randf_range(-0.36, -0.03)
			var spot := at + Vector3(x, 0.02 + full * (0.72 - z * 1.0 + 0.1 * sin(x * 14.0 + i)) - dice.randf() * 0.035, z)
			if n % 3 == 0: # Against the front.
				spot = at + Vector3(x, dice.randf_range(0.03, full * 0.74), -0.026)
			var turn := Basis.from_euler(Vector3(dice.randf() * TAU, dice.randf() * TAU, dice.randf() * TAU))
			heaps[kind[2]].append([Transform3D(turn, spot), Color(tints[n % tints.size()])])
		# Under the loose pieces, a solid slope of the same color.
		frame.prism([Vector2(-0.38, 0), Vector2(-0.012, 0), Vector2(-0.012, full * 0.7), Vector2(-0.38, full * 1.05)], 0.36, Transform3D(Basis(Vector3.UP, -PI / 2.0), at + Vector3(0, 0.012, 0)), Color(tints[0]).darkened(0.25).to_html(false))
		glass.box(Vector3(0.39, HIGH - 0.1, 0.008), Transform3D(Basis.IDENTITY, at + Vector3(0, (HIGH - 0.1) / 2.0, 0)), "#ffffff")
		for side: float in [-1.0, 1.0]:
			frame.box(Vector3(0.012, HIGH, DEEP), Transform3D(Basis.IDENTITY, at + Vector3(side * PITCH / 2.0, HIGH / 2.0, -DEEP / 2.0)), "#f4e3cc")
		# A price rail with the name on it.
		frame.box(Vector3(PITCH - 0.02, 0.075, 0.012), Transform3D(Basis.IDENTITY, at + Vector3(0, -0.045, 0.02)), "#4a2246")
		var title: String = String(kind[0]).to_upper()
		frame.words(title, "bold", minf(0.03, 0.48 / title.length()), 0.002, Transform3D(Basis.IDENTITY, at + Vector3(0, -0.045, 0.028)), "#ffe6c8")
		var grip := handle("Scoop " + String(kind[0]), Vector3(PITCH - 0.03, HIGH, 0.12), at + Vector3(0, HIGH / 2.0, 0.02), _scoop.bind(i))
		grip.set_meta("candy", i)
		# A little scoop on a hook.
		frame.box(Vector3(0.012, 0.1, 0.012), Transform3D(Basis.IDENTITY, at + Vector3(0.14, 0.12, 0.02)), "#d86c9c")
		frame.ball(Vector3(0.055, 0.05, 0.035), Transform3D(Basis.IDENTITY, at + Vector3(0.14, 0.06, 0.026)), "#d86c9c", 10)
	part(frame.mesh(0.45), Vector3.ZERO)
	var clear := part(glass.mesh(), Vector3.ZERO)
	clear.material_override = Blocks.material("glass")
	for shape: String in heaps:
		var many := _many(Candy.piece(shape, 0.042), (heaps[shape] as Array).size())
		for n: int in (heaps[shape] as Array).size():
			many.set_instance_transform(n, heaps[shape][n][0])
			many.set_instance_color(n, heaps[shape][n][1])
	var lid := Kit.new()
	lid.box(Vector3(0.392, 0.01, 0.2), Kit.at(0, 0, 0.1), "#ffffff")
	lid.box(Vector3(0.1, 0.018, 0.016), Kit.at(0, 0.008, 0.19), "#d86c9c")
	_lids = _many(lid.mesh(0.1), Candy.KINDS.size())
	for i: int in Candy.KINDS.size():
		_lids.set_instance_color(i, Color("cfe6e8"))
		_tilt(0.0, i)
	# Bags on a rail at the end.
	var bags := Kit.new()
	var side_x := (ACROSS / 2.0) * PITCH + 0.2
	for n: int in 9:
		bags.box(Vector3(0.15, 0.22, 0.004), Kit.turned(side_x, 1.17, 0.0 + n * 0.012, Vector3(4, 0, 0)), "#fbf0dc" if n % 2 else "#f0e0c8")
	for n: int in 3:
		bags.box(Vector3(0.018, 0.21, 0.001), Kit.turned(side_x + (n - 1) * 0.045, 1.17, 0.1, Vector3(4, 0, 0)), "#d86c9c")
	bags.rod(0.006, 0.22, Kit.turned(side_x, 1.3, 0.03, Vector3(90, 0, 0)), "#c8ccd4")
	bags.words("BAGS", "round", 0.05, 0.004, Kit.at(side_x, 1.38, 0.1), "#d86c9c")
	bags.words("TAKE ONE", "bold", 0.028, 0.004, Kit.at(side_x, 1.0, 0.1), "#4a2246")
	part(bags.mesh(0.8), Vector3.ZERO)
	handle("Take a bag", Vector3(0.24, 0.5, 0.16), Vector3(side_x, 1.18, 0.06), func(player: Player) -> void:
		Hands.of(player).take(Candy.bag())
		sound("mall_candy_bag", Vector3(side_x, 1.2, 0), -10.0))


func _many(mesh: Mesh, count: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = count
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(shown)
	return many


## The bottom middle of the front of a bin.
static func _place(i: int) -> Vector3:
	var row := i / ACROSS
	return Vector3((i % ACROSS - (ACROSS - 1) / 2.0) * PITCH, ROWS[row], FRONT if row == 0 else FRONT - BACK)


func _tilt(open: float, i: int) -> void:
	_lids.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, 0.5 - open), _place(i) + Vector3(0, HIGH - 0.005, -0.175)))


func _scoop(player: Player, i: int) -> void:
	var bag := Hands.of(player).item
	var at := _place(i)
	if bag == null or bag.id != &"candy_bag":
		Captions.say(self, "You need a bag. They hang at the end of the bins.")
		return
	if (bag.data.pieces as Array).size() >= Candy.FULL:
		Captions.say(self, "The bag is full. So, soon, are you.")
		return
	var lift := create_tween()
	lift.tween_method(_tilt.bind(i), 0.0, 1.25, 0.18)
	lift.tween_interval(0.3)
	lift.tween_method(_tilt.bind(i), 1.25, 0.0, 0.25)
	sound("mall_candy_lid", at, -10.0)
	sound("mall_candy_scoop", at, -6.0, randf_range(0.92, 1.08))
	Candy.scoop(bag, i)
	Hands.of(player).describe()
