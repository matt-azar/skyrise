class_name QuizSet
## Studio B, the set of Top Floor. The podiums, the board, the tower, the
## curtains and the audience are separate props that hear about the show through
## one group, so any of them may be missing.

const PATH := "res://data/tv_studio/quiz.json"
const GROUP := &"quiz_set"
const CLIMBS := "tv_quiz.climbs"
const ROWS := 10 # On the board of high climbs.

const NAVY := Color("#14213d")
const ORANGE := Color("#d06a28")
const MUSTARD := Color("#c79a3a")
const TEAL := Color("#2f6f73")
const CREAM := Color("#f0e6d0")
## Who stands at each podium, and their color on the tower.
const NAMES: Array[String] = ["IVY", "YOU", "GUS"]
const COLORS: Array[Color] = [Color("#57b9b4"), Color("#ff9a4a"), Color("#e8c050")]

enum Lights { STEADY, CHASE, RIPPLE, SPARKLE, FLASH }

const BULB_SHADER := "shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 tint : source_color;
uniform int mode = 1;
varying float lit;
void vertex() {
	float place = INSTANCE_CUSTOM.x;
	if (mode == 0) lit = 0.75;
	else if (mode == 1) lit = step(fract(place / 4.0 - TIME * 1.6), 0.5);
	else if (mode == 2) lit = 0.5 + 0.5 * sin(place * 0.45 - TIME * 5.0);
	else if (mode == 3) lit = step(0.55, fract(sin(floor(TIME * 7.0) * 3.7 + place * 12.9898) * 43758.5));
	else lit = step(fract(TIME * 4.0), 0.5);
}
void fragment() {
	ALBEDO = tint * mix(0.16, 1.9, lit);
}"

static var _data: Dictionary = {}
static var _paints: Dictionary[Color, ShaderMaterial] = {}
static var _bulb: Mesh
static var _shader: Shader


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


static func join(prop: Node, role: StringName) -> void:
	prop.add_to_group(GROUP)
	prop.add_to_group(role)


static func find(from: Node, role: StringName) -> Node3D:
	return from.get_tree().get_first_node_in_group(role) as Node3D if from.is_inside_tree() else null


## Tells every part of the set that has a function called `what`.
static func tell(from: Node, what: StringName, ...values: Array) -> void:
	if from.is_inside_tree():
		from.get_tree().callv(&"call_group", [GROUP, what] + values)


## Floor zero is the lobby.
static func floor_name(level: int) -> String:
	return "L" if level <= 0 else str(level)


## Rows of round bulbs that share one material for each color.
static func bulbs(parent: Node3D, places: PackedVector3Array, color := Color("#ffd9a0"), size := 0.05) -> MultiMeshInstance3D:
	if _bulb == null:
		_bulb = Shapes.sphere(Vector3.ONE, null, 8)
		_shader = Shader.new()
		_shader.code = BULB_SHADER
	if not _paints.has(color):
		_paints[color] = ShaderMaterial.new()
		_paints[color].shader = _shader
		_paints[color].set_shader_parameter(&"tint", color)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _bulb
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), places[i]))
		many.set_instance_custom_data(i, Color(i, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _paints[color]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(node)
	return node


static func set_lights(mode: Lights) -> void:
	for paint: ShaderMaterial in _paints.values():
		paint.set_shader_parameter(&"mode", mode)


## Evenly spaced places along a path, for bulbs.
static func along(path: Array[Vector3], gap: float) -> PackedVector3Array:
	var places := PackedVector3Array()
	var left := 0.0
	for i: int in path.size() - 1:
		var length := path[i].distance_to(path[i + 1])
		while left < length:
			places.append(path[i].lerp(path[i + 1], left / length))
			left += gap
		left -= length
	return places


## The best climbs as [name, level], the player's among them.
static func climbs() -> Array:
	var rows: Array = (data().climbs as Array).duplicate()
	for level: Variant in Facts.value(CLIMBS, []) as Array:
		# Ahead of anyone they tie with, except one.
		var place := 0
		while place < rows.size() and (int(rows[place][1]) > int(level) or (int(rows[place][1]) == int(level) and rows[place][0] == "IVY")):
			place += 1
		rows.insert(place, ["YOU", int(level)])
	return rows.slice(0, ROWS)


static func record(from: Node, level: int) -> void:
	var mine: Array = (Facts.value(CLIMBS, []) as Array).duplicate()
	mine.append(level)
	mine.sort()
	mine.reverse()
	Facts.put(CLIMBS, mine.slice(0, ROWS))
	tell(from, &"quiz_climbs")


## Turns a station made by Prop.station to face the back of its prop.
static func face_back(station: PropStation) -> void:
	var view := station.transform * station.view.transform
	station.rotation.y = PI
	station.view.transform = station.transform.affine_inverse() * view
