class_name RestKitchenBoard
extends RestKitchenWork
## The chopping board. The knife follows the hand and cuts where it falls, so the slices
## are as even as the player is. Odile has views on that. What is cut goes in the bowl,
## and the bowl can go in the stock pot.

const BOARD := Vector3(0.28, 0.9, 0.08)
const FACE := 0.93
const BOWL := Vector3(0.86, 0.902, 0.02)
const KEPT := 8

## Name, length, outside and inside paints, and outlines as [part of the length, radius].
const GREENS: Array[Dictionary] = [
	{"name": "Carrot", "long": 0.2, "out": "#d9722a r0.5", "in": "#ee9340 r0.45", "core": "#f3b054 r0.45", "shape": [[0.0, 0.021], [0.06, 0.0235], [0.8, 0.012], [1.0, 0.004]]},
	{"name": "Leek", "long": 0.24, "out": "#dfe5b8 r0.45", "in": "#f1f3d8 r0.4", "core": "#cfdc8c r0.5", "shape": [[0.0, 0.021], [0.5, 0.02], [1.0, 0.023]]},
	{"name": "Cucumber", "long": 0.26, "out": "#2f5c2a r0.4", "in": "#dbe8b4 r0.25", "core": "#c6db96 r0.2", "shape": [[0.0, 0.012], [0.06, 0.023], [0.9, 0.024], [1.0, 0.012]]},
	{"name": "Potato", "long": 0.12, "out": "#c79f64 r0.8", "in": "#f3e6b8 r0.4", "core": "#f0e0a8 r0.4", "shape": [[0.0, 0.01], [0.15, 0.027], [0.5, 0.033], [0.85, 0.027], [1.0, 0.01]]},
]

var green := 0
## Where it has been cut, in meters from its left end.
var cuts: Array[float] = []
## How many slices wait in the bowl.
var bowl := 0

var _pieces: Array[Node3D] = []
var _spans: Array[Vector2] = []
var _knife: Node3D
var _in_bowl: Node3D
var _chop := 1.0
var _busy := false


func _ready() -> void:
	remember()
	top = FACE
	reach = Rect2(-1.1, -0.2, 2.2, 0.5)
	part(RestKitchen.kept("board", func() -> Mesh:
		return RestKitchen.join([[RestKitchen.block(Vector3(0.5, 0.03, 0.32), "#b98a54 r0.7", 0.008), Vector3(0, 0.015, 0)], [RestKitchen.block(Vector3(0.03, 0.031, 0.322), "#8a5f34 r0.7"), Vector3(-0.2, 0.015, 0)], [RestKitchen.block(Vector3(0.03, 0.031, 0.322), "#8a5f34 r0.7"), Vector3(0.2, 0.015, 0)]])), BOARD)
	part(RestKitchen.turned([0, 0, 0.05, 0, 0.055, 0.01, 0.1, 0.06, 0.115, 0.09, 0.11, 0.09, 0.094, 0.062, 0.045, 0.016, 0, 0.014], RestKitchen.CHINA, 24), BOWL)
	_in_bowl = pivot(BOWL)
	_knife = pivot(BOARD + Vector3(0, 0.04, -0.13))
	part(RestKitchen.kept("chef_knife", knife_mesh), Vector3.ZERO, _knife)
	open_station("Chop", Vector3(1.4, 0.3, 0.55), Vector3(-0.08, 1.06, 0.08), Vector3(0.26, 1.52, 0.62), Vector3(0.24, 0.92, 0.04), 52.0)
	thing("basket", "", Vector3(-0.95, 0.98, 0.0), 0.2)
	thing("near_basket", "", Vector3(-0.2, 0.93, 0.05), 0.12)
	thing("bowl", "", BOWL + Vector3(0, 0.05, 0), 0.13)
	handle("Bowl of vegetables", Vector3(0.24, 0.16, 0.24), BOWL + Vector3(0, 0.08, 0.14), _use_bowl)
	Blocks.light_from_probes(self)
	_lay()


func capture() -> Variant:
	return {"green": green, "cuts": cuts, "bowl": bowl}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	green = clampi(int(was.get("green", 0)), 0, GREENS.size() - 1)
	cuts.assign((was.get("cuts", []) as Array).map(func(at: float) -> float: return float(at)))
	bowl = int(was.get("bowl", 0))
	_lay()


## The blade lies along Z, its edge down at the origin and its point away.
static func knife_mesh() -> Mesh:
	var blade := Shapes.prism(PackedVector2Array([Vector2(-0.1, 0.0), Vector2(-0.1, 0.045), Vector2(0.06, 0.04), Vector2(0.14, 0.012), Vector2(0.15, 0.004), Vector2(0.08, 0.0)]), 0.0018, Blocks.material(RestKitchen.STEEL))
	return RestKitchen.join([[blade, RestKitchen.turn(Vector3(0, 90, 0))], [RestKitchen.block(Vector3(0.018, 0.026, 0.115), "#241812 r0.5", 0.008), Vector3(0, 0.032, 0.158)], [RestKitchen.block(Vector3(0.02, 0.03, 0.012), RestKitchen.BRASS), Vector3(0, 0.03, 0.102)]])


func _begin() -> void:
	work.say_hint("Click to cut where the knife is.  The bowl takes the slices      [Q]  Step back")


func _end() -> void:
	_knife.position = BOARD + Vector3(0, 0.04, -0.13)
	_knife.rotation = Vector3(0, 0, PI / 2.0)


func _offers(id: String) -> String:
	if _busy:
		return ""
	match id:
		"near_basket", "basket":
			return "Another vegetable"
		"bowl":
			return "Scrape them in" if cuts.size() >= 2 else ""
	return ""


func _click(id: String) -> void:
	if _busy:
		return
	if id in ["basket", "near_basket"]:
		_next()
	elif id == "bowl" and cuts.size() >= 2:
		scrape()
	elif absf(hand.x - BOARD.x) < 0.24:
		_chop = 0.0
		cut(hand.x)


## Brings the knife down at x, from the prop's origin.
func cut(x: float) -> void:
	sound("restaurant_kitchen_knife", Vector3(x, FACE, 0.05), -6.0, randf_range(0.94, 1.08))
	for i: int in _pieces.size():
		var left := _pieces[i].position.x
		var span := _spans[i]
		var at := x - left
		if at > 0.0015 and at < span.y - span.x - 0.0015:
			cuts.append(span.x + at)
			cuts.sort()
			_lay()
			return


## Adds the slices to the bowl, with a word about how even they are.
func scrape() -> void:
	_busy = true
	var widths: Array[float] = []
	for span: Vector2 in _spans:
		widths.append(span.y - span.x)
	var middle := 0.0
	for width: float in widths:
		middle += width / widths.size()
	var uneven := 0.0
	for width: float in widths:
		uneven += absf(width - middle) / middle / widths.size()
	var count := widths.size()
	sound("hotel_wipe", BOARD, -14.0, 1.3)
	var sweep := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i: int in _pieces.size():
		sweep.tween_property(_pieces[i], "position", BOWL + Vector3(-0.02 + 0.03 * sin(i * 2.4), 0.07, 0.03 * cos(i * 2.4)), 0.35 + 0.02 * i)
	await sweep.finished
	bowl = mini(bowl + count, 60)
	cuts.clear()
	green = (green + 1) % GREENS.size()
	_busy = false
	_lay()
	Captions.say(self, "%d slices. " % count + ("Odile: “These could be sold as coins.”" if uneven < 0.14 and count > 5 else "Odile: “A family. You can see that they are related.”" if uneven < 0.35 else "Odile: “No two alike. Like snow, or excuses.”" if count > 4 else "Odile: “Those are not slices. Those are halves with ambition.”"), 5.0)


func _next() -> void:
	cuts.clear()
	green = (green + 1) % GREENS.size()
	sound("splat", BOARD, -20.0, 1.5)
	_lay()


func _use_bowl(player: Player) -> void:
	if bowl <= 0:
		Captions.say(self, "Empty. The board is right beside it.")
		return
	var held := Held.new(&"chopped", "Chopped vegetables", Vector3(0.22, 0.1, 0.22))
	held.data = {"count": bowl}
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0.12, -0.32, -0.5))
	var dish := MeshInstance3D.new()
	dish.mesh = RestKitchen.turned([0, 0, 0.05, 0, 0.055, 0.01, 0.1, 0.06, 0.112, 0.085, 0.107, 0.085, 0.094, 0.062, 0, 0.055], RestKitchen.CHINA, 20)
	held.add_child(dish)
	fill(held, bowl)
	bowl = 0
	sound("hotel_china", BOWL, -12.0)
	_lay()
	Hands.of(player).take(held)


## Slices heaped in a bowl.
static func fill(root: Node3D, count: int) -> void:
	for i: int in mini(ceili(count / 2.0), 22):
		var paints: Dictionary = GREENS[i % GREENS.size()]
		var slice := MeshInstance3D.new()
		slice.mesh = Blocks.cylinder_mesh(Vector3(0.036, 0.005, 0.036), paints["in"])
		slice.position = Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.0165 * sqrt(float(i)) + Vector3(0, 0.062 + 0.004 * (i % 4), 0)
		slice.rotation = Vector3(sin(i * 1.7) * 0.5, i, cos(i * 2.1) * 0.5)
		slice.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		root.add_child(slice)


## Draws the vegetable as the pieces that its cuts leave.
func _lay() -> void:
	for old: Node3D in _pieces:
		old.queue_free()
	_pieces.clear()
	_spans.clear()
	var paints := GREENS[green]
	var long: float = paints.long
	var edges: Array[float] = [0.0]
	edges.append_array(cuts)
	edges.append(long)
	var start := BOARD.x - long / 2.0
	for i: int in edges.size() - 1:
		var span := Vector2(edges[i], edges[i + 1])
		var node := pivot(Vector3(start + span.x + (i - (edges.size() - 2) / 2.0) * 0.0035, FACE, BOARD.z))
		_spans.append(span)
		_pieces.append(node)
		_draw_piece(node, paints, span, i)
	for old: Node in _in_bowl.get_children():
		old.queue_free()
	if bowl > 0:
		fill(_in_bowl, bowl)


func _draw_piece(node: Node3D, paints: Dictionary, span: Vector2, i: int) -> void:
	var long: float = paints.long
	var outline := PackedVector2Array()
	var steps := maxi(ceili((span.y - span.x) / long * 10.0), 1)
	for k: int in steps + 1:
		var at := lerpf(span.x, span.y, k / float(steps))
		outline.append(Vector2(_radius(paints.shape, at / long), at - span.x))
	var lying := pivot(Vector3.ZERO, node)
	var fat := maxf(outline[0].x, outline[-1].x)
	lying.position.y = fat
	lying.rotation.z = -PI / 2.0 # Along X, from its left end.
	var skin := part(Shapes.lathe(outline, Blocks.material(paints.out), 18), Vector3.ZERO, lying)
	skin.visibility_range_end = 0.0
	for end: int in 2:
		var r := outline[0 if end == 0 else -1].x
		var y := 0.0 if end == 0 else span.y - span.x
		for ring: Array in [[r * 0.985, 0.0003, paints["in"]], [r * 0.45, 0.0006, paints.core]]:
			part(Blocks.cylinder_mesh(Vector3(ring[0] * 2.0, 0.0008, ring[0] * 2.0), ring[2]), Vector3(0, y + (float(ring[1]) if end == 1 else -float(ring[1])), 0), lying)
	if span.y - span.x < 0.011 and i % 3 != 0: # Thin ones lean on their neighbors.
		node.rotation.z = -0.22 - 0.1 * (i % 2)


static func _radius(shape: Array, at: float) -> float:
	for i: int in shape.size() - 1:
		if at <= float(shape[i + 1][0]):
			return lerpf(shape[i][1], shape[i + 1][1], smoothstep(shape[i][0], shape[i + 1][0], at) if i == 0 else inverse_lerp(shape[i][0], shape[i + 1][0], at))
	return shape[-1][1]


func _work(delta: float) -> void:
	_chop = minf(_chop + delta * 7.0, 1.0)
	var over := absf(hand.x - BOARD.x) < 0.26
	var up := 0.06 - 0.058 * sin(_chop * PI) if _chop < 1.0 else 0.06
	_knife.rotation = Vector3(-0.12 * (up / 0.06), 0, 0)
	_knife.position = Vector3(clampf(hand.x, BOARD.x - 0.25, BOARD.x + 0.25), FACE + up, BOARD.z) if over else BOARD + Vector3(0, 0.04, -0.13)
	if not over:
		_knife.rotation = Vector3(0, 0, PI / 2.0)
