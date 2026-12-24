extends Prop
## A carton on a shelf. Take it down, open it, and take out what is inside.

## A key in "stock" in data/lobby.json.
@export var contents := "bulbs"

const SIZE := Vector3(0.42, 0.28, 0.32)

var _shown: Node3D
var _handle: Interactable


func _ready() -> void:
	_shown = pivot(Vector3.ZERO)
	_carton(_shown, false)
	# Reaches past the front of the shelf, which is solid.
	_handle = handle("Take down box: " + String(_stock().label).to_lower(), Vector3(SIZE.x, SIZE.y, 0.34), Vector3(0, SIZE.y / 2.0, 0.12), _take)


func _stock() -> Dictionary:
	return Lobby.data().stock[contents]


func _take(player: Player) -> void:
	_shown.hide()
	_handle.enabled = false
	sound("mop_swish", Vector3(0, 0.1, 0.2), -10.0, 0.7)
	var held := Held.new(&"carton", "Box: " + String(_stock().label).to_lower(), SIZE)
	_carton(held, false)
	held.mass = float(_stock().kilos)
	held.verb = "Open"
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.0, -0.5, -0.62))
	held.on_use = _open.bind(held)
	Hands.of(player).take(held)


func _open(by: Player, held: Held) -> void:
	for old: Node in held.get_children():
		held.remove_child(old)
		old.queue_free()
	_carton(held, true)
	Blocks.light_from_probes(held)
	Sounds.play(by, "carton_open", Vector3(0, 1.2, 0), -6.0)
	Captions.say(by, _stock().inside)
	held.verb = "Take one"
	held.on_use = func(player: Player) -> void:
		Sounds.play(player, "page", Vector3(0, 1.2, 0), -12.0)
		Hands.of(player).take(_one()) # The box goes down on the floor, still open.
	Hands.of(by).describe()


## Loose parts are only made once it is open.
func _carton(parent: Node3D, open: bool) -> void:
	var wall := 0.006
	var middle := SIZE.y / 2.0
	if not open:
		rounded(SIZE, 0.004, Vector3(0, middle, 0), Lobby.CARD, parent)
		box(Vector3(0.05, 0.001, SIZE.z + 0.001), Vector3(0, SIZE.y + 0.0005, 0), "#c8b080 r0.4", parent)
		box(Vector3(0.05, 0.06, 0.001), Vector3(0, SIZE.y - 0.03, SIZE.z / 2.0 + 0.0008), "#c8b080 r0.4", parent)
	else:
		box(Vector3(SIZE.x, wall, SIZE.z), Vector3(0, wall / 2.0, 0), Lobby.CARD, parent)
		for side: float in [-1.0, 1.0]:
			box(Vector3(wall, SIZE.y, SIZE.z), Vector3(side * (SIZE.x - wall) / 2.0, middle, 0), Lobby.CARD, parent)
			box(Vector3(SIZE.x, SIZE.y, wall), Vector3(0, middle, side * (SIZE.z - wall) / 2.0), Lobby.CARD, parent)
			var flap := box(Vector3(SIZE.x * 0.48, wall / 2.0, SIZE.z), Vector3(side * SIZE.x * 0.71, SIZE.y - 0.045, 0), Lobby.CARD, parent)
			flap.rotation.z = -side * 0.45
	Lobby.merge(parent)
	words(_stock().label, 0.035, Vector3(0, middle + 0.02, SIZE.z / 2.0 + 0.0015), Color("2a2018"), "typed", parent)
	words("SKYRISE BUILDING SERVICES", 0.013, Vector3(0, middle - 0.03, SIZE.z / 2.0 + 0.0015), Color("2a2018"), "sign", parent)
	if open:
		for i: int in 12:
			var thing := _look(parent)
			thing.position = Vector3((i % 4 - 1.5) * SIZE.x * 0.2, SIZE.y - 0.1, (i / 4 - 1) * SIZE.z * 0.26)
			thing.rotation.y = i * 2.4


func _one() -> Held:
	var held := Held.new(StringName(contents), _stock().one, Vector3(0.07, 0.05, 0.07))
	_look(held)
	held.mass = 0.05
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0.06, -0.1, -0.28))
	held.verb = "Look closer"
	held.on_use = func(by: Player) -> void: Captions.say(by, _stock().about)
	return held


func _look(parent: Node3D) -> Node3D:
	var root := pivot(Vector3.ZERO, parent)
	match contents:
		"bulbs":
			lathe([Vector2(0, 0), Vector2(0.011, 0.002), Vector2(0.0125, 0.022), Vector2(0.016, 0.03), Vector2(0.029, 0.055), Vector2(0.028, 0.072), Vector2(0.016, 0.087), Vector2(0, 0.091)], Vector3.ZERO, "#f0ead8 r0.15", root)
			cylinder(0.0132, 0.02, Vector3(0, 0.012, 0), Lobby.BRASS, root)
		"buttons":
			lathe([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.018, 0.008), Vector2(0.015, 0.012), Vector2(0, 0.012)], Vector3.ZERO, Lobby.STEEL, root)
			words("13", 0.016, Vector3(0, 0.0125, 0), Color("1c1c1c"), "sign", root).rotation.x = -PI / 2.0
		"polish":
			cylinder(0.033, 0.034, Vector3(0, 0.017, 0), Lobby.GREEN, root)
			cylinder(0.034, 0.01, Vector3(0, 0.037, 0), Lobby.BRASS, root)
			words("GLEAM", 0.014, Vector3(0, 0.0425, 0), Color("1c160c"), "script", root).rotation.x = -PI / 2.0
		"letters":
			box(Vector3(0.03, 0.004, 0.04), Vector3(0, 0.002, 0), "#1a1a1a r0.6", root)
			words("SKYRISE"[randi() % 7], 0.034, Vector3(0, 0.0045, 0), Color("ece4cf"), "sign", root).rotation.x = -PI / 2.0
		_: # Bellhop's caps.
			cylinder(0.035, 0.028, Vector3(0, 0.014, 0), "#1d6b4a r0.85", root)
			cylinder(0.0355, 0.006, Vector3(0, 0.006, 0), Lobby.BRASS, root)
	return root
