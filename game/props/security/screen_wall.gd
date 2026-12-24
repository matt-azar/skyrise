extends Prop
## All the screens in the cells, in one draw, with the signs above the cells in
## another. Also what the player can do in front of a cell's screens.

const GLASS := Vector2(0.8, 0.5)
const ACROSS := 0.94 # Between screens.
const HIGH := 2.717 # The middle of the top row.
const DOWN := 0.57 # Between rows.
const TALL := 4 # Rows.
const MIDDLE := HIGH - DOWN * (TALL - 1) / 2.0
const DEEP := -0.532
const SIGN := Vector2(1.12, 0.26)
const SIGN_AT := Vector3(0, 3.23, 1.182)
const SIGN_PIXELS := Vector2i(448, 104)
const SIGN_COLUMNS := 4
const EACH_FRAME := 3 # Stills handed to the graphics card at once.
const CLOSE := 0.62
const ROW := 3

var net: SecurityNet

var _screens := MultiMesh.new()
var _paint := ShaderMaterial.new()
var _more: Array[MultiMesh] = []
var _stills: Texture2DArray
var _shown: Dictionary[int, bool] = {}
var _clock := 0.0
var _station: PropStation
var _cell: Dictionary = {}
var _at := 0 # Which of the screens.
var _is_close := false
var _large: SecurityView
var _eye := Transform3D.IDENTITY


func _ready() -> void:
	net = SecurityNet.of(self)
	_make_screens()
	_make_signs()
	_make_station()
	net.tier_switched.connect(_switch)
	for tier: int in SecurityNet.TIERS:
		if not net.tiers_on[tier]:
			_switch(tier, false)


func _make_screens() -> void:
	var blank := Image.create_empty(SecurityNet.THUMB.x, SecurityNet.THUMB.y, true, Image.FORMAT_RGB565)
	var layers: Array[Image] = []
	for i: int in net.cameras.size():
		layers.append(blank)
	_stills = Texture2DArray.new()
	_stills.create_from_images(layers)
	_paint.shader = load("res://game/props/security/screen_wall.gdshader") as Shader
	_paint.set_shader_parameter(&"stills", _stills)
	var glass := QuadMesh.new()
	glass.size = GLASS
	glass.material = _paint
	_screens.transform_format = MultiMesh.TRANSFORM_3D
	_screens.use_custom_data = true
	_screens.mesh = glass
	_screens.instance_count = net.cells.size() * SecurityNet.SCREENS
	for i: int in net.cells.size():
		for slot: int in SecurityNet.SCREENS:
			var which := i * SecurityNet.SCREENS + slot
			_screens.set_instance_transform(which, net.place_of(net.cells[i]) * Transform3D(Basis.IDENTITY, spot(slot)))
			_screens.set_instance_custom_data(which, Color(-1.0, fmod(which * 0.618034, 1.0), -9.0, 1.0))
	_add_all("Screens", _screens)


## More screens, anywhere on the floor. Returns a number for each, for `show_on`.
func add_screens(places: Array[Transform3D], size: Vector2) -> PackedInt32Array:
	var many := MultiMesh.new()
	var glass := QuadMesh.new()
	glass.size = size
	glass.material = _paint
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = glass
	many.instance_count = places.size()
	var numbers := PackedInt32Array()
	for i: int in places.size():
		many.set_instance_transform(i, global_transform.affine_inverse() * places[i])
		many.set_instance_custom_data(i, Color(-1.0, fmod(i * 0.381966, 1.0), -9.0, 1.0))
		numbers.append(_more.size() * 100 + i)
	_more.append(many)
	_add_all("More%d" % _more.size(), many)
	return numbers


## Puts a camera on one of the screens from `add_screens`.
func show_on(number: int, index: int) -> void:
	_more[number / 100].set_instance_custom_data(number % 100, Color(index, randf(), _clock, 1.0))


## Where a cell's screen is: three across, from left to right, the top row first.
static func spot(slot: int) -> Vector3:
	return Vector3((slot % ROW - 1) * ACROSS, HIGH - slot / ROW * DOWN, DEEP)


func _add_all(id: String, many: MultiMesh) -> void:
	var node := MultiMeshInstance3D.new()
	node.name = id
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Every sign is painted on one sheet, once.
func _make_signs() -> void:
	var rows := ceili(net.cells.size() / float(SIGN_COLUMNS))
	var sheet := SubViewport.new()
	sheet.size = Vector2i(SIGN_COLUMNS * SIGN_PIXELS.x, rows * SIGN_PIXELS.y)
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sheet)
	var page := Control.new()
	page.draw.connect(_paint_signs.bind(page))
	sheet.add_child(page)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var plate := QuadMesh.new()
	plate.size = SIGN
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = "shader_type spatial;
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform vec2 share;
void vertex() { UV = (UV + INSTANCE_CUSTOM.xy) * share; }
void fragment() { ALBEDO = texture(sheet, UV).rgb; ROUGHNESS = 0.5; EMISSION = ALBEDO * 0.35; }"
	paint.set_shader_parameter(&"sheet", sheet.get_texture())
	paint.set_shader_parameter(&"share", Vector2(1.0 / SIGN_COLUMNS, 1.0 / rows))
	plate.material = paint
	many.mesh = plate
	many.instance_count = net.cells.size()
	for i: int in net.cells.size():
		many.set_instance_transform(i, net.place_of(net.cells[i]) * Transform3D(Basis.IDENTITY, SIGN_AT))
		many.set_instance_custom_data(i, Color(i % SIGN_COLUMNS, i / SIGN_COLUMNS, 0))
	_add_all("Signs", many)


func _paint_signs(page: Control) -> void:
	var bold := Lettering.font("sign")
	var brass := Color("d8b46a")
	for i: int in net.cells.size():
		var at := Vector2(i % SIGN_COLUMNS, i / SIGN_COLUMNS) * Vector2(SIGN_PIXELS)
		var cell := net.cells[i]
		var is_vacant: bool = int(cell.count) == 0
		page.draw_rect(Rect2(at, SIGN_PIXELS), Color("10191a"))
		page.draw_rect(Rect2(at + Vector2(5, 5), Vector2(SIGN_PIXELS) - Vector2(10, 10)), brass.darkened(0.45), false, 2.0)
		page.draw_string(bold, at + Vector2(16, 72), "%02d" % int(cell.number), HORIZONTAL_ALIGNMENT_LEFT, 90, 56, brass)
		var lines := String(cell.title).split(" / ")
		var most := mini(30, 66 / lines.size())
		for line: int in lines.size():
			var size := most
			while size > 13 and bold.get_string_size(lines[line], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > SIGN_PIXELS.x - 122:
				size -= 1
			var middle := 52.0 + (line - (lines.size() - 1) / 2.0) * most * 1.15
			page.draw_string(bold, at + Vector2(106, middle + size * 0.36), lines[line], HORIZONTAL_ALIGNMENT_LEFT, SIGN_PIXELS.x - 116, size,
					Color("5d6a66") if is_vacant else Color("dfe6dc"))


## Things to press in each cell, sharing the one station that holds the camera.
func _make_station() -> void:
	for cell: Dictionary in net.cells:
		if int(cell.count) == 0:
			continue
		var screens := handle("Watch  " + String(cell.title).capitalize(), Vector3(2.9, DOWN * TALL + 0.09, 0.3), Vector3.ZERO, _watch.bind(cell))
		screens.name = "Cell%d" % int(cell.number)
		screens.transform = net.place_of(cell) * Transform3D(Basis.IDENTITY, Vector3(0, MIDDLE, DEEP + 0.02))
	_station = PropStation.new()
	_station.name = "Station"
	_station.hint = "Arrows choose a screen     Space looks closer"
	_station.view = Marker3D.new()
	_station.add_child(_station.view)
	_station.collision_layer = 0 # Used only through the cells.
	add_child(_station)
	_station.transform = net.place_of(net.cells[1])
	_station.pressed.connect(_on_key)
	_station.finished.connect(_leave)
	_large = SecurityView.new()
	_large.size = GLASS
	_large.hide()
	add_child(_large)


func _watch(player: Player, cell: Dictionary) -> void:
	if not net.tiers_on[cell.tier]:
		Captions.say(self, "This tier is switched off.")
		return
	_cell = cell
	_at = 0
	_is_close = false
	_station.transform = net.place_of(cell)
	_eye = _wanted_eye()
	_station.aim(_eye)
	_station.use(player)
	sound("click", _station.position + Vector3.UP * 1.4, -12.0)
	_choose(0)


func _wanted_eye() -> Transform3D:
	var here := Vector3(0, MIDDLE, 1.3)
	var focus := spot(_at)
	if _is_close:
		here = focus + Vector3(0, 0, CLOSE)
	else:
		focus = Vector3(focus.x * 0.12, MIDDLE, DEEP)
	return global_transform * net.place_of(_cell) * Transform3D(Basis.looking_at(focus - here), here)


func _choose(slot: int) -> void:
	_at = clampi(slot, 0, SecurityNet.SCREENS - 1)
	var index := int(_cell.first) + _at % int(_cell.count)
	net.watch(index)
	_large.transform = net.place_of(_cell) * Transform3D(Basis.IDENTITY, spot(_at) + Vector3(0, 0, 0.003))
	_large.visible = _is_close
	if _is_close:
		_large.show_camera(index)
	_station.say_hint("%s     %s" % [_name_of(index), "Arrows look around     Space steps back" if _is_close
			else "Arrows choose a screen     Space looks closer"])


## Where floors share the cell, the floor goes with the room.
func _name_of(index: int) -> String:
	var camera := net.cameras[index]
	return "%s, %s" % [camera.name, SecurityNet.title_of(camera)] if " / " in String(_cell.title) else String(camera.name)


func _on_key(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and not event.is_echo():
		_is_close = not _is_close
		sound("click", _station.position + Vector3.UP * 1.4, -14.0)
		_choose(_at)
	elif not _is_close:
		for key: Array in [[&"left", -1], [&"right", 1], [&"forward", -ROW], [&"back", ROW]]:
			if event.is_action_pressed(key[0]):
				var next := _at + int(key[1])
				if next >= 0 and next < SecurityNet.SCREENS:
					sound("click", _station.position + Vector3.UP * 1.4, -16.0)
					_choose(next)


func _leave() -> void:
	_large.hide()
	_large.rest()
	net.watch(-1)


func _process(delta: float) -> void:
	_clock += delta
	_paint.set_shader_parameter(&"now", _clock)
	for pair: Array in net.take_small(EACH_FRAME if delta < 0.1 else EACH_FRAME * 10):
		_stills.update_layer(pair[1] as Image, pair[0])
		_light(pair[0])
	if _station.in_use():
		if _is_close:
			_large.look(_station.stick() * 34.0 * delta)
		_eye = _eye.interpolate_with(_wanted_eye(), 1.0 - exp(-9.0 * delta))
		_station.aim(_eye)


## Shows a camera's still on its screen, now that it has come. A floor with few
## cameras has them on several screens, each turned its own way.
func _light(index: int) -> void:
	var cell := net.cell_of(index)
	if cell.is_empty():
		return
	for slot: int in range(index - int(cell.first), SecurityNet.SCREENS, int(cell.count)):
		var which := (int(cell.number) - 1) * SecurityNet.SCREENS + slot
		var old := _screens.get_instance_custom_data(which)
		_screens.set_instance_custom_data(which, Color(index, old.g, _clock, old.a))


## The screens of a tier go one cell after another.
func _switch(tier: int, on: bool) -> void:
	for i: int in net.cells.size():
		if int(net.cells[i].tier) != tier:
			continue
		for slot: int in SecurityNet.SCREENS:
			var which := i * SecurityNet.SCREENS + slot
			var old := _screens.get_instance_custom_data(which)
			_screens.set_instance_custom_data(which, Color(old.r, old.g, _clock, 1.0 if on else 0.0))
	sound("breaker", Vector3(0, Building.lift("security", tier) + 1.5, 0), 2.0)
