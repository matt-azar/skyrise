extends RefCounted
## The fourteen kinds of candy at Gumption, and the paper bag they go in.

const Kit := preload("res://game/props/mall/east15/kit.gd")

## Name, colors, shape, ounces apiece, what eating one is like.
const KINDS: Array[Array] = [
	["Sour Tremors", "#b8e030,#d8f060", "cube", 0.1, "Very sour."],
	["Echo Mints", "#e8fbf6,#a8e8dc", "disc", 0.1, "Strong mint."],
	["Fizzing Comets", "#58c0f0,#f4f8ff", "ball", 0.1, "It fizzes on your tongue."],
	["Quiet Licorice", "#241c24,#3a2c38", "cube", 0.2, "Salty licorice."],
	["Elevator Jelly", "#d8443c,#e87860", "bean", 0.1, "Raspberry jelly."],
	["Butter Apologies", "#f0c050,#f8dc88", "disc", 0.2, "Butter toffee."],
	["Tax-Free Taffies", "#f0a0b8,#fbe4ea", "bean", 0.2, "Strawberry taffy."],
	["Lost Marbles", "#3a5fb0,#5aa860,#d8443c", "ball", 0.3, "Hard candy with a fruit center."],
	["Grape Expectations", "#6a3a8a,#8a58b0", "ball", 0.1, "Grape."],
	["Lukewarm Tamales", "#e06028,#f08048", "bean", 0.1, "Mild cinnamon."],
	["Second Bananas", "#f4dc50,#f8ec90", "bean", 0.2, "Artificial banana."],
	["Plain Ones", "#e8dcc8,#d8c8b0", "disc", 0.1, "Plain sugar."],
	["Midnight Snaps", "#2c2c6a,#58e0d8", "cube", 0.2, "Dark chocolate with mint."],
	["Monday Drops", "#8a94a8,#a8b0c0", "ball", 0.1, "Anise."],
]
const SCOOP := 5
const FULL := 60


static func bag() -> Held:
	var item := Held.new(&"candy_bag", "Paper bag", Vector3(0.12, 0.2, 0.08))
	item.pose = Transform3D(Basis.from_euler(Vector3(0.35, -0.3, 0)), Vector3(0.18, -0.31, -0.46))
	item.data = {"pieces": [], "ounces": 0.0}
	var kit := Kit.new()
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.125, 0.19, 0.002), Kit.turned(0, 0.095, side * 0.038, Vector3(side * 2.0, 0, 0)), "#fbf0dc")
		kit.box(Vector3(0.002, 0.19, 0.078), Kit.at(side * 0.062, 0.095, 0), "#f0e0c8")
		kit.box(Vector3(0.017, 0.186, 0.001), Kit.turned(side * 0.035, 0.095, 0.0405, Vector3(2, 0, 0)), "#d86c9c")
	kit.box(Vector3(0.017, 0.186, 0.001), Kit.turned(0, 0.095, 0.0405, Vector3(2, 0, 0)), "#d86c9c")
	kit.box(Vector3(0.12, 0.004, 0.074), Kit.at(0, 0.004, 0), "#e8d4b8")
	var model := MeshInstance3D.new()
	model.mesh = kit.mesh(0.85)
	item.add_child(model)
	var heap := MeshInstance3D.new()
	heap.name = "Heap"
	item.add_child(heap)
	item.verb = "Eat one"
	item.on_use = _eat.bind(item)
	return item


## Puts a scoop in a bag. Scoops are not all the same size.
static func scoop(item: Held, kind: int) -> void:
	var pieces: Array = item.data.pieces
	for i: int in SCOOP + randi_range(-1, 1):
		pieces.append(kind)
	refresh(item)


static func refresh(item: Held) -> void:
	var pieces: Array = item.data.pieces
	var ounces := 0.0
	for kind: int in pieces:
		ounces += float(KINDS[kind][3])
	item.data.ounces = snappedf(ounces, 0.1)
	item.title = "Paper bag" if pieces.is_empty() else "Bag of candy, %d pieces" % pieces.size()
	var heap := item.get_node(^"Heap") as MeshInstance3D
	heap.mesh = null
	if not pieces.is_empty():
		var kit := Kit.new()
		var level := lerpf(0.04, 0.18, minf(float(pieces.size()) / FULL, 1.0))
		var shown := pieces.slice(maxi(pieces.size() - 16, 0))
		for i: int in shown.size():
			var kind: int = shown[i]
			var at := Vector3((i * 7 % 5 - 2) * 0.021, level + (i % 3) * 0.006, (i % 4 - 1.5) * 0.015)
			kit.ball(Vector3(0.026, 0.02, 0.022), Transform3D(Basis.from_euler(Vector3(i, i * 2, 0)), at), String(KINDS[kind][1]).split(",")[0], 7)
		heap.mesh = kit.mesh(0.25)


static func _eat(player: Player, item: Held) -> void:
	var pieces: Array = item.data.pieces
	if pieces.is_empty():
		Captions.say(player, "The bag is empty.")
		return
	var kind: int = pieces.pop_back()
	refresh(item)
	Hands.of(player).describe()
	var words: String = KINDS[kind][4]
	Captions.say(player, "%s. %s" % [KINDS[kind][0], words])
	Sounds.play(player.camera, "crunch" if KINDS[kind][2] != "bean" else "mall_candy_chew", Vector3(0, -0.1, -0.3), -12.0, 1.2)
	if kind == 2: # Fizzing Comets.
		Sounds.play(player.camera, "mall_candy_crackle", Vector3(0, -0.1, -0.3), -8.0)


static func piece(shape: String, size: float) -> Mesh:
	var kit := Kit.new()
	match shape:
		"cube": kit.soft(Vector3.ONE * size, size * 0.2, Transform3D.IDENTITY, "#ffffff")
		"disc": kit.lathe([Vector2(0, -0.2) * size, Vector2(0.4, -0.2) * size, Vector2(0.56, 0) * size, Vector2(0.4, 0.2) * size, Vector2(0.25, 0.12) * size, Vector2(0, 0.12) * size], Transform3D.IDENTITY, "#ffffff", 9)
		"bean": kit.ball(Vector3(1.35, 0.75, 0.8) * size, Transform3D.IDENTITY, "#ffffff", 8)
		_: kit.ball(Vector3.ONE * size, Transform3D.IDENTITY, "#ffffff", 9)
	return kit.mesh(0.22)
