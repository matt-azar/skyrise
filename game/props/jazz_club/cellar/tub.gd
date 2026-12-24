class_name LullCellarTub
extends Prop
## The bathtub from 1931, still full. There is a ladle to drink from.

const LADLE := &"jazz_cellar_ladle"
const TASTES: Array[String] = [
	"It is strong and oily, and tastes of juniper and lemon.",
	"It burns less the second time.",
]

var ladles := 0

var _ladle: Node3D
var _surface: MeshInstance3D
var _berries: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var oval := Vector2(0.775, 0.35)
	var outside := PackedVector2Array([Vector2(0, 0.16), Vector2(0.6, 0.17), Vector2(0.72, 0.2), Vector2(0.82, 0.26), Vector2(0.89, 0.35), Vector2(0.94, 0.45), Vector2(0.98, 0.55), Vector2(1.01, 0.62)])
	var inside := PackedVector2Array([Vector2(0.98, 0.62), Vector2(0.95, 0.55), Vector2(0.91, 0.45), Vector2(0.86, 0.35), Vector2(0.79, 0.27), Vector2(0.69, 0.215), Vector2(0.58, 0.19), Vector2(0, 0.18)])
	part(Shapes.lathe(outside, Blocks.material("#e2dccb r0.35"), 40, oval), Vector3.ZERO)
	part(Shapes.lathe(inside, Blocks.material("#efe9da r0.22"), 40, oval), Vector3.ZERO)
	_surface = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.5, 0), Vector2(0, 0.0005)]), Blocks.material("#b9cfc6 r0.03 a0.55"), 32, Vector2(1.4, 0.635)), Vector3(0, 0.46, 0))
	_berries = pivot(Vector3(0, 0.464, 0))
	var weld := BowlingAssembly.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 6
	for i: int in 60:
		var a := dice.randf() * TAU
		var out := sqrt(dice.randf()) * 0.9
		weld.ball(Vector3.ONE * 0.011, Vector3(cos(a) * out * 0.66, 0, sin(a) * out * 0.27), "#2c3350 r0.5", Vector3.ZERO, 6)
	for i: int in 3:
		weld.cylinder(0.036, 0.005, Vector3(-0.3 + i * 0.27, 0.001, 0.07 - (i % 2) * 0.14), "#e0b93c r0.5", Vector3(4, 0, 3), 16)
		weld.cylinder(0.03, 0.0056, Vector3(-0.3 + i * 0.27, 0.0012, 0.07 - (i % 2) * 0.14), "#f0dd8c r0.4", Vector3(4, 0, 3), 16)
	part(weld.build(), Vector3.ZERO, _berries)
	_ladle = pivot(Vector3(0.42, 0.5, 0.05))
	_ladle.rotation = Vector3(0, 0.3, -0.5)
	part(_mesh(), Vector3.ZERO, _ladle)
	_handle = handle("Take the ladle", Vector3(1.5, 0.3, 0.62), Vector3(0, 0.56, 0), _use)


func _use(player: Player) -> void:
	var item := Hands.of(player).item
	sound("jazz_cellar_slosh", Vector3(0, 0.5, 0), -8.0, randf_range(0.9, 1.1))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	for angle: float in [0.06, -0.05, 0.03, 0.0]:
		tween.tween_property(_berries, ^"rotation:y", angle, 0.5)
	if item != null and item.id == LADLE:
		if item.verb.is_empty():
			_fill(item, player)
		else:
			Hands.of(player).discard()
			_ladle.show()
			_handle.prompt = "Take the ladle"
		return
	_ladle.hide()
	var made := Held.new(LADLE, "Ladle", Vector3(0.1, 0.06, 0.3))
	made.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0.15, 0)), Vector3(0.14, -0.27, -0.45))
	var look := Node3D.new()
	look.rotation.x = 0.9
	made.add_child(look)
	Blocks.add_mesh(look, "Ladle", _mesh(), Vector3.ZERO)
	var drink := Blocks.add_mesh(look, "Drink", Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.04, 0), Vector2(0, 0.0005)]), Blocks.material("#cfe0d8 r0.03 a0.7"), 16), Vector3(0, -0.008, 0))
	drink.name = "Drink"
	made.set_meta(&"drink", drink)
	Hands.of(player).take(made)
	_fill(made, player)


func _fill(item: Held, player: Player) -> void:
	item.title = "Ladle of gin"
	item.verb = "Drink"
	(item.get_meta(&"drink") as Node3D).show()
	_handle.prompt = "Put the ladle back"
	item.on_use = func(by: Player) -> void:
		if item.verb.is_empty():
			return
		Sounds.play(by.camera, "bowling_bar_sip", Vector3(0, -0.1, -0.3), -10.0)
		Captions.say(by, TASTES[mini(ladles, TASTES.size() - 1)])
		ladles += 1
		item.verb = ""
		item.title = "Ladle"
		(item.get_meta(&"drink") as Node3D).hide()
		_handle.prompt = "Fill the ladle"
		Hands.of(by).describe()
	Hands.of(player).describe()


static func _mesh() -> Mesh:
	var weld := BowlingAssembly.new()
	var steel := "#c9c8c4 r0.25 m0.95"
	weld.lathe([Vector2(0, -0.045), Vector2(0.026, -0.038), Vector2(0.043, -0.012), Vector2(0.046, 0.002), Vector2(0.043, 0.002)], Vector3.ZERO, steel, Vector3.ZERO, 18)
	weld.lathe([Vector2(0.043, 0.002), Vector2(0.04, -0.012), Vector2(0.024, -0.034), Vector2(0, -0.041)], Vector3.ZERO, "#a9a8a4 r0.3 m0.95", Vector3.ZERO, 18)
	weld.tube([Vector3(0, 0, 0.044), Vector3(0, 0.1, 0.056), Vector3(0, 0.29, 0.062), Vector3(0, 0.32, 0.05), Vector3(0, 0.31, 0.035)], 0.0045, steel, 7)
	return weld.build()


func capture() -> Variant:
	return ladles


func restore(state: Variant) -> void:
	ladles = int(state)
