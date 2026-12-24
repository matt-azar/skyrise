class_name RestDiningFolding
extends Prop
## A board for folding napkins. A corner is dragged like real cloth: the crease falls
## halfway between where the corner was and where it is now. Four folds are known here,
## and samples of them stand along the back.

const TOP := 0.766
const SIZE := 0.34 # Of the square of linen.
const MIDDLE := Vector2(-0.02, 0.05)
const LAYER := 0.0011
const NEAR := 0.05 # How close a corner must come to its place.
const GRAB := 0.06
const PLATE_AT := Vector3(0.48, 0.767, 0.0)
const HEM := 0.03 # Of the square, from its edge to the blue line.
const LINE := 0.005
## Each step is the words, and then either where a corner goes from and to on a square 1
## wide, or "turn" to turn it over, or "stand" to finish. "last" moves only what the
## step before it moved, and "under" folds away from the player.
const STEPS: Dictionary[String, Array] = {
	"mitre": [
		["Fold it in half, near edge to far edge.", Vector2(0, -0.5), Vector2(0, 0.5)],
		["Bring the far right corner to the middle of the near edge.", Vector2(0.5, 0.5), Vector2(0, 0)],
		["Bring the near left corner to the middle of the far edge.", Vector2(-0.5, 0), Vector2(0, 0.5)],
		["Turn it over.", "turn"],
		["Fold it once more, along its length.", Vector2(0.25, 0.25), Vector2(0, 0.5)],
		["Open it below, tuck in the ends, and stand it up.", "stand"],
	],
	"fan": [
		["Fold a strip over from the right.", Vector2(0.5, 0), Vector2(0.3, 0)],
		["And the next one under.", Vector2(0.4, 0), Vector2(0.2, 0), "under"],
		["Over again. Keep them even.", Vector2(0.3, 0), Vector2(0.1, 0)],
		["Under.", Vector2(0.2, 0), Vector2(0, 0), "under"],
		["Over, for the last time.", Vector2(0.1, 0), Vector2(-0.1, 0)],
		["Fold the whole strip in half.", Vector2(-0.2, 0.5), Vector2(-0.2, -0.5)],
		["Prop up the tail and let go of the pleats.", "stand"],
	],
	"lily": [
		["Fold it corner to corner.", Vector2(0, -0.707), Vector2(0, 0.707)],
		["Bring the right corner up to the point.", Vector2(0.707, 0), Vector2(0, 0.707)],
		["And the left one to meet it.", Vector2(-0.707, 0), Vector2(0, 0.707)],
		["Fold the near point up.", Vector2(0, 0), Vector2(0, 0.46)],
		["And its tip back down.", Vector2(0, 0.46), Vector2(0, 0.03), "last"],
		["Tuck the sides together behind, and turn the petals out.", "stand"],
	],
	"swan": [
		["Bring the far corner to the middle line.", Vector2(0, 0.707), Vector2(0.293, 0)],
		["And the near corner to meet it.", Vector2(0, -0.707), Vector2(0.293, 0)],
		["Once more from the far side, narrower.", Vector2(0.293, 0.414), Vector2(0.375, 0)],
		["And from the near side.", Vector2(0.293, -0.414), Vector2(0.375, 0)],
		["Fold the thin end across. That is the neck.", Vector2(-0.707, 0), Vector2(0.36, 0)],
		["Fold its tip back. That is the beak.", Vector2(0.36, 0), Vector2(0.18, 0), "last"],
		["Fold the back closed and lift the neck.", "stand"],
	],
}
const TURNED: Array[String] = ["lily", "swan"] # They start with a corner toward the player.

## One layer of cloth: its corners, whether its right side is up, the pieces of the blue
## line on it, and whether the last fold moved it.
class Leaf:
	var corners := PackedVector2Array()
	var lines: Array[PackedVector2Array] = []
	var up := true
	var moved := false

var kind := "" # What is being folded.
var step := 0
var made := "" # What stands on the plate.
var quality := 1.0

var _station: PropStation
var _leaves: Array[Leaf] = []
var _cloth: MeshInstance3D
var _grip: Node3D
var _target: Node3D
var _drag := false
var _corner := Vector2.ZERO
var _by_key := 0.0
var _misses: Array[float] = []
var _samples: Dictionary[String, Node3D] = {}
var _chosen := "mitre"
var _card: Label3D
var _heading: Label3D
var _result: MeshInstance3D
var _take: Interactable
var _busy := false


func _ready() -> void:
	remember()
	_cloth = part(null, Vector3(MIDDLE.x, TOP, MIDDLE.y))
	_grip = _ring(0.017, "#c79a3c r0.4 g0.7")
	_target = _ring(0.012, "#2f9aa0 r0.4 g0.9")
	var ids := STEPS.keys()
	for i: int in ids.size():
		var stand := pivot(Vector3(-0.24 + 0.15 * i, 0.765, -0.245))
		cylinder(0.05, 0.008, Vector3(0, 0.002, 0), "rest_wood_loose", stand)
		part(RestDiningCloth.napkin(ids[i]), Vector3(0, 0.006, 0), stand).scale = Vector3.ONE * 0.62
		_samples[ids[i]] = stand
	await FloorManager.breathe(self)
	var card := pivot(Vector3(0.47, 0.885, -0.23))
	card.rotation = Vector3(-0.3, -0.18, 0)
	rounded(Vector3(0.32, 0.24, 0.01), 0.004, Vector3.ZERO, "rest_wood_loose", card)
	box(Vector3(0.3, 0.22, 0.003), Vector3(0, 0, 0.005), "#efe8d6 r0.8", card)
	_heading = words("", 0.036, Vector3(0, 0.078, 0.0075), Color("14565c"), "script", card)
	_card = words("", 0.0215, Vector3(0, -0.024, 0.0075), Color("1d1a18"), "serif", card)
	_card.width = 0.28 / _card.pixel_size
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result = part(null, PLATE_AT)
	_station = station("Fold a napkin", "", Vector3(0.86, 0.2, 0.6), Vector3(-0.2, 0.8, 0), Vector3(0.06, 1.42, 0.62), Vector3(0.06, 0.76, -0.02))
	_station.wants_mouse = true
	_station.field_of_view = 60.0
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	_take = handle("", Vector3(0.24, 0.18, 0.24), PLATE_AT + Vector3.UP * 0.08, _use_plate)
	set_process(false)
	Blocks.light_from_probes(self)
	_show()


func _ring(radius: float, paint: String) -> Node3D:
	var node := pivot(Vector3.ZERO)
	var path: Array[Vector3] = []
	for i: int in 25:
		path.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * radius)
	tube(path, 0.002, paint, node)
	node.hide()
	return node


# --- Cloth


## Folds everything on one side of the line halfway between `from` and `to`.
func _folded(leaves: Array[Leaf], from: Vector2, to: Vector2, how := "") -> Array[Leaf]:
	var out: Array[Leaf] = []
	var flaps: Array[Leaf] = []
	if from.distance_to(to) < 0.001:
		return leaves
	var normal := (from - to).normalized()
	var middle := (from + to) / 2.0
	for leaf: Leaf in leaves:
		if how == "last" and not leaf.moved:
			out.append(_copy(leaf, false))
			continue
		var still := _cut(leaf, middle, -normal)
		if still.corners.size() > 2:
			out.append(still)
		var flap := _cut(leaf, middle, normal)
		if flap.corners.size() > 2:
			for i: int in flap.corners.size():
				flap.corners[i] = _mirrored(flap.corners[i], middle, normal)
			for line: PackedVector2Array in flap.lines:
				for i: int in 2:
					line[i] = _mirrored(line[i], middle, normal)
			flap.up = not leaf.up
			flap.moved = true
			flaps.append(flap)
	flaps.reverse()
	if how == "under":
		flaps.append_array(out)
		return flaps
	out.append_array(flaps)
	return out


func _mirrored(point: Vector2, middle: Vector2, normal: Vector2) -> Vector2:
	return point - normal * 2.0 * (point - middle).dot(normal)


func _copy(leaf: Leaf, moved: bool) -> Leaf:
	var out := Leaf.new()
	out.corners = leaf.corners.duplicate()
	for line: PackedVector2Array in leaf.lines:
		out.lines.append(line.duplicate())
	out.up = leaf.up
	out.moved = moved
	return out


## The part of a leaf that lies toward `way` from a line through `middle`.
func _cut(leaf: Leaf, middle: Vector2, way: Vector2) -> Leaf:
	var out := Leaf.new()
	out.up = leaf.up
	var count := leaf.corners.size()
	for i: int in count:
		var a := leaf.corners[i]
		var b := leaf.corners[(i + 1) % count]
		var a_in := (a - middle).dot(way)
		var b_in := (b - middle).dot(way)
		if a_in >= -0.00001:
			out.corners.append(a)
		if a_in * b_in < -0.0000000001:
			out.corners.append(a.lerp(b, a_in / (a_in - b_in)))
	for line: PackedVector2Array in leaf.lines:
		var a_in := (line[0] - middle).dot(way)
		var b_in := (line[1] - middle).dot(way)
		if a_in < 0.0 and b_in < 0.0:
			continue
		var a := line[0]
		var b := line[1]
		if a_in * b_in < 0.0:
			var at := a.lerp(b, a_in / (a_in - b_in))
			if a_in < 0.0:
				a = at
			else:
				b = at
		out.lines.append(PackedVector2Array([a, b]))
	return out


func _square(turned: bool) -> Leaf:
	var leaf := Leaf.new()
	var spin := PI / 4.0 if turned else 0.0
	for i: int in 4:
		leaf.corners.append((Vector2(0.5, 0.5) * Vector2([1, -1, -1, 1][i], [1, 1, -1, -1][i])).rotated(spin))
	for i: int in 4:
		var inner := 1.0 - HEM * 2.0
		leaf.lines.append(PackedVector2Array([leaf.corners[i] * inner, leaf.corners[(i + 1) % 4] * inner]))
	return leaf


func _turn_over() -> void:
	_leaves.reverse()
	for leaf: Leaf in _leaves:
		leaf.up = not leaf.up
		for i: int in leaf.corners.size():
			leaf.corners[i].x = -leaf.corners[i].x
		for line: PackedVector2Array in leaf.lines:
			line[0].x = -line[0].x
			line[1].x = -line[1].x


## Draws the leaves as thin sheets on top of each other.
func _draw_cloth(leaves: Array[Leaf]) -> void:
	_cloth.visible = not leaves.is_empty()
	if leaves.is_empty():
		return
	var right := SurfaceTool.new()
	var wrong := SurfaceTool.new()
	var blue := SurfaceTool.new()
	for tool: SurfaceTool in [right, wrong, blue]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wrongs := 0
	for level: int in leaves.size():
		var leaf := leaves[level]
		var y := LAYER * (level + 1)
		var tool := right if leaf.up else wrong
		wrongs += 0 if leaf.up else 1
		var count := leaf.corners.size()
		tool.set_normal(Vector3.UP)
		for i: int in range(1, count - 1):
			_triangle(tool, _place(leaf.corners[0], y), _place(leaf.corners[i], y), _place(leaf.corners[i + 1], y), Vector3.UP)
		for i: int in count: # The edges, a little rounded by the way they catch the light.
			var a := _place(leaf.corners[i], y)
			var b := _place(leaf.corners[(i + 1) % count], y)
			var out := (b - a).cross(Vector3.UP).normalized()
			var middle := Vector2.ZERO
			for corner: Vector2 in leaf.corners:
				middle += corner / count
			if out.dot(a - _place(middle, y)) < 0.0:
				out = -out
			var down := Vector3.DOWN * LAYER * 1.6 + out * 0.0008
			_triangle(tool, a, b, b + down, out)
			_triangle(tool, a, b + down, a + down, out)
		for line: PackedVector2Array in leaf.lines:
			var a := _place(line[0], y + 0.0002)
			var b := _place(line[1], y + 0.0002)
			var side := (b - a).cross(Vector3.UP).normalized() * LINE * SIZE
			_triangle(blue, a - side, b - side, b + side, Vector3.UP)
			_triangle(blue, a - side, b + side, a + side, Vector3.UP)
	var mesh := ArrayMesh.new()
	right.set_material(Blocks.material("#f3eee2 r0.9"))
	wrong.set_material(Blocks.material("#d3ccbb r0.95"))
	blue.set_material(Blocks.material("#1f6468 r0.8"))
	if wrongs < leaves.size():
		right.commit(mesh)
	if wrongs > 0:
		wrong.commit(mesh)
	blue.commit(mesh)
	_cloth.mesh = mesh


func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	var order: Array[Vector3] = [a, b, c]
	if (b - a).cross(c - a).dot(normal) > 0.0: # Godot's front faces wind clockwise.
		order = [a, c, b]
	for point: Vector3 in order:
		tool.set_normal(normal)
		tool.add_vertex(point)


## A point of the square on the board. Up on the square is away from the player.
func _place(point: Vector2, y := 0.0) -> Vector3:
	return Vector3(point.x * SIZE, y, -point.y * SIZE)


# --- Folding


func _start() -> void:
	set_process(true)
	_station.say_hint(("Drag the gold ring to the blue one, or hold [E]." if not kind.is_empty() else "Choose a sample to copy.") + "   [Q]  Step back")
	_show()


func _stop() -> void:
	_drag = false
	_by_key = 0.0
	set_process(false)
	_show()


func _on_pressed(event: InputEvent) -> void:
	if _busy:
		return
	if event is InputEventMouseMotion:
		var at := _under((event as InputEventMouseMotion).position)
		if _drag:
			drag_to(at)
		elif kind.is_empty():
			_choose_near((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button := event as InputEventMouseButton
		if kind.is_empty():
			if button.pressed:
				_choose_near(button.position)
				begin(_chosen)
		elif button.pressed:
			grab(_under(button.position))
		elif _drag:
			drag_to(_under(button.position))
			let_go()
	elif event.is_action_pressed(&"extra"):
		_station.leave()
	elif event.is_echo():
		return
	elif kind.is_empty() and (event.is_action_pressed(&"left") or event.is_action_pressed(&"right")):
		var ids := STEPS.keys()
		_chosen = ids[posmod(ids.find(_chosen) + (1 if event.is_action_pressed(&"right") else -1), ids.size())]
		sound("click", _samples[_chosen].position, -30.0, 1.5)
		_show()
	elif event.is_action_pressed(&"fire") and _station.is_held():
		if kind.is_empty():
			begin(_chosen)
		elif now()[1] is String:
			_do()


## The board below the mouse, on the square.
func _under(mouse: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var hit: Variant = Plane(Vector3.UP, to_global(Vector3.UP * TOP).y).intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if hit == null:
		return _corner
	var here := (to_local(hit as Vector3) - _cloth.position) / SIZE
	return Vector2(here.x, -here.z)


func _choose_near(mouse: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var nearest := INF
	var best := _chosen
	for id: String in _samples:
		var off := camera.unproject_position(_samples[id].global_position + Vector3.UP * 0.04).distance_to(mouse)
		if off < nearest:
			nearest = off
			best = id
	if best != _chosen:
		_chosen = best
		sound("click", _samples[best].position, -30.0, 1.5)
		_show()


## Takes a fresh square for one of the folds.
func begin(id: String) -> void:
	kind = id
	_chosen = id
	step = 0
	_misses.clear()
	_leaves = [_square(id in TURNED)]
	sound("restaurant_dining_cloth", _cloth.position, -8.0)
	_station.say_hint("Drag the gold ring to the blue one, or hold [E].   [Q]  Step back")
	_show()


## The step to do: its words, and what it moves.
func now() -> Array:
	return STEPS[kind][step]


func grab(at: Vector2) -> void:
	var todo := now()
	if todo[1] is String:
		_do()
	elif at.distance_to(todo[1]) < GRAB / SIZE:
		_drag = true
		_corner = todo[1]


func drag_to(at: Vector2) -> void:
	_corner = at.limit_length(0.9)
	var todo := now()
	_draw_cloth(_folded(_leaves, todo[1], _corner, todo[3] if todo.size() > 3 else ""))
	_grip.position = _cloth.position + _place(_corner, LAYER * (_leaves.size() * 2 + 2))


func let_go() -> void:
	_drag = false
	var todo := now()
	var to: Vector2 = todo[2]
	var off := _corner.distance_to(to) * SIZE
	if off > NEAR:
		sound("restaurant_dining_cloth", _cloth.position, -18.0, 1.3)
		_show()
		return
	_misses.append(off * 1000.0)
	# The cloth settles into the crease, and keeps it.
	_leaves = _folded(_leaves, todo[1], to, todo[3] if todo.size() > 3 else "")
	sound("restaurant_dining_crease", _cloth.position, -6.0, randf_range(0.95, 1.08))
	step += 1
	_show()


func _do() -> void:
	if now()[1] == "turn":
		_busy = true
		sound("restaurant_dining_cloth", _cloth.position, -10.0, 1.1)
		var flip := create_tween().set_trans(Tween.TRANS_SINE)
		flip.tween_method(func(angle: float) -> void:
			_cloth.basis = Basis(Vector3.BACK, angle)
			_cloth.position.y = TOP + sin(angle) * 0.12, 0.0, PI, 0.6)
		flip.tween_callback(func() -> void:
			_cloth.basis = Basis.IDENTITY
			_cloth.position.y = TOP
			_turn_over()
			step += 1
			_busy = false
			_show())
	else:
		_stand_it_up()


func _stand_it_up() -> void:
	_busy = true
	var sum := 0.0
	for off: float in _misses:
		sum += off
	quality = clampf(1.0 - sum / maxf(_misses.size(), 1.0) / 60.0, 0.2, 1.0)
	made = kind
	_result.mesh = RestDiningCloth.napkin(made)
	_result.position = _cloth.position
	_result.scale = Vector3.ONE * 0.05
	_result.show()
	_target.hide()
	sound("restaurant_dining_cloth", _cloth.position, -6.0, 0.9)
	var gather := create_tween().set_trans(Tween.TRANS_SINE)
	gather.tween_property(_cloth, "scale", Vector3(0.12, 2.0, 0.12), 0.35)
	gather.parallel().tween_property(_result, "scale", Vector3.ONE, 0.5)
	gather.tween_callback(_cloth.hide)
	gather.tween_property(_result, "position", PLATE_AT + Vector3(-0.2, 0.16, 0.02), 0.35)
	gather.tween_property(_result, "position", PLATE_AT, 0.35)
	gather.tween_callback(func() -> void:
		_busy = false
		_cloth.scale = Vector3.ONE
		_leaves.clear()
		var first := kind
		kind = ""
		step = 0
		sound("restaurant_dining_true", PLATE_AT, -10.0)
		_show()
		if first == "swan" or quality > 0.75:
			RestDiningTube.answer(self, "napkin_swan" if first == "swan" else "napkin_good")
		else:
			Captions.say(self, "It leans a little. So do most guests."))
	fact("restaurant_napkin")


func _process(delta: float) -> void:
	if _busy or kind.is_empty() or _drag and _by_key == 0.0 or now()[1] is String:
		return
	var todo := now()
	if _station.is_held() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_drag = true
		_by_key = minf(_by_key + delta / 0.9, 1.0)
		drag_to((todo[1] as Vector2).lerp(todo[2], smoothstep(0.0, 1.0, _by_key)))
		if _by_key >= 1.0:
			_by_key = 0.0
			let_go()
	elif _by_key > 0.0:
		_by_key = 0.0
		let_go()


# --- The plate


func _use_plate(player: Player) -> void:
	var hands := Hands.of(player)
	if made.is_empty():
		if Hands.has(self, "napkin"):
			made = String(hands.item.data.kind)
			quality = float(hands.item.data.get("quality", 1.0))
			hands.discard()
		else:
			Captions.say(self, "An empty plate. It is waiting for a napkin.")
			return
	else:
		var gone := made
		made = ""
		hands.take(RestDiningCloth.held(gone, quality))
		Captions.say(self, "It will stand on any laid table.")
	sound("restaurant_dining_cloth", PLATE_AT, -12.0)
	_show()


func capture() -> Variant:
	return {"made": made, "quality": quality}


func restore(state: Variant) -> void:
	made = String((state as Dictionary).get("made", ""))
	if not STEPS.has(made):
		made = ""
	quality = float((state as Dictionary).get("quality", 1.0))
	_show()


func _show() -> void:
	if _take == null: # Still being built.
		return
	_draw_cloth(_leaves)
	_result.visible = not made.is_empty()
	if not made.is_empty() and not _busy:
		_result.mesh = RestDiningCloth.napkin(made)
		_result.position = PLATE_AT
		_result.scale = Vector3.ONE
	_take.prompt = "The plate" if made.is_empty() else "Take the " + RestDiningCloth.NAMES[made].to_lower()
	var folding := not kind.is_empty() and _station.in_use()
	var drags := folding and now()[1] is Vector2
	_grip.visible = drags
	_target.visible = drags
	if drags:
		var high := LAYER * (_leaves.size() + 3)
		_grip.position = _cloth.position + _place(now()[1], high)
		_target.position = _cloth.position + _place(now()[2], high)
	for id: String in _samples:
		_samples[id].scale = Vector3.ONE * (1.18 if id == _chosen and _station.in_use() and kind.is_empty() else 1.0)
	if kind.is_empty():
		_heading.text = RestDiningCloth.NAMES[_chosen] if _station.in_use() else "Napkins"
		_card.text = "Choose one of the four, and take a square." if _station.in_use() else "Four folds are done in this house. A fifth is spoken of."
	else:
		_heading.text = RestDiningCloth.NAMES[kind]
		_card.text = "%d of %d\n%s" % [step + 1, STEPS[kind].size(), now()[0]]
		if now()[1] is String:
			_card.text += "\nClick, or press [E]"
