extends ArcadeStock
## Toys of the games' characters. Take one: nobody is counting tickets.

const SHELVES: Array[float] = [0.532, 1.132, 1.732]
const TICKETS: Array[int] = [500, 250, 100]
const TAGS: Array[float] = [-0.88, 0.88]
const ROWS: Array[Array] = [
	["cat", "robot", "pigeon", "moth", "shade", "cat", "pigeon", "robot"], ["moth", "shade", "cat", "robot", "pigeon", "moth", "shade", "cat"],
	["pigeon", "moth", "robot", "cat", "shade", "robot", "moth", "pigeon"],
]
## Toys come in more colors than the real thing.
const SHADES: Array[String] = ["#6b4fb8", "#c23b4a", "#3f9a8a", "#c9c4b4"]
const CATS: Array[Array] = [["#d9822b", "#f3e3c8"], ["#2a2a33", "#f0ece2"], ["#a9a4a0", "#f6f2ea"]]
const TINS: Array[String] = ["#4f8f8c", "#c8402c", "#e0b040"]


func _ready() -> void:
	for row: int in 3:
		for i: int in 8:
			var kind: String = ROWS[row][i]
			var at := Transform3D(Basis(Vector3.UP, deg_to_rad(sin(row * 5.0 + i * 3.0) * 12.0)), Vector3(-1.54 + i * 0.44, SHELVES[row], 0.03))
			add_piece(StringName("toy:%s_%d_%d" % [kind, row, i]), "Toy " + Characters.title(kind).trim_prefix("The ").to_lower(), at, Vector3(0.24, 0.3, 0.2),
					_toy.bind(kind, row + i), "Wind up" if kind == "robot" else "Squeeze", _wind if kind == "robot" else _squeeze)
			await FloorManager.breathe(self)
	stack()
	await FloorManager.breathe(self)
	var kit := ModelKit.new()
	for row: int in 3:
		kit.box(Vector3(3.5, 0.045, 0.004), Vector3(0, SHELVES[row] - 0.014, 0.182), "#1a1526", 0.0015)
		for x: float in TAGS:
			kit.box(Vector3(0.15, 0.036, 0.002), Vector3(x, SHELVES[row] - 0.014, 0.185), "#ffe08a")
	kit.finish(self)
	for row: int in 3:
		for x: float in TAGS:
			words("%d TICKETS" % TICKETS[2 - row], 0.027, Vector3(x, SHELVES[row] - 0.014, 0.1868), Color("2a1c40"), "bold").visibility_range_end = 9.0


func _toy(kit: ModelKit, kind: String, number: int) -> void:
	kit.place = kit.place * Transform3D(Basis.from_scale(Vector3(1.4, 1.3, 1.4)), Vector3.ZERO)
	match kind:
		"shade":
			Characters.shade(kit, SHADES[number % SHADES.size()])
		"cat":
			Characters.cat(kit, CATS[number % CATS.size()][0], CATS[number % CATS.size()][1])
		"robot":
			Characters.robot(kit, TINS[number % TINS.size()])
		_:
			Characters.build(kit, kind)


func _wind(player: Player) -> void:
	var item := Hands.of(player).item
	Sounds.play(player, "museum_ratchet", Vector3(0, 1.4, -0.4), -8.0, 1.4)
	var tween := item.create_tween()
	for i: int in 6:
		tween.tween_property(item, "rotation:z", 0.12 if i % 2 == 0 else -0.12, 0.13)
	tween.tween_property(item, "rotation:z", 0.0, 0.1)


func _squeeze(player: Player) -> void:
	var item := Hands.of(player).item
	Sounds.play(player, "museum_cloth", Vector3(0, 1.4, -0.4), -8.0, 1.3)
	var tween := item.create_tween()
	tween.tween_property(item, "scale", Vector3(1.12, 0.82, 1.12), 0.1)
	tween.tween_property(item, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
