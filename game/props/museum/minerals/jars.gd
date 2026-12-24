extends Prop
## Crystals growing in jars. The last jar is waiting for a seed, and once it has
## one the crystal keeps growing, even while nobody is here.

const GROW_SECONDS := 1500.0
## Name, liquid and crystal colors, and which shape grows.
const JARS: Array[Array] = [
	["Alum", "#c8d4d8", "#5d6a72", "#eef6fa", "diamond"],
	["Copper sulfate", "#2a6ad8", "#04207a", "#4a9cff", "slab"],
	["Chrome alum", "#4a2a6a", "#160426", "#8a4ac0", "diamond"],
	["Rochelle salt", "#d8d4c0", "#7a786a", "#fbf8ea", "spire"],
	["Potassium ferricyanide", "#c85a1a", "#6a0c04", "#ff5a24", "spire"],
]

var seeded_at := 0.0

var _mine: Node3D
var _seed: Interactable


func _ready() -> void:
	remember()
	for i: int in JARS.size():
		var jar: Array = JARS[i]
		var at := Vector3((i - 2) * 0.27, 0.9, 0)
		_glass(at)
		cylinder(0.088, 0.2, at + Vector3(0, 0.106, 0), "%s r0.05 a0.28" % jar[1])
		tube([at + Vector3(-0.11, 0.268, 0), at + Vector3(0.11, 0.268, 0)], 0.006, "museum_walnut")
		box(Vector3(0.0015, 0.13, 0.0015), at + Vector3(0, 0.2, 0), "#d8d2c0")
		var home := pivot(at + Vector3(0, 0.13, 0))
		var grower := MuseumCrystals.new(70 + i)
		_shape(grower, String(jar[4]))
		part(grower.mesh(MuseumCrystals.material("crystal", {"deep": jar[2], "pale": jar[3], "glow": 0.25, "cloudy": 0.0, "grain": 40.0})), Vector3.ZERO, home)
		var card := box(Vector3(0.23, 0.06, 0.004), Vector3(at.x, 0.84, 0.176), "#efe6cf r0.8")
		words(jar[0], 0.0235 if i < 4 else 0.017, Vector3(0, 0.008, 0.003), Color("2a2620"), "typed", card)
		words(["Day 40", "Day 40", "Day 40", "Day 40", "Yours, if you like"][i], 0.015, Vector3(0, -0.018, 0.003), Color("6a6052"), "hand", card)
		if i == 4:
			_mine = home
	_seed = handle("Drop in a seed crystal", Vector3(0.22, 0.32, 0.24), Vector3(0.54, 1.03, 0), _use_seed)
	lamp(Vector3(0, 1.75, 0.35), Color("f4f4ff"), 0.9, 1.6)
	var timer := Timer.new()
	timer.wait_time = 5.0
	timer.timeout.connect(_grow)
	add_child(timer)
	timer.start()
	_grow()


func grown() -> float:
	return 0.0 if seeded_at <= 0.0 else clampf((Time.get_unix_time_from_system() - seeded_at) / GROW_SECONDS, 0.04, 1.0)


func _use_seed(_player: Player) -> void:
	if seeded_at <= 0.0:
		seeded_at = Time.get_unix_time_from_system()
		sound("museum_plop", Vector3(0.54, 1.05, 0), -8.0)
		Captions.say(self, "It sinks to the end of the thread. Now it needs time.")
	else:
		var size := grown()
		Captions.say(self, "Barely a grain. Come back later." if size < 0.2 else "It is growing. The faces are perfectly flat." if size < 0.95 else "Finished. Nobody cut it.")
	_grow()


func _grow() -> void:
	var size := grown()
	_mine.visible = size > 0.0
	_mine.scale = Vector3.ONE * maxf(pow(size, 0.6), 0.05)
	_seed.prompt = "Drop in a seed crystal" if size <= 0.0 else "Look at your crystal"


func capture() -> Dictionary:
	return {"seeded_at": seeded_at}


func restore(state: Dictionary) -> void:
	seeded_at = float(state.get("seeded_at", 0.0))
	_grow()


func _glass(at: Vector3) -> void:
	lathe([Vector2(0, 0.002), Vector2(0.092, 0.002), Vector2(0.095, 0.02), Vector2(0.095, 0.25), Vector2(0.099, 0.262)], at, "glass")


func _shape(grower: MuseumCrystals, kind: String) -> void:
	match kind:
		"diamond":
			grower.diamond(Transform3D(Basis.from_euler(Vector3(0.2, 0.5, 0.15)), Vector3.ZERO), Vector3.ONE * 0.105)
			grower.diamond(Transform3D(Basis.from_euler(Vector3(0.9, 0.1, 0.6)), Vector3(0.026, -0.022, 0.01)), Vector3.ONE * 0.06)
		"slab":
			for i: int in 6:
				grower.cube(Transform3D(Basis.from_euler(Vector3(i * 0.7, i * 1.1, 0.4 + i * 0.5)), Vector3(sin(i * 2.0), cos(i * 1.7), sin(i)) * 0.022), Vector3(0.07, 0.022, 0.05) * (1.0 - i * 0.07))
		"spire":
			for i: int in 7:
				var way := Vector3(sin(i * 0.9) * 0.9, cos(i * 2.4), cos(i * 0.9) * 0.9)
				grower.spire(MuseumCrystals.aim(Vector3.ZERO, way, i), 0.013, 0.062, 4 if i % 2 == 0 else 6, 0.9)
