class_name YellowLight
extends Node3D
## The ceiling lights and the light they give.
##
## The surfaces read a map of the light drawn from above (light_map.gdshader). It is drawn
## again only when something changes, and the old map fades into the new one: at once for a
## switch, and too slowly to see when something has moved out of sight.

const PIXELS := Vector2i(240, 180)
const WALL_PIXELS := 16 # For each metre of the plan.
const PLATE := Vector2(40, 30)
const SLOWLY := 7.0
const LENS := Vector3(1.196, 0.035, 0.596)

## Where each light is now: x, z, and 1 if it lies along z.
var places: Array[Vector3] = []
## Bays that are switched off.
var dark: Array[String] = []
## x, z, how bright and reach, by name.
var lamps: Dictionary[String, Vector4] = {}
var failing := 1.0

var _fixtures: Array = []
var _maps: Array[SubViewport] = []
var _inks: Array[ShaderMaterial] = []
var _shown := 0
var _mix := 0.0
var _speed := 0.0
var _wait := 0
var _walls: Image
var _walls_texture: ImageTexture
var _lenses: MultiMesh
var _real: Array[Light3D] = []
var _flicker_left := 0.0
var _until_flicker := 4.0


func _ready() -> void:
	_fixtures = Yellow.plan().fixtures
	for one: Dictionary in _fixtures:
		places.append(_place(one, 0))
	_walls = Image.create_empty(int(PLATE.x) * WALL_PIXELS, int(PLATE.y) * WALL_PIXELS, false, Image.FORMAT_RG8)
	_walls_texture = ImageTexture.create_from_image(_walls)
	for i: int in 2:
		var ink := ShaderMaterial.new()
		ink.shader = preload("res://game/props/yellow/light_map.gdshader")
		ink.set_shader_parameter(&"walls", _walls_texture)
		_inks.append(ink)
		var map := SubViewport.new()
		map.size = PIXELS
		map.disable_3d = true
		map.use_hdr_2d = true
		map.transparent_bg = true
		map.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var sheet := ColorRect.new()
		sheet.size = PIXELS
		sheet.material = ink
		map.add_child(sheet)
		add_child(map)
		_maps.append(map)
	_lenses = MultiMesh.new()
	_lenses.transform_format = MultiMesh.TRANSFORM_3D
	_lenses.use_custom_data = true
	var lens := BoxMesh.new()
	lens.size = LENS
	lens.material = Blocks.material("yellow_troffer")
	_lenses.mesh = lens
	_lenses.instance_count = _fixtures.size()
	var drawn := MultiMeshInstance3D.new()
	drawn.name = "Lenses"
	drawn.multimesh = _lenses
	drawn.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drawn)
	_real.resize(_fixtures.size())
	if FloorManager.containing(self) != null:
		FloorManager.when_complete(_find_real)


func _find_real() -> void:
	var root := get_parent().get_parent().get_parent().get_node_or_null(^"Lights")
	for i: int in _fixtures.size():
		_real[i] = root.get_node_or_null("Tube%d" % i) as Light3D if root != null else null


func _exit_tree() -> void:
	for material: ShaderMaterial in YellowLook.materials():
		material.set_shader_parameter(&"light_a", null)
		material.set_shader_parameter(&"light_b", null)


static func _place(fixture: Dictionary, which: int) -> Vector3:
	var at: Array = (fixture.places as Array)[which]
	return Vector3(at[0], at[1], at[2])


func bay_of(index: int) -> String:
	return _fixtures[index].bay


## How bright one light is now. The failing one counts as on.
func level(index: int) -> float:
	return 0.0 if bay_of(index) in dark else float(_fixtures[index].level)


func is_on(bay: String) -> bool:
	return bay not in dark


func switch(bay: String, on: bool) -> void:
	if on == is_on(bay):
		return
	if on:
		dark.erase(bay)
	else:
		dark.append(bay)
	refresh(0.06)


func set_lamp(id: String, at: Vector3, bright: float, reach := 5.0) -> void:
	lamps[id] = Vector4(at.x, at.z, bright, reach)
	refresh(0.12)


## Moves a light to another of its places.
func move(index: int, which: int) -> void:
	places[index] = _place(_fixtures[index], which)
	refresh(SLOWLY)


## Roughly how much light falls on a point of the plan, for the hum.
func around(at: Vector2) -> float:
	var sum := 0.0
	for i: int in places.size():
		var apart := at.distance_to(Vector2(places[i].x, places[i].y))
		if apart < 6.0:
			sum += level(i) * (1.0 - apart / 6.0)
	return sum


## Draws the light again and fades to it.
func refresh(seconds: float) -> void:
	if _inks.is_empty() or not is_inside_tree():
		return
	if _speed != 0.0 or _wait > 0: # Something new before the last fade was over.
		_shown = 1 - _shown
	_draw_walls()
	var next := 1 - _shown
	_tell(_inks[next])
	_maps[next].render_target_update_mode = SubViewport.UPDATE_ONCE
	_mix = 0.0
	_speed = 1.0 / maxf(seconds, 0.01)
	_wait = 2 # Frames until the new map can be read.
	_draw_lenses()
	tell_materials()


## Shows the light as it is, without a fade.
func show_now() -> void:
	_draw_walls()
	for i: int in 2:
		_tell(_inks[i])
		_maps[i].render_target_update_mode = SubViewport.UPDATE_ONCE
	_mix = 0.0
	_speed = 0.0
	_wait = 0
	_draw_lenses()
	tell_materials()


func tell_materials() -> void:
	if not is_inside_tree():
		return
	var ground := global_position.y
	for material: ShaderMaterial in YellowLook.materials():
		material.set_shader_parameter(&"light_a", _maps[_shown].get_texture())
		material.set_shader_parameter(&"light_b", _maps[1 - _shown].get_texture())
		material.set_shader_parameter(&"light_mix", _mix)
		material.set_shader_parameter(&"ground", ground)
		material.set_shader_parameter(&"failing", failing)


func capture() -> Dictionary:
	return {"dark": dark, "places": places.map(func(at: Vector3) -> Array: return [at.x, at.y, at.z])}


func restore(state: Dictionary) -> void:
	dark.assign(state.get("dark", []))
	var saved: Array = state.get("places", [])
	if saved.size() == places.size():
		for i: int in saved.size():
			var at := Vector3(saved[i][0], saved[i][1], saved[i][2])
			for which: int in (_fixtures[i].places as Array).size(): # Only places it still has.
				if _place(_fixtures[i], which).distance_to(at) < 0.1:
					places[i] = at


func _process(delta: float) -> void:
	_flicker(delta)
	if _speed == 0.0:
		return
	if _wait > 0:
		_wait -= 1
		return
	_mix = minf(_mix + _speed * delta, 1.0)
	if _mix >= 1.0:
		_shown = 1 - _shown
		_mix = 0.0
		_speed = 0.0
		tell_materials()
		return
	for material: ShaderMaterial in YellowLook.materials():
		material.set_shader_parameter(&"light_mix", _mix)


## One light is about to go, and has been for years.
func _flicker(delta: float) -> void:
	_until_flicker -= delta
	var now := 1.0
	if _until_flicker <= 0.0:
		_flicker_left -= delta
		if _flicker_left <= 0.0:
			_flicker_left = randf_range(0.5, 1.8)
			_until_flicker = randf_range(3.0, 11.0)
		else:
			now = 0.25 if fmod(_flicker_left, 0.17) < 0.07 else (0.8 if fmod(_flicker_left, 0.41) < 0.2 else 1.05)
	if now != failing:
		failing = now
		for material: ShaderMaterial in YellowLook.materials():
			material.set_shader_parameter(&"failing", failing)


func _tell(ink: ShaderMaterial) -> void:
	var lights: Array[Vector4] = []
	for i: int in _fixtures.size():
		var bright := level(i)
		lights.append(Vector4(places[i].x, places[i].y, -bright if _fixtures[i].get("failing", false) else bright, places[i].z))
	ink.set_shader_parameter(&"fixtures", lights)
	ink.set_shader_parameter(&"count", lights.size())
	var glows: Array[Vector4] = []
	glows.assign(lamps.values().slice(0, 4))
	while glows.size() < 4:
		glows.append(Vector4.ZERO)
	ink.set_shader_parameter(&"lamps", glows)


func _draw_lenses() -> void:
	for i: int in places.size():
		var turn := Basis(Vector3.UP, PI / 2.0) if places[i].z > 0.5 else Basis.IDENTITY
		_lenses.set_instance_transform(i, Transform3D(turn, Vector3(places[i].x, 2.7 - LENS.y / 2.0 + 0.012, places[i].y)))
		_lenses.set_instance_custom_data(i, Color(level(i), 1.0 if _fixtures[i].get("failing", false) else 0.0, fmod(i * 0.377, 1.0)))
		if i < _real.size() and _real[i] != null:
			_real[i].visible = level(i) > 0.0
			_real[i].position = Vector3(places[i].x, _real[i].position.y, places[i].y)


## Walls and moving walls in red, furniture in green.
func _draw_walls() -> void:
	_walls.fill(Color.BLACK)
	for thing: Array in Yellow.plan().get("clutter", []):
		_fill(Rect2(thing[0], thing[1], thing[2], thing[3]), Color(0, 1, 0))
	for wall: Dictionary in Yellow.plan().walls:
		var line: Array = wall.line
		_fill(Rect2(line[0], line[1], 0, 0).expand(Vector2(line[2], line[3])).grow(0.1), Color(1, 0, 0))
	for column: Array in Yellow.plan().columns:
		_fill(Rect2(column[0], column[1], 0, 0).grow(column[2] / 2.0), Color(1, 0, 0))
	for low: Array in Yellow.plan().low:
		_fill(Rect2(low[0], low[1], 0, 0).expand(Vector2(low[2], low[3])).grow(0.1), Color(0.35, 0, 0))
	var yellow := get_parent() as Yellow
	if yellow != null and yellow.shift != null:
		for block: Array in yellow.shift.blocks():
			_fill(block[0], Color(block[1], 0, 0))
	_walls_texture.update(_walls)


func _fill(where: Rect2, ink: Color) -> void:
	var from := ((where.position + PLATE / 2.0) * WALL_PIXELS).round()
	var to := ((where.end + PLATE / 2.0) * WALL_PIXELS).round()
	_walls.fill_rect(Rect2i(Vector2i(from), Vector2i(to - from)), ink)
