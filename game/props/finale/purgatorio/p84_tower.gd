class_name P84Tower
extends Node3D
## The building, drawn in the dust: a row of windows for each level, with the basement below the street.
## A floor that the player knows is lit, and burns brighter the longer they have been there. Their
## favorites also have a flame, which can be put out. The lines and windows are in p84_land.gdshader.

const ROW := 0.25 ## All of this is also in the shader.
const FOOT := -12.0
const STREET := 9
const ROWS := 105
const FAVORITES := 6
const HALF := 2.9
const HALF_BELOW := 4.1
const FLAME := 0.85
const APART := 1.15 ## Between two flames.
const GOLD := Color("#ffcf87")

## One floor of the building that burns. Rows count from the foot of the drawing.
class Lit:
	var id := ""
	var title := ""
	var from := 0
	var to := 0
	var at := Vector3.ZERO ## Of its flame, from the act.
	var flame: MeshInstance3D
	var light: OmniLight3D
	var reach: P84Kneel
	var out := 0.0

var favorites: Array[Lit] = []

var _scenery: P84Scenery
var _dust: ShaderMaterial
var _rows := PackedFloat32Array()
var _picture: ImageTexture
var _name := Label3D.new()
var _named: Lit


static func row_of(level: int) -> int:
	return level + 9 if level < 0 else level + STREET


## What a floor is called where it stands alone. Only for floors the player has been to.
static func title_of(floor_id: String) -> String:
	var stops := Building.storeys(floor_id)
	for stop: Dictionary in stops:
		if Visited.has(int(stop.level)):
			return String((Building.data().get("directory", {}) as Dictionary).get(floor_id, Visited.title_of(stop)))
	return Visited.title_of(stops[0])


func set_up(scenery: P84Scenery, dust: ShaderMaterial, given: String) -> void:
	_scenery = scenery
	_dust = dust
	_rows.resize(128 * 4)
	var ids := Finale.favorites(FAVORITES + (1 if not given.is_empty() else 0))
	if ids.is_empty(): # Nobody comes here without having been in the lobby.
		ids.append("lobby")
	ids.erase(given)
	_light_floors(ids, given)
	_picture = ImageTexture.create_from_image(_image())
	_dust.set_shader_parameter(&"levels", _picture)
	_name.font = Lettering.font("garamond_italic")
	_name.font_size = 96
	_name.pixel_size = 0.0021
	_name.outline_size = 26
	_name.outline_modulate = Color(0.10, 0.055, 0.04, 0.0)
	_name.modulate = Color(1.7, 1.1, 0.55, 0.0)
	_name.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	add_child(_name)


## Puts a floor's windows out from the far ends of its rows toward the flame. 1 is dark.
func put_out(one: Lit, share: float) -> void:
	one.out = share
	_dust.set_shader_parameter(&"hand", Vector4(one.at.x, one.at.z, absf(one.at.z) + (HALF_BELOW if one.from < STREET else HALF) + 0.3, 0.0))
	for row: int in range(one.from, one.to + 1):
		_rows[row * 4 + 3] = share
	_picture.update(_image())
	if one.flame != null:
		one.flame.set_instance_shader_parameter(&"life", clampf(1.0 - share * 0.92, 0.0, 1.0))
		one.flame.set_instance_shader_parameter(&"nervous", sin(share * PI) + share * 0.4)
		one.light.light_energy = (1.0 - share) * FLAME


## The flame is gone, and its floor stays dark.
func darken(one: Lit) -> void:
	put_out(one, 1.0)
	for row: int in range(one.from, one.to + 1):
		_rows[row * 4] = 0.0
	_picture.update(_image())
	one.flame.visible = false
	one.light.visible = false


func dim(to: float) -> void:
	for one: Lit in favorites:
		if one.flame.visible:
			one.flame.set_instance_shader_parameter(&"life", to)
			one.light.light_energy = FLAME * to


## Nothing more can be put out.
func close() -> void:
	for one: Lit in favorites:
		one.reach.enabled = false
		one.reach.collision_layer = 0


## Writes a floor's name in the dust beyond its flame, for whoever looks at it from `eye`.
func show_name(one: Lit, eye: Vector3) -> void:
	if one == _named:
		return
	_named = one
	var fade := create_tween()
	if one == null:
		fade.tween_property(_name, "modulate:a", 0.0, 0.5)
		fade.parallel().tween_property(_name, "outline_modulate:a", 0.0, 0.5)
		return
	var away := one.at - eye
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
	_name.text = one.title
	_name.basis = Basis(away.cross(Vector3.UP), away, Vector3.UP)
	_name.position = one.at + away * 0.74 + Vector3.UP * 0.05
	_name.modulate.a = 0.0
	_name.outline_modulate.a = 0.0
	fade.tween_property(_name, "modulate:a", 1.0, 0.7)
	fade.parallel().tween_property(_name, "outline_modulate:a", 0.8, 0.7)


## The rows, and below them how warm they make the dust at each, from four rows before the first to three after the last.
func _image() -> Image:
	var both := _rows.duplicate()
	both.resize(128 * 4 * 2)
	for row: int in range(-4, ROWS + 4):
		var warm := 0.0
		for i: int in range(maxi(-3, -row), mini(3, ROWS - 1 - row) + 1):
			var bright := _rows[(row + i) * 4]
			warm += bright * bright * (1.0 - _rows[(row + i) * 4 + 3]) * exp(-i * i * 0.16)
		both[(128 + row + 4) * 4] = warm
	return Image.create_from_data(128, 2, false, Image.FORMAT_RGBAF, both.to_byte_array())


func _light_floors(ids: Array[String], given: String) -> void:
	var done: Dictionary[String, bool] = {}
	var most := 1.0
	for stop: Dictionary in Building.stops():
		most = maxf(most, float(Facts.value(Finale.SECONDS + String(stop.floor), 0.0)))
	for stop: Dictionary in Building.stops() + Building.finale():
		var id := String(stop.floor)
		if done.has(id) or int(stop.level) < -9:
			continue
		done[id] = true
		var stops := Building.storeys(id)
		var chosen := ids.find(id)
		if not Visited.has_floor(id) and chosen < 0:
			continue
		var share := sqrt(float(Facts.value(Finale.SECONDS + id, 0.0)) / most)
		var bright := 0.34 + 0.3 * share if chosen < 0 else 1.25 - chosen * 0.05
		if Finale.includes(int(stop.level)):
			bright = 0.2
		for storey: Dictionary in stops:
			var row := row_of(int(storey.level))
			_rows[row * 4] = 0.0 if id == given else bright
			_rows[row * 4 + 1] = 1.0 if chosen >= 0 else 0.15 + 0.6 * share
			_rows[row * 4 + 2] = fposmod(hash(id) * 0.00137, 1.0)
		if chosen >= 0:
			_kindle(id, row_of(int(stops[0].level)), row_of(int(stops[-1].level)))


## A favorite gets a flame that stands in one of its windows, not too near another.
func _kindle(id: String, from: int, to: int) -> void:
	var one := Lit.new()
	one.id = id
	one.title = title_of(id)
	one.from = from
	one.to = to
	var x := FOOT + (from + to + 1) * 0.5 * ROW
	var best := -1.0
	for i: int in 9:
		var z := (i - 4) * 0.5
		var near := 3.0 - 0.12 * absf(z - 1.4 * sin(hash(id) % 100))
		for other: Lit in favorites:
			near = minf(near, Vector2(x - other.at.x, z - other.at.z).length())
		if near > best:
			best = near
			one.at = P84Ground.of().on(x, z, 0.02)
	one.flame = _scenery.flame(Vector3.ZERO, 0.62, self)
	one.flame.position = one.at
	one.light = _scenery.lamp(Vector3(0, 0.45, 0), Color("#ff9a4a"), FLAME, 4.2, one.flame)
	one.light.distance_fade_enabled = false
	one.reach = P84Kneel.new()
	one.reach.prompt = "Hold to put out " + one.title
	one.reach.position = one.at
	add_child(one.reach)
	var wide := HALF_BELOW if from < STREET else HALF
	Blocks.add_shape(one.reach, "Rows", Vector3((to - from + 1) * ROW - 0.02, 0.16, wide * 2.0), Vector3(0, 0.05, -one.at.z))
	Blocks.add_shape(one.reach, "Flame", Vector3(0.36, 0.55, 0.36), Vector3(0, 0.25, 0))
	favorites.append(one)
