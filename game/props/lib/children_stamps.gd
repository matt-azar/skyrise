class_name LibChildrenStamps
extends Prop
## Sixteen rubber stamps, five pads and paper. A finished picture hangs on the string
## above the table for good. The shapes are Arthur Rackham's, and four of our own.
##
## The origin is on the floor, and the player stands on the +Z side.

const SHEET := "res://art/grand_library/children/stamps.webp"
const NAMES: Array[String] = ["a cat", "an owl", "a frog", "a horse", "two children", "a trumpeter", "a drummer", "a witch", "a jester", "a mouse", "roses", "dancers", "a star", "a moon", "a house", "the sea"]
const INKS: Array[String] = ["1d2230", "a3342a", "27477f", "3f6b4c", "b07d1f"]
const INK_NAMES: Array[String] = ["black", "red", "blue", "green", "gold"]
const TOP := 0.64
const PAPER := Vector2(0.42, 0.3)
const LINE := Vector3(0, 1.58, -0.6) ## The middle of the string.
const KEPT := 6
const MOST := 60 ## Stamps on one sheet.
const HINT := "[Mouse] or [W A S D]  Move      [Space]  Stamp      [Wheel] or [Z] [X]  Choose      [C]  Ink      [R]  Turn      [Backspace]  Take one back      [H]  Hang it up"

## Each is [stamp, ink, x, z, turn, size], with x and z from the paper's middle.
var marks: Array = []
var hung: Array = [] ## Whole pictures, the oldest first.
var stamp := 0
var ink := 0
var turn_by := 0.0

var _station: PropStation
var _at := Vector2.ZERO
var _picture: MeshInstance3D
var _tool: Node3D
var _face: MeshInstance3D
var _pressing := 0.0
var _line_up: Array[Node3D] = []
var _paint: StandardMaterial3D


func _ready() -> void:
	remember()
	_paint = StandardMaterial3D.new()
	_paint.albedo_texture = load(SHEET) as Texture2D
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_paint.alpha_scissor_threshold = 0.45
	_paint.roughness = 0.9
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	box(Vector3(PAPER.x, 0.002, PAPER.y), Vector3(0, TOP + 0.002, 0.06), "#f1e8d2 r0.95")
	_picture = part(null, Vector3(0, TOP + 0.0036, 0.06))
	_picture.visibility_range_end = 0.0
	# The pads, and the stamps in their rack
	for i: int in INKS.size():
		var at := Vector3(-0.4, TOP, -0.12 + i * 0.085)
		box(Vector3(0.1, 0.012, 0.07), at + Vector3(0, 0.006, 0), "#3a3430 r0.4 m0.5")
		box(Vector3(0.084, 0.004, 0.056), at + Vector3(0, 0.0135, 0), "#%s r0.95" % INKS[i])
	for i: int in NAMES.size():
		var at := Vector3(-0.3 + (i % 8) * 0.084, TOP, -0.24 - (i / 8) * 0.075)
		var stand := pivot(at + Vector3(0, 0.022 * (i / 8), 0))
		box(Vector3(0.05, 0.02, 0.05), Vector3(0, 0.01, 0), "#c79a62 r0.6", stand)
		lathe([Vector2(0.012, 0.02), Vector2(0.008, 0.035), Vector2(0.015, 0.055), Vector2(0.009, 0.068), Vector2(0, 0.069)], Vector3.ZERO, "#8a4a32 r0.4" if i % 2 == 0 else "#33507a r0.4", stand)
		part(_sheet([[i, 0, 0.0, 0.0, 0.0, 0.034]], true), Vector3(0, 0.0205, 0.0), stand)
	_tool = pivot(Vector3.ZERO)
	box(Vector3(0.075, 0.02, 0.075), Vector3(0, 0.012, 0), "#c79a62 r0.6", _tool)
	lathe([Vector2(0.018, 0.02), Vector2(0.012, 0.04), Vector2(0.022, 0.07), Vector2(0.013, 0.09), Vector2(0, 0.091)], Vector3.ZERO, "#8a4a32 r0.4", _tool)
	_face = part(null, Vector3(0, 0.0, 0.0), _tool)
	_tool.visible = false
	# The string and its pegs
	tube([Vector3(-1.3, LINE.y + 0.05, LINE.z), Vector3(0, LINE.y, LINE.z), Vector3(1.3, LINE.y + 0.05, LINE.z)], 0.003, "#d9c9a0 r0.9")
	_station = station("Make a picture", HINT, Vector3(1.1, 0.32, 0.66), Vector3(0, TOP + 0.08, -0.03), Vector3(0, TOP + 0.62, 0.34), Vector3(0, TOP, -0.02))
	_station.wants_mouse = true
	_station.field_of_view = 52.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_tool.visible = true
		_pick(stamp))
	_station.finished.connect(func() -> void: _tool.visible = false)
	_draw()
	_hang()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var seen := _under((event as InputEventMouseMotion).position)
		if seen != Vector2.INF:
			_at = seen
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				press()
			MOUSE_BUTTON_WHEEL_UP:
				_pick(stamp - 1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_pick(stamp + 1)
	elif event.is_action_pressed(&"fire"):
		press()
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		match (event as InputEventKey).physical_keycode:
			KEY_Z:
				_pick(stamp - 1)
			KEY_X:
				_pick(stamp + 1)
			KEY_C:
				ink = (ink + 1) % INKS.size()
				sound("lib_children_ink", Vector3(-0.4, TOP, 0), -6.0)
				_pick(stamp)
			KEY_R:
				turn_by = fposmod(turn_by + PI / 8, TAU)
			KEY_BACKSPACE:
				if not marks.is_empty():
					marks.pop_back()
					sound("lib_children_slide", Vector3(0, TOP, 0), -14.0, 1.4)
					_draw()
			KEY_H:
				hang_up()


func _under(point: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var from := to_local(camera.project_ray_origin(point))
	var way := (to_local(camera.project_ray_origin(point) + camera.project_ray_normal(point)) - from)
	if absf(way.y) < 0.001:
		return Vector2.INF
	var hit := from + way * ((TOP - from.y) / way.y)
	return Vector2(clampf(hit.x, -PAPER.x / 2, PAPER.x / 2), clampf(hit.z - 0.06, -PAPER.y / 2, PAPER.y / 2))


func _pick(index: int) -> void:
	stamp = posmod(index, NAMES.size())
	_face.mesh = _sheet([[stamp, ink, 0.0, 0.0, 0.0, 0.066]], true)
	_face.position.y = 0.0225
	_station.say_hint("%s, %s ink.      %s" % [NAMES[stamp].left(1).to_upper() + NAMES[stamp].substr(1), INK_NAMES[ink], HINT])


## Presses the stamp to the paper where it is now.
func press() -> void:
	if marks.size() >= MOST:
		Captions.say(self, "There is no paper left. Hang it up.", 2.5)
		return
	marks.append([stamp, ink, snappedf(_at.x, 0.001), snappedf(_at.y, 0.001), snappedf(turn_by, 0.001), 0.075])
	_pressing = 1.0
	sound("lib_children_stamp", Vector3(_at.x, TOP, _at.y), -5.0, randf_range(0.94, 1.08))
	_draw()


func hang_up() -> void:
	if marks.is_empty():
		Captions.say(self, "It is still a very white picture.", 2.5)
		return
	hung.append(marks)
	marks = []
	while hung.size() > KEPT:
		hung.pop_front()
	sound("lib_children_pull", LINE, -8.0, 0.8)
	sound("lib_children_rustle", LINE, -9.0)
	Captions.say(self, "It hangs on the string with the others.", 2.5)
	_draw()
	_hang()


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var stick := _station.stick()
	_at = (_at + stick * delta * 0.22).clamp(-PAPER / 2, PAPER / 2)
	_pressing = move_toward(_pressing, 0.0, delta * 5.0)
	_tool.position = Vector3(_at.x, TOP + 0.004 + 0.035 * (1.0 - _pressing), 0.06 + _at.y)
	_tool.rotation.y = turn_by


func _draw() -> void:
	_picture.mesh = _sheet(marks, true) if not marks.is_empty() else null


## Stamps as one mesh, lying on a table or standing on a wall.
func _sheet(list: Array, lying: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_paint)
	for i: int in list.size():
		var one: Array = list[i]
		var cell := Vector2(int(one[0]) % 4, int(one[0]) / 4) * 0.25
		var half := float(one[5]) / 2.0
		tool.set_color(Color(INKS[int(one[1])]))
		tool.set_normal(Vector3.UP if lying else Vector3.BACK)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var flat := (corner * half).rotated(-float(one[4])) + Vector2(one[2], one[3])
			var lift := i * 0.00003
			tool.set_uv(cell + (corner * 0.5 + Vector2(0.5, 0.5)) * 0.25)
			tool.add_vertex(Vector3(flat.x, lift, flat.y) if lying else Vector3(flat.x, -flat.y, lift))
	return tool.commit()


func _hang() -> void:
	for old: Node3D in _line_up:
		old.queue_free()
	_line_up.clear()
	for i: int in hung.size():
		var x := -1.05 + i * 0.42
		var sheet := pivot(Vector3(x, LINE.y + 0.05 * absf(x) / 1.3 - 0.13, LINE.z + 0.006))
		sheet.rotation = Vector3(0, 0, [0.02, -0.035, 0.015, 0.03, -0.02, 0.0][i])
		sheet.scale = Vector3.ONE * 0.86
		box(Vector3(PAPER.x, PAPER.y, 0.001), Vector3.ZERO, "#f1e8d2 r0.95", sheet)
		part(_sheet(hung[i], false), Vector3(0, 0, 0.0012), sheet).visibility_range_end = 0.0
		for peg: float in [-0.15, 0.15]:
			box(Vector3(0.012, 0.05, 0.014), Vector3(peg, 0.15, 0.002), "#c79a62 r0.7", sheet)
		_line_up.append(sheet)


func capture() -> Variant:
	return {"marks": marks, "hung": hung}


func restore(state: Variant) -> void:
	marks = ((state as Dictionary).get("marks", []) as Array).duplicate(true)
	hung = ((state as Dictionary).get("hung", []) as Array).duplicate(true)
	_draw()
	_hang()
