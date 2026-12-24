extends YellowProp
## The surveyor's floor plan on a clipboard. It shows the rooms the player has been in, with
## the walls where they were last known to be. Looking and then pressing again pencils in an
## X. Walls that have moved since are rubbed out and drawn again while nobody reads it.

const SHEET := Vector2(0.276, 0.207)
const DOTS := Vector2i(1104, 828)
const LOW := Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0.2, -0.37, -0.42))
const HIGH := Transform3D(Basis(Vector3.RIGHT, 1.42), Vector3(0.0, -0.035, -0.29))

var crosses: Array = [] # [x, z] of each pencil mark.

var _item: Held
var _shown: Node3D
var _handle: Interactable
var _drawing: Drawing
var _sheet: SubViewport
var _up := false
var _ink: ShaderMaterial


func _ready() -> void:
	remember()
	_sheet = SubViewport.new()
	_sheet.size = DOTS
	_sheet.disable_3d = true
	_drawing = Drawing.new()
	_drawing.size = DOTS
	_sheet.add_child(_drawing)
	add_child(_sheet)
	_ink = YellowLook.paint(Color.WHITE, 0.0, 0.12, _sheet.get_texture())
	_shown = _board()
	_shown.position.y = 0.0
	add_child(_shown)
	_handle = handle("Take the floor plan", Vector3(0.3, 0.05, 0.36), Vector3(0, 0.02, 0), _take)
	FloorManager.when_complete(_redraw)
	every(2.0, _tidy)


func _board() -> Held:
	var made := Held.new(&"yellow_plan", "Floor plan", Vector3(0.3, 0.014, 0.25))
	Blocks.add_mesh(made, "Board", Blocks.rounded_mesh(Vector3(0.3, 0.006, 0.25), 0.002, "#6e4c2c r0.6"), Vector3(0, 0.003, 0))
	var paper := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = SHEET
	quad.material = _ink
	paper.mesh = quad
	paper.position = Vector3(0, 0.0068, 0.012)
	paper.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	made.add_child(paper)
	Blocks.add_mesh(made, "Clip", Blocks.rounded_mesh(Vector3(0.11, 0.012, 0.024), 0.004, "#9a978a r0.3 m1"), Vector3(0, 0.011, -0.112))
	Blocks.add_mesh(made, "Pencil", Blocks.cylinder_mesh(Vector3(0.007, 0.16, 0.007), "#c79a28 r0.4"), Vector3(0.144, 0.012, 0.02))
	(made.get_node(^"Pencil") as Node3D).rotation.x = PI / 2.0
	made.pose = LOW
	made.verb = "Look"
	return made


func _take(by: Player) -> void:
	_shown.hide()
	_handle.enabled = false
	_item = _board()
	_up = false
	_item.on_use = _on_use
	_redraw()
	sound("page", Vector3.ZERO, -12.0)
	give(by, _item)


func _on_use(by: Player) -> void:
	if _up: # Pencil in where they stand, and lower it again.
		var at := yellow().walker_at()
		crosses.append([at.x, at.y])
		if crosses.size() > 40:
			crosses.pop_front()
		_redraw()
		Sounds.play(by, "yellow_pencil", Vector3.UP * 1.3, -10.0, randf_range(0.95, 1.05))
	else:
		_drawing.learn(yellow()) # While it was down.
		_redraw()
		Sounds.play(by, "page", Vector3.UP * 1.3, -16.0)
	_up = not _up
	_item.verb = "Mark an X here" if _up else "Look"
	Hands.of(by).describe()
	var tween := _item.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_interval(0.0 if _up else 0.55)
	tween.tween_method(func(part_way: float) -> void:
		_item.pose = LOW.interpolate_with(HIGH, part_way)
		_item.transform.basis = _item.pose.basis, 0.0 if _up else 1.0, 1.0 if _up else 0.0, 0.35)


func _tidy() -> void:
	if _shown.visible:
		if player_distance() > 2.5 and is_unseen(Vector3(0, 0.03, 0)):
			_drawing.learn(yellow())
			_redraw()
		return
	if is_instance_valid(_item) and _item.is_inside_tree():
		var lost := _item.get_parent() as Hands.Dropped
		if lost == null or player_distance() < 3.0 or not is_unseen(Vector3(0, 0.03, 0)) or yellow().is_seen(lost.global_position + Vector3.UP * 0.05):
			return
		lost.queue_free()
	_shown.show()
	_handle.enabled = true


func capture() -> Variant:
	return {"crosses": crosses, "walls": _drawing.known}


func restore(state: Variant) -> void:
	crosses = state.get("crosses", [])
	_drawing.known = state.get("walls", {})
	_redraw()


func _redraw() -> void:
	if not is_inside_tree() or yellow() == null:
		return
	_drawing.rooms = yellow().visited
	_drawing.crosses = crosses
	_drawing.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


class Drawing extends Control:
	const PENCIL := Color(0.20, 0.19, 0.20, 0.82)
	const RUBBED := Color(0.45, 0.43, 0.40, 0.17)
	const SCALE := 25.0

	var rooms: Array[int] = []
	var crosses: Array = []
	## Slots known to be shut, and those rubbed out, by name: "shut" or "was".
	var known: Dictionary = {}

	## Takes note of how the walls stand now.
	func learn(yellow: Yellow) -> void:
		var shut: Array = yellow.shift.stands.values()
		for slot: String in Yellow.plan().slots:
			if slot in shut:
				known[slot] = "shut"
			elif known.get(slot, "") == "shut":
				known[slot] = "was"

	func _spot(x: float, z: float) -> Vector2:
		return size / 2.0 + Vector2(x, z) * SCALE + Vector2(0, 12)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("ece4c8"))
		for i: int in 45:
			draw_line(Vector2(i * 25.0, 0), Vector2(i * 25.0, size.y), Color(0.45, 0.55, 0.6, 0.12), 1.0)
			draw_line(Vector2(0, i * 25.0), Vector2(size.x, i * 25.0), Color(0.45, 0.55, 0.6, 0.12), 1.0)
		var plan := Yellow.plan()
		for wall: Dictionary in plan.walls:
			if (wall.beside as Array).any(func(one: float) -> bool: return rooms.has(int(one))):
				_line(wall.line, PENCIL, 3.0)
		for column: Array in plan.columns:
			if rooms.has(Yellow.region_at(Vector3(column[0] - 0.6, 0, column[1]))):
				draw_rect(Rect2(_spot(column[0], column[1]) - Vector2.ONE * 6.0, Vector2.ONE * 12.0), PENCIL, false, 2.0)
		for slot: String in known:
			var data: Dictionary = plan.slots[slot]
			if not (data.joins as Array).any(func(one: float) -> bool: return rooms.has(int(one))):
				continue
			var half := float(plan.slot) / 2.0
			var line: Array = [data.at[0] - half, data.at[1], data.at[0] + half, data.at[1]] if data.along == "x" \
					else [data.at[0], data.at[1] - half, data.at[0], data.at[1] + half]
			if known[slot] == "shut":
				_line(line, PENCIL, 3.0)
			else:
				_line(line, RUBBED, 9.0)
		draw_rect(Rect2(_spot(-1.1, -1.1), Vector2(2.2, 2.2) * SCALE), PENCIL, false, 2.0)
		draw_line(_spot(-1.1, -1.1), _spot(1.1, 1.1), PENCIL, 1.5)
		draw_line(_spot(1.1, -1.1), _spot(-1.1, 1.1), PENCIL, 1.5)
		for cross: Array in crosses:
			var at := _spot(cross[0], cross[1])
			draw_line(at - Vector2(9, 8), at + Vector2(9, 9), Color(0.55, 0.12, 0.08, 0.9), 3.5, true)
			draw_line(at - Vector2(8, -9), at + Vector2(9, -8), Color(0.55, 0.12, 0.08, 0.9), 3.5, true)
		draw_string(Lettering.font("hand"), Vector2(24, 36), "Floor 13, as found", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, PENCIL)
		draw_string(Lettering.font("hand"), Vector2(size.x - 330, size.y - 10), "check again", HORIZONTAL_ALIGNMENT_RIGHT, 300, 34, PENCIL)

	## A line by hand: never quite straight.
	func _line(line: Array, ink: Color, wide: float) -> void:
		var from := _spot(line[0], line[1])
		var to := _spot(line[2], line[3])
		var steps := maxi(int(from.distance_to(to) / 40.0), 1)
		var points := PackedVector2Array()
		for i: int in steps + 1:
			var at := from.lerp(to, float(i) / steps)
			points.append(at + Vector2(sin(at.x * 0.31 + at.y * 0.17), cos(at.x * 0.13 - at.y * 0.29)) * 1.1)
		draw_polyline(points, ink, wide, true)
