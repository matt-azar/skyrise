class_name MobyTownSnowWhale
extends Prop
## A whale somebody made of snow, and the one white thing on this wharf that moves. It does so
## rarely, and only while nobody looks: it turns, it is nearer the edge, it is gone and there is a
## groove in the snow down to the water. The player can make another, with snowballs or bare hands.
##
## It is never explained or announced.

const PARTS := 5
const EVERY := 20.0
const CHANCE := 0.22
## How it lies at each step: place and yaw in degrees.
const LIES: Array[Vector3] = [Vector3(0, 0, 8), Vector3(0.06, 0.05, -24), Vector3(0.16, 0.2, -58)]

var made := PARTS
## How far it has got. 3 is gone.
var step := 0

var _whale: Node3D
var _pieces: Array[MeshInstance3D] = []
var _heap: MeshInstance3D
var _groove: MeshInstance3D
var _handle: Interactable
var _look: Interactable


func _ready() -> void:
	_whale = pivot(Vector3.ZERO)
	var snowy := "moby_snow_loose"
	var body := BowlingAssembly.new()
	body.ball(Vector3(1.1, 0.5, 0.58), Vector3(0.05, 0.19, 0), snowy, Vector3.ZERO, 20)
	body.ball(Vector3(0.9, 0.14, 0.76), Vector3(0.05, 0.01, 0), snowy, Vector3.ZERO, 14)
	var head := BowlingAssembly.new()
	head.rounded(Vector3(0.6, 0.42, 0.44), 0.17, Vector3(-0.52, 0.24, 0), snowy)
	head.ball(Vector3(0.4, 0.36, 0.42), Vector3(-0.72, 0.27, 0), snowy, Vector3.ZERO, 16)
	head.box(Vector3(0.52, 0.008, 0.02), Vector3(-0.64, 0.115, 0.206), "#5e6f7d r1", Vector3(0, 0, -4))
	head.box(Vector3(0.52, 0.008, 0.02), Vector3(-0.64, 0.115, -0.206), "#5e6f7d r1", Vector3(0, 0, -4))
	var tail := BowlingAssembly.new()
	tail.ball(Vector3(0.72, 0.26, 0.26), Vector3(0.66, 0.17, 0), snowy, Vector3(0, 0, -6), 14)
	for side: float in [-1.0, 1.0]:
		tail.ball(Vector3(0.2, 0.06, 0.34), Vector3(1.02, 0.21, side * 0.14), snowy, Vector3(0, side * 28.0, 0), 12)
		tail.ball(Vector3(0.24, 0.05, 0.14), Vector3(-0.1, 0.06, side * 0.33), snowy, Vector3(0, side * 30.0, 0), 10)
	var eyes := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		eyes.ball(Vector3(0.04, 0.036, 0.025), Vector3(-0.42, 0.21, side * 0.215), "#0e0d0c r0.35", Vector3.ZERO, 10)
	var spout := BowlingAssembly.new()
	for i: int in 6:
		var turn := i * 1.05
		spout.tube([Vector3(-0.7, 0.42, 0), Vector3(-0.71, 0.62, 0), Vector3(-0.71 + sin(turn) * 0.06, 0.74, cos(turn) * 0.06), Vector3(-0.71 + sin(turn) * 0.17, 0.75 + 0.03 * (i % 2), cos(turn) * 0.17)], 0.0045, "#2a211a r0.9", 5)
	for piece: BowlingAssembly in [body, head, tail, eyes, spout]:
		_pieces.append(part(piece.build(), Vector3.ZERO, _whale))
		_pieces.back().visibility_range_end = 0.0
	_heap = part(Shapes.sphere(Vector3(0.9, 0.3, 0.6), Blocks.material(snowy), 14), Vector3(0, 0.04, 0))
	var slide := BowlingAssembly.new()
	slide.rounded(Vector3(0.52, 0.016, 1.0), 0.007, Vector3(0.2, 0.012, 0.42), "#8898a8 r0.95", Vector3(0, 12, 0))
	for side: float in [-1.0, 1.0]:
		slide.rounded(Vector3(0.1, 0.07, 0.98), 0.03, Vector3(0.2 + side * 0.3, 0.02, 0.42), snowy, Vector3(0, 12, 0))
	_groove = part(slide.build(), Vector3.ZERO)
	_look = handle("Look it in the eye", Vector3(0.5, 0.34, 0.6), Vector3(-0.55, 0.24, 0), _stare, _whale)
	_handle = handle("Pat on more snow", Vector3(1.0, 0.4, 0.7), Vector3(0.05, 0.2, 0), _pat)
	var timer := Timer.new()
	timer.wait_time = EVERY
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		if randf() < CHANCE:
			stir())
	add_child(timer)
	remember()
	_show()
	Blocks.light_from_probes(self)


## Moves on by one step, if nobody can see.
func stir() -> bool:
	var ship := Pequod.of(self)
	if made < PARTS or step >= LIES.size() or ship == null:
		return false
	var points: Array[Vector3] = []
	for at: Vector3 in [Vector3(-0.7, 0.4, 0), Vector3(0, 0.45, 0), Vector3(0.9, 0.3, 0), Vector3(0.2, 0.1, 0.6)]:
		points.append(to_global(at))
	if ship.is_any_watched(points):
		return false
	step += 1
	if step >= LIES.size():
		made = 0
		sound("moby_town_plunge", Vector3(0.2, -1.0, 1.2), -14.0, 0.8)
	_show()
	return true


func capture() -> Variant:
	return [made, step]


func restore(state: Variant) -> void:
	made = clampi(int((state as Array)[0]), 0, PARTS)
	step = clampi(int((state as Array)[1]), 0, LIES.size())
	_show()


func struck(_at: Vector3, _speed: Vector3) -> void:
	if made < PARTS:
		_grow()


func _pat(player: Player) -> void:
	if Hands.has(self, "snowball"):
		var held := Hands.of(player).item
		held.data["left"] = int(held.data["left"]) - 1
		if int(held.data["left"]) <= 0:
			Hands.of(player).discard()
		else:
			held.get_child(int(held.data["left"])).queue_free()
	_grow()


func _grow() -> void:
	if step >= LIES.size():
		step = 0
	made = mini(made + 1, PARTS)
	sound("moby_town_pack", Vector3(0, 0.3, 0), -6.0, randf_range(0.92, 1.08))
	if made == PARTS:
		Captions.say(self, "There. A right good one, though it is a sperm.")
	_show()


func _stare(_player: Player) -> void:
	Captions.say(self, ["Coal, and a thumb’s width of snow over it for a lid.", "It is looking at the ship.", "It is looking at the water."][mini(step, 2)])


func _show() -> void:
	var gone := step >= LIES.size()
	_groove.visible = gone
	_heap.visible = made == 0 and not gone or made > 0 and made < 2
	for i: int in PARTS:
		_pieces[i].visible = made > i
	var lie := LIES[mini(step, LIES.size() - 1)] if not gone else Vector3.ZERO
	_whale.position = Vector3(lie.x, 0, lie.y)
	_whale.rotation.y = deg_to_rad(lie.z)
	_look.enabled = made == PARTS
	_handle.enabled = made < PARTS
	_handle.prompt = "Make a whale of the snow" if made == 0 else "Pat on more snow"
