extends SkyProgram
## The security desk's live cameras. Every SecurityCamera on this floor that has
## a `feed` shows here. Each has its own small viewport into the building, and
## they exist only while somebody is looking at this window.

const SMALL := Vector2i(416, 260)
const LARGE := Vector2i(1024, 640)
const GRID_RATE := 4.0 # Pictures a second from each camera in the grid.
const LARGE_RATE := 15.0
const PAN_SPEED := 32.0 # Degrees a second.
const ODD_AFTER := 24.0 # Seconds of looking at the grid.
const ODD_FOR := 2.2
const ODD_FACT := "skyos.stray_chair"

const TREATMENT := "
shader_type canvas_item;
uniform float trouble = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float frame = floor(TIME * 12.0);
	vec2 at = UV;
	at.x += (hash(vec2(floor(at.y * 60.0), frame)) - 0.5) * 0.12 * trouble;
	vec3 seen = texture(TEXTURE, at).rgb;
	float grey = pow(dot(seen, vec3(0.3, 0.59, 0.11)), 0.95) * 1.1;
	vec3 tint = grey * vec3(0.86, 1.0, 0.94);
	tint += (hash(floor(UV * vec2(420.0, 262.0)) + frame) - 0.5) * (0.05 + trouble * 0.6);
	tint *= 0.93 + 0.07 * sin(UV.y * 262.0 * 3.14159);
	vec2 edge = UV - 0.5;
	tint *= 1.0 - dot(edge, edge) * 0.75;
	COLOR = vec4(tint, 1.0);
}"

## The cameras, in order.
var cameras: Array[SecurityCamera] = []
## The one that fills the window, or -1 for the grid.
var chosen := -1

var _eyes: Array[SubViewport] = []
var _tiles: Array[TextureRect] = []
var _grid := GridContainer.new()
var _controls: HBoxContainer
var _title: Label
var _clock: Label
var _light: Environment
var _turn := 0 # Whose picture is next.
var _wait := 0.0
var _watched := 0.0
var _second := -1
var _dragging := false
var _last_drag := Vector2.ZERO
var _odd: Node3D


func _build() -> void:
	focus_mode = Control.FOCUS_ALL
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	fill(column, 10)
	_grid.columns = 3
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	column.add_child(_grid)
	var foot := strip()
	column.add_child(foot)
	_title = SkyLook.label("", 23)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_title)
	_controls = strip()
	foot.add_child(_controls)
	for way: Array in [["Left", Vector2(-1, 0)], ["Right", Vector2(1, 0)], ["Up", Vector2(0, -1)], ["Down", Vector2(0, 1)]]:
		var push := SkyLook.button(way[0], func() -> void: pass)
		push.set_meta(&"way", way[1])
		_controls.add_child(push)
	_controls.add_child(SkyLook.button("All cameras", show_camera.bind(-1)))
	_clock = SkyLook.label("", 23, SkyLook.AMBER, "terminal")
	foot.add_child(_clock)
	_find_cameras()
	var shader := Shader.new()
	shader.code = TREATMENT
	for i: int in cameras.size():
		var tile := TextureRect.new()
		tile.name = "Camera%d" % (i + 1)
		tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tile.material = ShaderMaterial.new()
		(tile.material as ShaderMaterial).shader = shader
		tile.gui_input.connect(_on_tile.bind(i))
		var words := SkyLook.label("%d  %s" % [i + 1, cameras[i].feed.to_upper()], 24, SkyLook.INK, "terminal")
		words.position = Vector2(8, 8)
		words.add_theme_stylebox_override("normal", SkyLook.box(Color(SkyLook.NIGHT, 0.75), 3, 8, 1))
		tile.add_child(words)
		_grid.add_child(tile)
		_tiles.append(tile)
	show_camera(-1)


func _take_keys() -> void:
	grab_focus()


func _wake() -> void:
	if not _eyes.is_empty():
		return
	# The building's own light and air, without the costly parts.
	_light = (host_world().environment.duplicate() if host_world().environment != null else Environment.new()) as Environment
	_light.ssao_enabled = false
	_light.ssil_enabled = false
	_light.ssr_enabled = false
	_light.glow_enabled = false
	for i: int in cameras.size():
		var eye := SubViewport.new()
		eye.name = "Eye%d" % (i + 1)
		eye.size = SMALL
		eye.positional_shadow_atlas_size = 0
		eye.render_target_update_mode = SubViewport.UPDATE_ONCE
		var lens := Camera3D.new()
		lens.name = "Lens"
		lens.environment = _light
		lens.fov = cameras[i].field
		lens.near = 0.1
		lens.far = 900.0
		eye.add_child(lens)
		os.host.add_child(eye)
		lens.global_transform = cameras[i].lens()
		lens.make_current()
		_eyes.append(eye)
		_tiles[i].texture = eye.get_texture()
	_fit_eyes()


func _rest() -> void:
	_remove_odd()
	for tile: TextureRect in _tiles:
		tile.texture = null
	for eye: SubViewport in _eyes:
		eye.queue_free()
	_eyes.clear()
	_dragging = false


func host_world() -> World3D:
	return os.host.get_world_3d()


## Fills the window with one camera, or shows them all for -1.
func show_camera(index: int) -> void:
	chosen = index if index < cameras.size() else -1
	_grid.columns = 1 if chosen >= 0 else 3
	for i: int in _tiles.size():
		_tiles[i].visible = chosen < 0 or i == chosen
	_controls.visible = chosen >= 0
	if cameras.is_empty():
		_title.text = "No cameras on this floor."
	elif chosen < 0:
		_title.text = "%d cameras.  Click one to enlarge it." % cameras.size()
	else:
		_title.text = "%s.  Drag or use the arrows to look around." % cameras[chosen].feed
	_dragging = false
	_fit_eyes()


func _fit_eyes() -> void:
	for i: int in _eyes.size():
		_eyes[i].size = LARGE if i == chosen else SMALL
		if chosen < 0 or i == chosen:
			_eyes[i].render_target_update_mode = SubViewport.UPDATE_ONCE
	_wait = 0.0


func _process(delta: float) -> void:
	if _eyes.is_empty():
		return
	var now := int(Time.get_unix_time_from_system())
	if now != _second:
		_second = now
		_clock.text = "%s  %s" % [SkyOS.day_text(), Time.get_time_string_from_system()]
	if chosen >= 0:
		_steer(delta)
	else:
		_watched += delta
		_mind_odd()
	_wait -= delta
	if _wait > 0.0:
		return
	if chosen >= 0:
		_wait = 1.0 / LARGE_RATE
		_eyes[chosen].render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		# One camera at a time, so the work is spread out.
		_wait = 1.0 / (GRID_RATE * _eyes.size())
		_turn = (_turn + 1) % _eyes.size()
		_eyes[_turn].render_target_update_mode = SubViewport.UPDATE_ONCE


func _steer(delta: float) -> void:
	var push := Vector2.ZERO
	if has_focus():
		push = Input.get_vector(&"left", &"right", &"forward", &"back")
	for button: Node in _controls.get_children():
		if button.has_meta(&"way") and (button as Button).button_pressed:
			push += button.get_meta(&"way") as Vector2
	if push != Vector2.ZERO:
		_look(push * PAN_SPEED * delta)


func _look(degrees: Vector2) -> void:
	cameras[chosen].look(degrees)
	(_eyes[chosen].get_node(^"Lens") as Camera3D).global_transform = cameras[chosen].lens()


func _on_tile(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if chosen < 0:
			if event.pressed:
				grab_focus()
				os.sound("click", -14.0)
				show_camera(index)
		else:
			_dragging = event.pressed
			if event.double_click:
				show_camera(-1)
	elif event is InputEventMouseMotion and _dragging and chosen >= 0:
		var moved := (event as InputEventMouseMotion).position - _last_drag
		if moved.length() < 80.0:
			_look(-moved * 0.09)
	if event is InputEventMouse:
		_last_drag = (event as InputEventMouse).position


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var code := (event as InputEventKey).keycode
	if code >= KEY_1 and code < KEY_1 + cameras.size():
		show_camera(code - KEY_1)
	elif code in [KEY_0, KEY_BACKSPACE, KEY_ENTER, KEY_SPACE]:
		show_camera(-1)
	elif not code in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		return
	accept_event()


func _find_cameras() -> void:
	var floors := FloorManager.containing(os.host)
	if floors == null:
		return
	var found := floors.floor_root.find_children("*", "SecurityCamera", true, false)
	var car := floors.get_parent().get_node_or_null(^"Elevator/Camera")
	if car != null:
		found.append(car)
	for node: Node in found:
		if not (node as SecurityCamera).feed.is_empty():
			cameras.append(node as SecurityCamera)
	cameras.sort_custom(func(a: SecurityCamera, b: SecurityCamera) -> bool: return a.order < b.order)


## Once, on one camera, for a moment, there is a chair.
func _mind_odd() -> void:
	if _odd != null:
		if _watched > ODD_AFTER + ODD_FOR:
			_remove_odd()
		return
	if _watched < ODD_AFTER or Facts.has(ODD_FACT):
		return
	for i: int in cameras.size():
		if cameras[i].stray > 0.0:
			Facts.put(ODD_FACT, cameras[i].feed)
			_odd = _make_chair()
			os.host.add_child(_odd)
			var lens := cameras[i].lens()
			var ahead := -lens.basis.z
			ahead.y = 0.0
			var at := lens.origin + ahead.normalized() * cameras[i].stray
			at.y = FloorManager.containing(os.host).floor_root.global_position.y
			_odd.look_at_from_position(at, at + ahead) # Its front to the camera.
			_flicker(i)
			return


## Only the look of a chair, with nothing to bump into or sit on.
func _make_chair() -> Node3D:
	var real := (load("res://game/props/generated/office_chair.tscn") as PackedScene).instantiate()
	var made := Node3D.new()
	made.name = "Stray"
	for mesh: Node in real.find_children("*", "MeshInstance3D", true, false):
		var place := (mesh as Node3D).transform
		var above := mesh.get_parent()
		while above != real:
			if above is Node3D:
				place = (above as Node3D).transform * place
			above = above.get_parent()
		var copy := MeshInstance3D.new()
		copy.mesh = (mesh as MeshInstance3D).mesh
		copy.transform = place
		copy.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		made.add_child(copy)
	real.free()
	return made


func _remove_odd() -> void:
	if _odd != null:
		_odd.queue_free()
		_odd = null


## A moment of bad signal.
func _flicker(index: int) -> void:
	var glass := _tiles[index].material as ShaderMaterial
	glass.set_shader_parameter(&"trouble", 1.0)
	await get_tree().create_timer(0.3, false).timeout
	glass.set_shader_parameter(&"trouble", 0.0)
