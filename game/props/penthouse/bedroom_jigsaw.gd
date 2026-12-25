class_name PenthouseJigsaw
extends PenthouseRoom
## A jigsaw puzzle on a table that can really be done. Twenty-three pieces are
## here. The last, a lit window, is in a coat in the bedroom.

const COLUMNS := 6
const ROWS := 4
const PIECE := 0.1
const THICK := 0.004
const LOST := 8 # The one with the window in it.
const TOP := 0.752 # The table.
const CLOSE := 0.022 # How near counts as right.
const STARTED: Array[int] = [0, 1, 6, 5, 11]
const MIDDLE := Vector2(0, -0.09)
const AREA := Vector2(0.6, 0.4) # Where hands can reach, from the middle.
## A tab's outline: how far along the edge and how far out, for half of it.
const TAB: Array[Vector2] = [Vector2(0.36, 0.0), Vector2(0.405, 0.025), Vector2(0.405, 0.075), Vector2(0.37, 0.12), Vector2(0.375, 0.18), Vector2(0.43, 0.225)]

static var _paint: StandardMaterial3D

var places: Array[Vector2] = []
var fitted: Array[bool] = []
var has_last := false

var _pieces: Array[Node3D] = []
var _station: PropStation
var _ring: MeshInstance3D
var _cursor := Vector2(0.2, 0.2)
var _held := -1
var _window: Node3D


func _ready() -> void:
	remember()
	_ring = part(Shapes.lathe(PackedVector2Array([Vector2(0.011, 0), Vector2(0.015, 0), Vector2(0.015, 0.002), Vector2(0.011, 0.002)]), Blocks.material("pent_brass"), 20), Vector3.ZERO)
	_ring.hide()
	var random := RandomNumberGenerator.new()
	random.seed = 1931
	var spots := _spots()
	for i: int in COLUMNS * ROWS:
		var node := pivot(Vector3.ZERO)
		part(piece_mesh(i), Vector3.ZERO, node).visibility_range_end = 14.0
		_pieces.append(node)
		var fits := i in STARTED
		fitted.append(fits)
		var spot := MIDDLE + home(i)
		if not fits and i != LOST:
			var pick := random.randi() % spots.size()
			spot = spots[pick] + Vector2(random.randf_range(-0.012, 0.012), random.randf_range(-0.012, 0.012))
			spots.remove_at(pick)
			node.rotation.y = random.randf_range(-0.5, 0.5)
		places.append(spot)
	_window = pivot(Vector3(MIDDLE.x + home(LOST).x + (440.5 - 400.0) / 1600.0, TOP + 0.02, MIDDLE.y + home(LOST).y + (239.0 - 240.0) / 1600.0))
	lamp(Vector3(0, 0.05, 0), Color("ffc060"), 0.5, 0.7, _window)
	_station = station("Do the puzzle", "", Vector3(1.2, 0.1, 0.92), Vector3(0, TOP + 0.05, 0), Vector3(0, 1.72, 0.17), Vector3(0, TOP, 0.0))
	_station.field_of_view = 56.0
	_station.wants_mouse = true
	_station.hint = "[Click]  Pick up and put down      [WASD] [Space]  By hand      [Esc]  Leave it"
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_on_pressed)
	_show()
	set_process(false)


func more() -> Variant:
	var flat: Array = []
	for place: Vector2 in places:
		flat.append([place.x, place.y])
	return {"places": flat, "fitted": fitted.duplicate(), "last": has_last}


func restore_more(state: Variant) -> void:
	var saved := state as Dictionary
	for i: int in places.size():
		places[i] = Vector2(saved.places[i][0], saved.places[i][1])
		fitted[i] = bool(saved.fitted[i])
	has_last = bool(saved.last)
	_show()


func done() -> bool:
	return not fitted.has(false)


## Where a piece belongs, from the middle of the picture.
static func home(index: int) -> Vector2:
	return Vector2(index % COLUMNS - (COLUMNS - 1) / 2.0, index / COLUMNS - (ROWS - 1) / 2.0) * PIECE


## Loose pieces lie round the picture.
func _spots() -> Array[Vector2]:
	var found: Array[Vector2] = []
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			found.append(Vector2(side * (0.4 + 0.02 * (i % 2)), -0.3 + i * 0.145))
		for i: int in 2:
			found.append(Vector2(side * 0.53, -0.2 + i * 0.27))
	for i: int in 5:
		found.append(Vector2(-0.26 + i * 0.13, 0.24 + 0.05 * (i % 2)))
	for i: int in 4:
		found.append(Vector2(-0.21 + i * 0.14, 0.375))
	return found


## Which way the tab points on the edge after a piece: 1 out of it, -1 into it.
static func _tab(index: int, down: bool) -> float:
	return 1.0 if (index * 7 + (3 if down else 0)) % 5 < 2 else -1.0


## A piece lying flat, its middle at the origin.
static func piece_mesh(index: int) -> ArrayMesh:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.albedo_texture = load(ART + "puzzle.jpg") as Texture2D
		_paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_paint.roughness = 0.45
		_paint.emission_enabled = true # The room is dim, and this is close work.
		_paint.emission_texture = _paint.albedo_texture
		_paint.emission_energy_multiplier = 0.25
	var column := index % COLUMNS
	var row := index / COLUMNS
	var outline := PackedVector2Array()
	# Round the piece: top, right, bottom, left.
	var tabs: Array[float] = [
		0.0 if row == 0 else -_tab(index - COLUMNS, true), 0.0 if column == COLUMNS - 1 else _tab(index, false),
		0.0 if row == ROWS - 1 else _tab(index, true), 0.0 if column == 0 else -_tab(index - 1, false),
	]
	for side: int in 4:
		var turn := side * PI / 2.0
		var edge: Array[Vector2] = [Vector2(0, 0)]
		if tabs[side] != 0.0:
			for point: Vector2 in TAB:
				edge.append(Vector2(point.x, point.y * tabs[side]))
			for i: int in range(TAB.size() - 1, -1, -1):
				edge.append(Vector2(1.0 - TAB[i].x, TAB[i].y * tabs[side]))
		for point: Vector2 in edge:
			outline.append((Vector2(point.x - 0.5, -0.5 - point.y) * PIECE * 0.996).rotated(turn))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_paint)
	var corner := Vector2(column + 0.5, row + 0.5)
	var add := func(point: Vector2, y: float, normal: Vector3) -> void:
		tool.set_normal(normal)
		var at := corner + point / PIECE
		tool.set_uv(Vector2(at.x / COLUMNS, at.y / ROWS))
		tool.add_vertex(Vector3(point.x, y, point.y))
	var triangles := Geometry2D.triangulate_polygon(outline)
	for i: int in range(0, triangles.size(), 3):
		var a := outline[triangles[i]]
		var b := outline[triangles[i + 1]]
		var c := outline[triangles[i + 2]]
		if (b - a).cross(c - a) < 0.0: # Front faces wind clockwise seen from above.
			var swap := b
			b = c
			c = swap
		for point: Vector2 in [a, b, c]:
			add.call(point, THICK, Vector3.UP)
	for i: int in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var along := (b - a).normalized()
		var out := Vector3(along.y, 0, -along.x)
		for corner_of: Array in [[a, THICK], [a, 0.0], [b, THICK], [b, THICK], [a, 0.0], [b, 0.0]]:
			add.call(corner_of[0], corner_of[1], out)
	return tool.commit()


func _show() -> void:
	for i: int in _pieces.size():
		_pieces[i].visible = i != LOST or has_last
		_pieces[i].position = Vector3(places[i].x, TOP + (0.0 if fitted[i] else 0.0004 * (i + 1)), places[i].y)
		if fitted[i]:
			_pieces[i].position = Vector3(MIDDLE.x + home(i).x, TOP, MIDDLE.y + home(i).y)
			_pieces[i].rotation.y = 0.0
	_window.visible = done()
	_station.prompt = "Look at the puzzle" if done() else "Do the puzzle"


func _begin() -> void:
	set_process(true)
	_ring.show()
	if Hands.has(self, "puzzle_piece"):
		Hands.of(_station.player).discard()
		has_last = true
		places[LOST] = Vector2(0.12, 0.3)
		Facts.put("penthouse.jigsaw")
		_show()
		Captions.say(self, "You have the piece with the window.")
	elif done():
		Captions.say(self, "The puzzle is finished. It is a picture of the tower.")
	elif not has_last:
		Captions.say(self, "The corners are already done." if fitted.count(true) <= STARTED.size() else "%d pieces to go." % fitted.count(false))


func _finish() -> void:
	if _held >= 0:
		_put_down()
	set_process(false)
	_ring.hide()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point_at((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_point_at((event as InputEventMouseButton).position)
		_act()
	elif not event is InputEventMouseButton and (event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact")) and not event.is_echo():
		_act()


func _point_at(screen: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var way := global_basis.inverse() * camera.project_ray_normal(screen)
	var from := to_local(camera.project_ray_origin(screen))
	if way.y < -0.01:
		var at := from + way * ((TOP - from.y) / way.y)
		_move_to(Vector2(at.x, at.z))


func _move_to(at: Vector2) -> void:
	_cursor = at.clamp(-AREA, AREA)
	_ring.position = Vector3(_cursor.x, TOP + 0.012, _cursor.y)


func _process(delta: float) -> void:
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		_move_to(_cursor + stick * 0.42 * delta)
	if _held >= 0:
		places[_held] = _cursor
		var goal := Vector3(_cursor.x, TOP + 0.03, _cursor.y)
		_pieces[_held].position = _pieces[_held].position.lerp(goal, 1.0 - exp(-22.0 * delta))
		_pieces[_held].rotation.y = lerpf(_pieces[_held].rotation.y, 0.0, 1.0 - exp(-10.0 * delta))


## Picks up the nearest loose piece, or puts down the one in hand.
func _act() -> void:
	if _held >= 0:
		_put_down()
		return
	var best := -1
	for i: int in places.size():
		if not fitted[i] and _pieces[i].visible and places[i].distance_to(_cursor) < 0.07 and (best < 0 or places[i].distance_to(_cursor) < places[best].distance_to(_cursor)):
			best = i
	if best >= 0:
		_held = best
		sound(S + "piece_up", Vector3(_cursor.x, TOP, _cursor.y), -10.0, randf_range(0.92, 1.1))


func _put_down() -> void:
	var piece := _held
	_held = -1
	var fits := places[piece].distance_to(MIDDLE + home(piece)) < CLOSE
	if fits:
		fitted[piece] = true
	sound(S + ("piece_fits" if fits else "piece_up"), Vector3(places[piece].x, TOP, places[piece].y), -6.0 if fits else -14.0, randf_range(0.94, 1.06))
	_show()
	if not fits:
		return
	var left := fitted.count(false)
	if left == 0:
		sound(S + "puzzle_done", Vector3(0, TOP, 0), -6.0)
		Captions.say(self, "The puzzle is finished.", 5.0)
		fact("jigsaw")
	elif left == 1 and not has_last:
		Captions.say(self, "Every window is dark. One piece is missing.", 5.0)
