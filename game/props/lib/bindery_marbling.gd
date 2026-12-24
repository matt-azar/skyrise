class_name LibBinderyMarbling
extends Prop
## A tray of size to float color on. Drops push each other aside, a stylus and combs
## drag them, and a sheet laid on top keeps the pattern for good. The sheet can cover
## the player's book. See bindery_marble.gdshader for how the pattern is worked out.

const TOP := 0.8955
const TRAY := Vector2(0.8, 0.6)
const MOST := 120
const KEPT := 6 ## Sheets of the player's.
const TOOLS: Array[Array] = [ # Name, color
	["Lamp black", "#17161a"], ["Lapis", "#22408a"], ["Madder red", "#9a2f22"], ["Ochre", "#c88f2e"], ["Verdigris", "#3f8070"], ["Chalk white", "#efe8d6"], ["Ox gall, which is clear", "#d9cdb0"],
	["Stylus", ""], ["Wide comb, across", ""], ["Wide comb, toward you", ""], ["Fine comb", ""], ["Peacock comb", ""], ["Skim it clean", ""],
]
const COLORS := 7

var ops: Array = [] ## Each is eight numbers: `where` and `how` in the shader.
var tool := 0

var _station: PropStation
var _view: SubViewport
var _paint: ShaderMaterial
var _pointer: MeshInstance3D
var _sheet: MeshInstance3D
var _at := Vector2(0.66, 0.5) ## The pointer, in the shader's own measure.
var _was := Vector2.ZERO
var _down := false
var _wait := 0.0
var _busy := false


func _ready() -> void:
	remember()
	_view = SubViewport.new()
	_view.size = Vector2i(512, 384)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/lib/bindery_marble.gdshader") as Shader
	var tints: PackedVector3Array = []
	for i: int in COLORS:
		var tint := Color(String(TOOLS[i][1]))
		tints.append(Vector3(tint.r, tint.g, tint.b))
	_paint.set_shader_parameter(&"colors", tints)
	var canvas := ColorRect.new()
	canvas.size = Vector2(_view.size)
	canvas.material = _paint
	_view.add_child(canvas)
	var water := StandardMaterial3D.new()
	water.albedo_texture = _view.get_texture()
	water.roughness = 0.12
	var surface := PlaneMesh.new()
	surface.size = TRAY
	surface.material = water
	part(surface, Vector3(0, TOP, 0))
	_pointer = part(Ironwork.rod(Vector3.ZERO, Vector3(0.03, 0.12, 0.05), 0.0025, "#7a5630 r0.75", 6), Vector3(0, TOP, 0))
	_pointer.hide()
	var sheet := PlaneMesh.new()
	sheet.size = TRAY
	sheet.material = Blocks.material("#e4d9bd r0.95").duplicate() as Material
	_sheet = part(sheet, Vector3(0, TOP, 0))
	_sheet.hide()
	_station = station("Marble a sheet of paper", "", Vector3(0.9, 0.2, 0.7), Vector3(0, 0.94, 0), Vector3(0, 1.62, 0.3), Vector3(0, TOP, 0.02))
	_station.field_of_view = 55.0
	_station.wants_mouse = true
	_station.began.connect(func() -> void:
		_pointer.show()
		_tell()
		set_process(true))
	_station.finished.connect(func() -> void:
		_pointer.hide()
		_down = false
		set_process(_busy))
	_station.pressed.connect(_on_pressed)
	set_process(false)
	_redraw()


func _tell() -> void:
	_station.say_hint("[A] [D]  %s     [Click]  %s     [Q]  Lay a sheet     [Esc]  Leave" % [TOOLS[tool][0], "Let it fall" if tool < COLORS else ("Hold and draw" if tool == 7 else "Pull it through")])


func _on_pressed(event: InputEvent) -> void:
	if _busy or event.is_echo():
		return
	if event is InputEventMouseMotion:
		_aim((event as InputEventMouseMotion).position)
		return
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_LEFT:
			_aim(button.position)
			_press(button.pressed)
		elif button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_choose(1 if button.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		return
	if event.is_action_pressed(&"extra"):
		lay_sheet()
	elif event.is_action_pressed(&"fire"):
		_press(true)
	elif event.is_action_released(&"fire"):
		_press(false)
	elif event.is_action_pressed(&"right") or event.is_action_pressed(&"back"):
		_choose(1)
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"forward"):
		_choose(-1)


func _choose(way: int) -> void:
	tool = posmod(tool + way, TOOLS.size())
	_down = false
	sound("lib_bindery_sort_1", Vector3(0, TOP, 0), -18.0)
	_tell()


## Finds the place on the tray under the mouse.
func _aim(mouse: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var plane := Plane(global_basis.y.normalized(), to_global(Vector3(0, TOP, 0)))
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if hit != null:
		var local := to_local(hit)
		point(Vector2((local.x / TRAY.x + 0.5) * 4.0 / 3.0, local.z / TRAY.y + 0.5))


## Moves the pointer, and with it the stylus if it is down.
func point(to: Vector2) -> void:
	_at = to.clamp(Vector2.ZERO, Vector2(4.0 / 3.0, 1.0))
	_pointer.position = Vector3((_at.x * 0.75 - 0.5) * TRAY.x, TOP, (_at.y - 0.5) * TRAY.y)
	if _down and tool == 7:
		var way := _at - _was
		if way.length() > 0.03:
			way = way.limit_length(0.12)
			_add([_was.x + way.x, _was.y + way.y, way.x, way.y, maxf(way.length() * 2.0, 0.055), 0, 0, 1])
			_was = _at


func _press(now: bool) -> void:
	_down = now
	_was = _at
	_wait = 0.0
	if not now:
		return
	match tool:
		8, 9:
			_add([0.0, 1.0, 0, 0, 0.0 if tool == 8 else PI / 2.0, 0.09, 0.16, 2])
		10:
			_add([0.25, 0.0, 0, 0, PI / 2.0, 0.045, 0.09, 2])
		11:
			_add([0.0, 0, 0, 0, 0.0, 0.17, 0.035, 3])
			_add([0.0, 0, 0, 0, PI / 2.0, 0.17, 0.05, 2])
		12:
			ops.clear()
			_redraw()
	if tool > 7:
		sound("lib_bindery_comb", Vector3(0, TOP, 0), -6.0, randf_range(0.9, 1.1))


## Lets one drop fall. While the button is held they go on falling, scattered as from a brush.
func drop(at: Vector2, color: int, radius: float) -> void:
	if _add([at.x, at.y, radius, 0, color, 0, 0, 0]):
		sound("lib_bindery_drop", Vector3(0, TOP, 0), -14.0, randf_range(0.85, 1.25))


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var look := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	if look.length() > 0.1:
		point(_at + look * delta * 0.6)
	if _down and tool < COLORS and not _busy:
		_wait -= delta
		if _wait <= 0.0:
			drop(_at + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (0.0 if _wait > -delta * 1.5 and _was == _at else 0.05), tool, randf_range(0.045, 0.085))
			_wait = 0.16


func _add(op: Array) -> bool:
	if ops.size() >= MOST:
		Captions.say(self, "The size will take no more. Lay a sheet, or skim it.", 2.5)
		return false
	ops.append(op)
	_redraw()
	return true


func _redraw() -> void:
	var where: PackedVector4Array = []
	var how: PackedVector4Array = []
	for op: Array in ops:
		where.append(Vector4(op[0], op[1], op[2], op[3]))
		how.append(Vector4(op[4], op[5], op[6], op[7]))
	where.resize(MOST)
	how.resize(MOST)
	_paint.set_shader_parameter(&"count", ops.size())
	_paint.set_shader_parameter(&"where", where)
	_paint.set_shader_parameter(&"how", how)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## Lays a sheet on the color and lifts it off with the pattern on it.
func lay_sheet() -> void:
	if _busy:
		return
	if ops.is_empty():
		Captions.say(self, "Clear water makes a clear sheet. Drop some color first.", 2.5)
		return
	_busy = true
	_down = false
	var paper := LibBinderyPaper.name_of(picture())
	var kept: Array = LibBinderyJob.shop(self).get_or_add("papers", [])
	kept.push_front(paper)
	while kept.size() > KEPT:
		kept.pop_back()
	var paint := (_sheet.mesh as PlaneMesh).material as StandardMaterial3D
	paint.albedo_texture = null
	paint.uv1_scale = Vector3.ONE
	_sheet.show()
	sound("lib_bindery_sheet", Vector3(0, TOP, 0), -6.0)
	var tween := create_tween()
	tween.tween_method(_lower, 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(0.5)
	tween.tween_callback(func() -> void:
		sound("lib_bindery_sheet", Vector3(0, TOP, 0), -5.0, 0.8)
		paint.albedo_texture = _view.get_texture())
	tween.tween_method(func(t: float) -> void: _lower(1.0 - t), 0.0, 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(0.8)
	tween.tween_callback(func() -> void:
		_sheet.hide()
		ops.clear()
		_redraw()
		_busy = false
		LibBinderyJob.tell(self)
		Captions.say(self, "It is drying on the rail. The covering bench can use it.", 3.0))


## From leaning before the eyes, 0, to flat on the color, 1.
func _lower(t: float) -> void:
	_sheet.rotation.x = lerpf(1.05, 0.0, smoothstep(0.0, 1.0, t))
	_sheet.position = Vector3(0, TOP + 0.002 + (1.0 - t) * 0.27, (1.0 - t) * -0.1)


## The pattern as a small picture, standing the way a book does.
func picture() -> Image:
	var image: Image = null
	if DisplayServer.get_name() != "headless":
		image = _view.get_texture().get_image()
	if image == null or image.is_empty():
		image = Image.create(128, 96, false, Image.FORMAT_RGB8)
		for y: int in 96:
			for x: int in 128:
				image.set_pixel(x, y, Color(String(TOOLS[color_at(Vector2((x + 0.5) / 96.0, (y + 0.5) / 96.0))][1])))
	image.convert(Image.FORMAT_RGB8)
	image.rotate_90(CLOCKWISE)
	image.resize(192, 256, Image.INTERPOLATE_LANCZOS)
	return image


## Which color lies at a point: the shader's own sums.
func color_at(p: Vector2) -> int:
	for i: int in range(ops.size() - 1, -1, -1):
		var op: Array = ops[i]
		var from := Vector2(op[0], op[1])
		var kind := int(op[7])
		if kind == 0:
			var d := p - from
			var far := d.length_squared()
			var reach := float(op[2]) * float(op[2])
			if far < reach:
				return int(op[4])
			p = from + d * sqrt(1.0 - reach / far)
		elif kind == 1:
			p -= Vector2(op[2], op[3]) * exp(-(p - from).length_squared() / (float(op[4]) * float(op[4])))
		else:
			var along := Vector2.from_angle(op[4])
			var across := p.dot(along.orthogonal() * -1.0) / float(op[5]) - from.x
			if kind == 2:
				var side := fposmod(floorf(across), 2.0) * 2.0 - 1.0 if from.y > 0.5 else 1.0
				p -= along * float(op[6]) * side * pow(0.5, absf(fposmod(across, 1.0) - 0.5) * 7.0)
			else:
				p -= along * float(op[6]) * sin(across * TAU)
	return COLORS - 1


func capture() -> Dictionary:
	return {"ops": ops.duplicate(true), "tool": tool}


func restore(state: Dictionary) -> void:
	ops = (state.get("ops", []) as Array).duplicate(true)
	tool = clampi(int(state.get("tool", 0)), 0, TOOLS.size() - 1)
	_redraw()
