class_name LullCellarSkewer
extends Prop
## A rail of hooks with hams on it, and one meat skewer. The skewer opens the wall beside it.

const ID := &"jazz_cellar_skewer"
const HOOK := Vector3(0.42, 1.52, 0.09)

var _skewer: Node3D
var _handle: Interactable
var _hams: Array[Node3D] = []


func _ready() -> void:
	_skewer = pivot(HOOK)
	part(mesh(), Vector3.ZERO, _skewer)
	_handle = handle("Take the skewer", Vector3(0.14, 0.46, 0.12), HOOK + Vector3(0, -0.17, 0.02), func(player: Player) -> void:
		if Hands.has(self, String(ID)):
			Hands.of(player).discard()
			_skewer.show()
			_handle.prompt = "Take the skewer"
		else: # Another is behind it if this one was left somewhere.
			_skewer.hide()
			_handle.prompt = "Hang the skewer back"
			Hands.of(player).take(_held())
		sound("jazz_cellar_skewer", HOOK, -10.0))
	for i: int in 3:
		var at := Vector3(-0.42 + i * 0.27, 1.66, 0.09)
		var ham := pivot(at)
		var weld := BowlingAssembly.new()
		weld.tube([Vector3(0, 0.0, 0), Vector3(0, -0.06, 0.0), Vector3(0.018, -0.075, 0), Vector3(0, -0.09, 0)], 0.0035, "#8d9296 r0.35 m0.8", 6)
		var skin: String = ["#7a4428 r0.6", "#8a5433 r0.55", "#6d3c26 r0.65"][i]
		weld.lathe([Vector2(0, -0.5 + i * 0.03), Vector2(0.055, -0.485 + i * 0.03), Vector2(0.092, -0.42), Vector2(0.09, -0.34), Vector2(0.055, -0.24), Vector2(0.025, -0.16), Vector2(0.02, -0.11), Vector2(0.028, -0.09), Vector2(0, -0.08)], Vector3.ZERO, skin, Vector3.ZERO, 16)
		for j: int in 5: # The net.
			weld.lathe([Vector2(0.0, 0), Vector2([0.06, 0.094, 0.09, 0.066, 0.04][j] as float + 0.0025, 0.0), Vector2([0.06, 0.094, 0.09, 0.066, 0.04][j] as float + 0.0025, 0.003), Vector2(0, 0.003)], Vector3(0, -0.47 + j * 0.065, 0), "#d8c9a4 r0.95", Vector3.ZERO, 16)
		part(weld.build(), Vector3.ZERO, ham)
		_hams.append(ham)
		handle("Push the ham", Vector3(0.2, 0.44, 0.2), at + Vector3(0, -0.28, 0), _swing.bind(ham))


func _swing(_player: Player, ham: Node3D) -> void:
	sound("jazz_cellar_hook", ham.position, -12.0, randf_range(0.9, 1.1))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	for angle: float in [0.3, -0.24, 0.17, -0.1, 0.05, 0.0]:
		tween.tween_property(ham, ^"rotation:z", angle, 0.42)


static func mesh() -> Mesh:
	var weld := BowlingAssembly.new()
	var ring: Array[Vector3] = []
	for i: int in 13:
		ring.append(Vector3(sin(TAU * i / 12.0) * 0.02, -0.02 + cos(TAU * i / 12.0) * 0.02, 0))
	weld.tube(ring, 0.0028, "#c9c8c4 r0.25 m1", 6)
	weld.lathe([Vector2(0, -0.36), Vector2(0.0032, -0.33), Vector2(0.0036, -0.04), Vector2(0, -0.038)], Vector3.ZERO, "#c9c8c4 r0.25 m1", Vector3.ZERO, 8)
	return weld.build()


func _held() -> Held:
	var item := Held.new(ID, "Meat skewer", Vector3(0.04, 0.02, 0.36))
	var lying := Node3D.new()
	lying.rotation.x = PI / 2.0 + 0.0
	lying.position = Vector3(0, 0.01, 0.18)
	item.add_child(lying)
	Blocks.add_mesh(lying, "Skewer", mesh(), Vector3.ZERO)
	item.pose = Transform3D(Basis.from_euler(Vector3(0.25, 0.15, 0)), Vector3(0.17, -0.2, -0.42))
	item.verb = "Consider it"
	item.on_use = func(player: Player) -> void: Captions.say(player, "Eighteen inches of steel, for hams. One end is worn bright, and not by ham.")
	return item
