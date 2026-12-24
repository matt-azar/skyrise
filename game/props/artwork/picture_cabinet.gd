extends FramedPicture
## A picture that is the door of a shallow cabinet. Nothing says so, but it
## stands a little too far off the wall.

const DEEP := 0.115
const OPEN := -112.0 # Degrees.
const SECONDS := 0.9
const WOOD := "#4a2c19 r0.45"

## An id in data/documents, propped up inside.
@export var note := "artwork/fair_wind"

var is_open := false

var _door: Node3D
var _edge: Interactable
var _inside: Array[Interactable] = []
var _swing: Tween


func _ready() -> void:
	super()
	_door = pivot(Vector3(-outer.x / 2.0, 0, DEEP))
	for thing: Node3D in [_hung, _station]:
		var at := thing.position
		remove_child(thing)
		_door.add_child(thing)
		thing.position = at + Vector3(outer.x / 2.0, 0, 0)
	# The cabinet, a little smaller than the frame so it can't be seen from in front.
	var box_size := outer - Vector2.ONE * 0.1
	var made := ArtMesh.new()
	made.quad([Vector3(-box_size.x / 2.0, box_size.y / 2.0, 0.004), Vector3(box_size.x / 2.0, box_size.y / 2.0, 0.004),
			Vector3(box_size.x / 2.0, -box_size.y / 2.0, 0.004), Vector3(-box_size.x / 2.0, -box_size.y / 2.0, 0.004)], "#1f4032 r0.95")
	for side: float in [-1.0, 1.0]:
		made.block(Vector3(side * (box_size.x / 2.0 - 0.01), 0, DEEP / 2.0), Vector3(0.02, box_size.y, DEEP), WOOD)
		made.block(Vector3(0, side * (box_size.y / 2.0 - 0.01), DEEP / 2.0), Vector3(box_size.x, 0.02, DEEP), WOOD)
	made.block(Vector3(0, -0.14, DEEP / 2.0), Vector3(box_size.x - 0.04, 0.016, DEEP - 0.012), WOOD)
	part(made.finish(ArtMesh.material("pins")), Vector3.ZERO)
	var back := ArtMesh.new() # Of the picture, seen only once it is swung out.
	back.quad([Vector3(outer.x, outer.y / 2.0, 0), Vector3(0, outer.y / 2.0, 0), Vector3(0, -outer.y / 2.0, 0), Vector3(outer.x, -outer.y / 2.0, 0)], "#7a6248 r0.9")
	part(back.finish(ArtMesh.material("pins")), Vector3.ZERO, _door)
	_fill()
	_edge = handle("Swing the picture out", Vector3(0.09, outer.y, 0.09), Vector3(outer.x - 0.02, 0, 0.05), func(_player: Player) -> void: swing(not is_open), _door)
	remember()
	_settle(false)


func swing(open: bool) -> void:
	sound("cupboard_open" if open else "cupboard_close", Vector3.ZERO, -8.0)
	if open and not is_open:
		Captions.say(self, "Somebody has oiled the hinge.")
	if _swing != null:
		_swing.kill()
	_settle(open)
	_door.rotation.y = 0.0 if open else deg_to_rad(OPEN)
	_swing = create_tween().set_trans(Tween.TRANS_SINE)
	_swing.tween_property(_door, ^"rotation:y", deg_to_rad(OPEN) if open else 0.0, SECONDS)


func capture() -> Dictionary:
	return super().merged({"open": is_open})


func restore(state: Dictionary) -> void:
	super(state)
	_settle(bool(state.get("open", false)))


func _settle(open: bool) -> void:
	is_open = open
	_door.rotation.y = deg_to_rad(OPEN) if open else 0.0
	_edge.prompt = "Swing the picture back" if open else "Swing the picture out"
	_station.enabled = not open
	_station.collision_layer = 0 if open else Interactable.LAYER
	for thing: Interactable in _inside:
		thing.enabled = open
		thing.collision_layer = Interactable.LAYER if open else 0


func _fill() -> void:
	const SHELF := -0.132
	var bottle: Array[Vector2] = [Vector2(0, 0), Vector2(0.036, 0), Vector2(0.038, 0.01), Vector2(0.038, 0.17), Vector2(0.03, 0.2),
			Vector2(0.014, 0.225), Vector2(0.013, 0.275), Vector2(0.016, 0.277), Vector2(0.016, 0.295), Vector2(0, 0.295)]
	lathe(bottle, Vector3(-0.2, SHELF, 0.058), "#3a1d0c r0.12")
	cylinder(0.0172, 0.03, Vector3(-0.2, SHELF + 0.283, 0.058), "#7d1f1a r0.35") # Sealing wax.
	cylinder(0.0384, 0.07, Vector3(-0.2, SHELF + 0.095, 0.058), "#e4d8b8 r0.8")
	var glass: Array[Vector2] = [Vector2(0, 0), Vector2(0.032, 0), Vector2(0.036, 0.085), Vector2(0.033, 0.085), Vector2(0.03, 0.014), Vector2(0, 0.014)]
	for x: float in [-0.07, 0.02]:
		lathe(glass, Vector3(x, SHELF, 0.058), "#cfdcdc r0.05 a0.35")
	_inside.append(handle("Look at the bottle", Vector3(0.1, 0.3, 0.1), Vector3(-0.2, SHELF + 0.15, 0.06), func(_player: Player) -> void:
		sound("clink", Vector3(-0.2, 0, 0), -14.0)
		Captions.say(self, "Whiskey, never opened. The dust on it has been wiped away.")))
	_inside.append(handle("Tap a glass", Vector3(0.18, 0.1, 0.1), Vector3(-0.025, SHELF + 0.05, 0.06), func(_player: Player) -> void:
		sound("clink", Vector3(0, SHELF, 0), -8.0, randf_range(1.1, 1.3))))
	var card := Document.new()
	card.name = "Card"
	card.text = note
	card.lying = false
	add_child(card)
	card.position = Vector3(0.24, SHELF + 0.075, 0.05)
	card.rotation.x = -0.18
	_inside.append(card)
