class_name FinaleTower
extends Node3D
## The building as a model that could be held, about 1.4 m tall above its street, with a row of
## windows for every level from B18 to 95. The model comes from tools/finale/p94_tower.py. Its
## origin is the street, and its door faces +Z.
##
##   var tower := FinaleTower.new()
##   add_child(tower)
##   tower.light("arcade")            # All storeys of that floor. light("arcade", 0.0) puts them out.
##   tower.show_visited()             # Every floor visited but the one given up.
##   tower.height_of("arcade")        # Where its windows are, above the street.

## The windows of a floor began to light up.
signal lit(floor_id: String)

const MODEL := "res://art/models/finale_paradiso/tower.glb"
const PLACES := "res://data/finale/p94_tower.json"
const SHADER := preload("res://game/props/finale/paradiso/d94_tower.gdshader")
const LOW := -18
const COUNT := 128
const FOOT := -0.35 ## The tips of its roots.
const TOP := 1.41 ## The star on its mast.
const WIDE := 0.36 ## Across the street it stands on.
const HEIGHTS := 512

static var _places: Dictionary = {}

## Brightness of all windows together, and of the star on the mast.
var strength := 1.15:
	set(to):
		strength = to
		material.set_shader_parameter(&"strength", to)
var material := ShaderMaterial.new()

var _now := PackedFloat32Array() # For each level, from LOW up.
var _goal := PackedFloat32Array()
var _flare := PackedFloat32Array() # A window is brightest just after it lights.
var _pace := PackedFloat32Array()
var _colors := PackedColorArray()
var _image: Image
var _texture: ImageTexture


static func places() -> Dictionary:
	if _places.is_empty():
		_places = Building.read_json(PLACES)
	return _places


## Every floor of the building in the order the player first came to it. A save keeps this order
## since Visited.remember. Floors that were visited before that come first, from the lowest up,
## and those of the finale in the order they are walked.
static func route() -> Array[String]:
	var known: Array = Facts.value(Visited.ORDER, [])
	var result: Array[String] = []
	for stop: Dictionary in Building.stops() + Building.finale():
		var id := String(stop.floor)
		if id not in result and id not in known and Visited.has(int(stop.level)):
			result.append(id)
	for id: String in known:
		if id not in result and Visited.has_floor(id):
			result.append(id)
	return result


## What a floor is called, or nothing if the player has not been there.
static func name_of(floor_id: String) -> String:
	if not Visited.has_floor(floor_id):
		return ""
	var called: Dictionary = Building.data().get("directory", {})
	return String(called.get(floor_id, Building.storeys(floor_id)[0].name))


func _init() -> void:
	_now.resize(COUNT)
	_goal.resize(COUNT)
	_flare.resize(COUNT)
	_pace.resize(COUNT)
	_colors.resize(COUNT)
	for stop: Dictionary in Building.stops() + Building.finale():
		_colors[int(stop.level) - LOW] = Color(String(places().colors.get(stop.floor, "#ffd080"))).lerp(Color("#ffc474"), 0.42)
	material.shader = SHADER
	material.set_shader_parameter(&"levels", _heights())
	material.set_shader_parameter(&"reach", Vector2(FOOT, TOP))
	material.set_shader_parameter(&"strength", strength)
	_image = Image.create_empty(COUNT, 1, false, Image.FORMAT_RGBAF)
	_texture = ImageTexture.create_from_image(_image)
	material.set_shader_parameter(&"lights", _texture)


func _ready() -> void:
	var scene := (load(MODEL) as PackedScene).instantiate()
	for piece: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var copy := MeshInstance3D.new()
		copy.mesh = (piece as MeshInstance3D).mesh
		copy.material_override = material
		copy.lod_bias = 8.0
		add_child(copy)
	scene.free()
	_draw()


func _process(delta: float) -> void:
	var moving := false
	for i: int in COUNT:
		if _now[i] == _goal[i] and _flare[i] == 0.0:
			continue
		moving = true
		_now[i] = move_toward(_now[i], _goal[i], delta * _pace[i])
		_flare[i] = 0.0 if _flare[i] < 0.01 else _flare[i] * exp(-delta * 1.7)
	_draw()
	if not moving:
		set_process(false)


## Lights all windows of a floor, over some seconds. With `flare` they are brighter at first.
func light(floor_id: String, amount := 1.0, seconds := 0.5, flare := 0.0) -> void:
	for stop: Dictionary in Building.storeys(floor_id):
		light_level(int(stop.level), amount, seconds, flare)
	if amount > 0.0:
		lit.emit(floor_id)


func light_level(level: int, amount := 1.0, seconds := 0.5, flare := 0.0) -> void:
	var i := level - LOW
	_goal[i] = amount
	_flare[i] = maxf(_flare[i], flare)
	if seconds <= 0.0:
		_now[i] = amount
		_draw()
	_pace[i] = 1.0 / maxf(seconds, 0.01)
	set_process(true)


## Every floor the player has been to is lit, but for the one given up.
func show_visited() -> void:
	for id: String in route():
		if id != Finale.given_up():
			light(id, 1.0, 0.0)


func is_lit(floor_id: String) -> bool:
	var stops := Building.storeys(floor_id)
	return not stops.is_empty() and _goal[int(stops[0].level) - LOW] > 0.0


## The middle of a floor's windows above the street, in this node's meters.
func height_of(floor_id: String) -> float:
	var stops := Building.storeys(floor_id)
	return (_edge(int(stops[0].level), 0) + _edge(int(stops[-1].level), 1)) / 2.0


## The color of a floor's light.
func color_of(floor_id: String) -> Color:
	return _colors[int(Building.storeys(floor_id)[0].level) - LOW]


## The floor whose windows are at a height above the street, or nothing.
func floor_at(height: float) -> String:
	for id: String in places().levels:
		var edges: Array = places().levels[id]
		if height >= float(edges[0]) and height < float(edges[1]):
			return String(Building.stop_at(int(id)).get("floor", ""))
	return ""


## The floor that somebody looks at, from a place in the world and along a way, or nothing.
func seen_from(eye: Vector3, way: Vector3) -> String:
	var from := to_local(eye)
	var along := global_basis.inverse() * way
	var flat := Vector2(along.x, along.z)
	if flat.length() < 0.05:
		return ""
	var far := -Vector2(from.x, from.z).dot(flat) / flat.length_squared()
	var point := from + along * far
	return floor_at(point.y) if far > 0.0 and Vector2(point.x, point.z).length() < WIDE / 2.0 else ""


func _edge(level: int, which: int) -> float:
	return float(places().levels[str(level)][which])


func _draw() -> void:
	for i: int in COUNT:
		var amount := _now[i] * (1.0 + _flare[i]) + _flare[i] * 0.2
		var color := _colors[i].srgb_to_linear() * amount
		_image.set_pixel(i, 0, Color(color.r, color.g, color.b, amount))
	_texture.update(_image)


## For each height the level that lies there, as a picture for the shader.
func _heights() -> ImageTexture:
	var image := Image.create_empty(HEIGHTS, 1, false, Image.FORMAT_RF)
	var middles: Array[Vector2] = []
	for id: String in places().levels:
		var edges: Array = places().levels[id]
		middles.append(Vector2((float(edges[0]) + float(edges[1])) / 2.0, int(id) - LOW))
	middles.sort_custom(func(one: Vector2, other: Vector2) -> bool: return one.x < other.x)
	var next := 0
	for i: int in HEIGHTS:
		var y := lerpf(FOOT, TOP, (i + 0.5) / HEIGHTS)
		while next < middles.size() - 1 and middles[next].x < y:
			next += 1
		var a := middles[maxi(next - 1, 0)]
		var b := middles[next]
		image.set_pixel(i, 0, Color(lerpf(a.y, b.y, clampf((y - a.x) / maxf(b.x - a.x, 0.0001), 0.0, 1.0)), 0, 0))
	return ImageTexture.create_from_image(image)
