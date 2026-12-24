extends RefCounted
## The fourteen kinds of candy at Gumption, and the paper bag they go in.

const Kit := preload("res://game/props/mall/east15/kit.gd")

## Name, colors, shape, ounces apiece, what eating one is like.
const KINDS: Array[Array] = [
	["Sour Tremors", "#b8e030,#d8f060", "cube", 0.1, "Sour. The floor may have moved. Hard to say."],
	["Echo Mints", "#e8fbf6,#a8e8dc", "disc", 0.1, "Mint. Mint. Mint."],
	["Fizzing Comets", "#58c0f0,#f4f8ff", "ball", 0.1, "It lands on your tongue and burns up on entry."],
	["Quiet Licorice", "#241c24,#3a2c38", "cube", 0.2, "Tastes of black. It asks for nothing."],
	["Elevator Jelly", "#d8443c,#e87860", "bean", 0.1, "Goes down. Then, briefly, up."],
	["Butter Apologies", "#f0c050,#f8dc88", "disc", 0.2, "Buttery, and it's very sorry."],
	["Tax-Free Taffies", "#f0a0b8,#fbe4ea", "bean", 0.2, "Chewy. You'll be hearing from it."],
	["Lost Marbles", "#3a5fb0,#5aa860,#d8443c", "ball", 0.3, "Hard, round, and yours. You had these once."],
	["Grape Expectations", "#6a3a8a,#8a58b0", "ball", 0.1, "You had hoped for more. It's grape."],
	["Lukewarm Tamales", "#e06028,#f08048", "bean", 0.1, "Room temperature, as promised."],
	["Second Bananas", "#f4dc50,#f8ec90", "bean", 0.2, "Banana. A close friend of the real one."],
	["Plain Ones", "#e8dcc8,#d8c8b0", "disc", 0.1, "Plain. It holds eye contact."],
	["Midnight Snaps", "#2c2c6a,#58e0d8", "cube", 0.2, "It snaps. Something in the dark snaps back."],
	["Monday Drops", "#8a94a8,#a8b0c0", "ball", 0.1, "Gray, with notes of gray."],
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
		Captions.say(player, "The bag is empty. There is a wall that could help.")
		return
	var kind: int = pieces.pop_back()
	refresh(item)
	Hands.of(player).describe()
	var words: String = KINDS[kind][4]
	Captions.say(player, "%s. %s" % [KINDS[kind][0], words])
	Sounds.play(player.camera, "crunch" if KINDS[kind][2] != "bean" else "mall_candy_chew", Vector3(0, -0.1, -0.3), -12.0, 1.2)
	match kind:
		0: # The ground agrees.
			var shake := player.create_tween()
			shake.tween_property(player, "rumble", 0.01, 0.15)
			shake.tween_property(player, "rumble", 0.0, 1.6)
		1:
			for i: int in 3:
				await player.get_tree().create_timer(0.7, false).timeout
				if is_instance_valid(player):
					Sounds.play(player.camera, "crunch", Vector3(0, -0.1, -0.5), -20.0 - i * 7.0, 1.2)
		2:
			Sounds.play(player.camera, "mall_candy_crackle", Vector3(0, -0.1, -0.3), -8.0)
		12:
			await player.get_tree().create_timer(2.4, false).timeout
			if is_instance_valid(player):
				Sounds.play(player.camera, "museum_twig", Vector3(1.5, 0.5, 5.0), -6.0, 0.8)


static func piece(shape: String, size: float) -> Mesh:
	var kit := Kit.new()
	match shape:
		"cube": kit.soft(Vector3.ONE * size, size * 0.2, Transform3D.IDENTITY, "#ffffff")
		"disc": kit.lathe([Vector2(0, -0.2) * size, Vector2(0.4, -0.2) * size, Vector2(0.56, 0) * size, Vector2(0.4, 0.2) * size, Vector2(0.25, 0.12) * size, Vector2(0, 0.12) * size], Transform3D.IDENTITY, "#ffffff", 9)
		"bean": kit.ball(Vector3(1.35, 0.75, 0.8) * size, Transform3D.IDENTITY, "#ffffff", 8)
		_: kit.ball(Vector3.ONE * size, Transform3D.IDENTITY, "#ffffff", 9)
	return kit.mesh(0.22)
