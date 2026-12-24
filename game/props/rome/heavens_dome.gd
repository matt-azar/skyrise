class_name RomeHeavens
extends Prop
## The firmament: a canvas dome with the real stars on it, thrown there by a pierced copper
## lamp. It also keeps what the machines up here do to the Rome below: the wind and rain
## that are heard out of doors, and Caesar's comet.
##
## Places among the stars are unit vectors: x toward right ascension 0, z toward the
## northern star. The machine turns on that star itself, so it stays exactly still.

signal changed(what: StringName)

const GROUP := &"rome_heavens"
const STARS := "res://data/julius_caesar/heavens_stars.json"
const FLOOR := "res://data/floors/julius_caesar.json"
const LAMP := Vector3(0, 1.3, 0)
const RIM := 2.95
const DOME := Vector3(5.45, 2.05, 5.45)
const LATITUDE := 42.0
const IDES := 8.6 # The hour of the sky at nine in the evening on the fourteenth of March.
const DRIFT := 0.0035 # Hours of sky a second, when nobody turns the wheel.
const COMET := Vector2(80.0, 63.0) # Right ascension and declination of its head, in degrees.
const MOON := Vector2(172.0, 6.0)
const RIM_WORDS := "THE SKIES ARE PAINTED WITH UNNUMBER’D SPARKS, THEY ARE ALL FIRE, AND EVERY ONE DOTH SHINE; BUT THERE’S BUT ONE IN ALL DOTH HOLD HIS PLACE."

## How far the sky has gone round, in hours.
var hour := IDES
var spin := 0.0
var figures := false
var comet := false
var moon := 0.5
var moon_lit := true
## The northern star has been found.
var found := false
var stars: Array = []
var places := PackedVector3Array()
var figure_names: Array[String] = []

var _materials: Dictionary[String, ShaderMaterial] = {}
var _rome: Rome
var _far: Array[MeshInstance3D] = []
var _winds: Dictionary[StringName, AudioStreamPlayer] = {}
var _on: Dictionary = {} # Which machines are left running.
var _comet_node: MeshInstance3D
var _moon_node: MeshInstance3D
var _flash := 0.0
var _listen := 0.0


static func of(node: Node) -> RomeHeavens:
	return node.get_tree().get_first_node_in_group(GROUP) as RomeHeavens if node.is_inside_tree() else null


## A machine up here by its short name, or null.
static func machine(node: Node, id: StringName) -> Node:
	return node.get_tree().get_first_node_in_group(StringName("rome_heavens_" + id))


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_read_stars()
	for id: String in ["dome", "stars", "lines", "comet", "moon", "comet_far"]:
		var made := ShaderMaterial.new()
		made.shader = load("res://game/props/rome/heavens_%s.gdshader" % id) as Shader
		_materials[id] = made
	for one: Array in [["lines", &"glow"], ["lines", &"drawn"], ["stars", &"pole"], ["comet", &"grow"], ["comet_far", &"grow"]]: # So that they can be tweened.
		_materials[one[0]].set_shader_parameter(one[1], 0.0)
	var outline := PackedVector2Array()
	for i: int in 17:
		var angle := PI / 2.0 * i / 16.0
		outline.append(Vector2(cos(angle) * DOME.x, RIM + sin(angle) * DOME.y))
	_show_on_dome(Shapes.lathe(outline, _materials.dome, 48), "Night")
	_show_on_dome(_star_mesh(), "Lines")
	_make_stars()
	_comet_node = _show_on_dome(_patch(COMET, Vector2(-26, 11), 24, _materials.comet, 0.12), "Comet")
	_moon_node = _show_on_dome(_patch(MOON, Vector2(8.4, 8.4), 6, _materials.moon, 0.5), "Moon")
	_write_rim()
	remember()
	_rome = Rome.of(self)
	if _rome != null:
		_rome.weather_changed.connect(func(_storm: float) -> void: _show())
		_rome.lightning.connect(func(strength: float) -> void: _flash = strength)
		_hang_far_comets()
	_show()


func _process(delta: float) -> void:
	_listen -= delta
	if _listen <= 0.0:
		_listen = 0.5
		_blow()
	if not RomeHeavensKit.is_near(self, 60.0):
		return
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 1.4, 0.0)
		_materials.dome.set_shader_parameter(&"flash", _flash * _flash)
	hour = fposmod(hour + (spin + DRIFT) * delta, 24.0)
	_turn()


## Where in the loft a place among the stars is, seen from the lamp.
func turned() -> Basis:
	var angle := TAU * hour / 24.0
	var high := deg_to_rad(LATITUDE)
	return Basis(
		Vector3(-sin(angle), cos(high) * cos(angle), sin(high) * cos(angle)),
		Vector3(cos(angle), cos(high) * sin(angle), sin(high) * sin(angle)),
		Vector3(0, sin(high), -cos(high)))


## The spot on the canvas where a star's light lands, in the world.
func spot(place: Vector3) -> Vector3:
	var way := turned() * place
	var o := (LAMP - Vector3(0, RIM, 0)) / DOME
	var d := way / DOME
	var b := o.dot(d)
	var t := (-b + sqrt(maxf(b * b - d.dot(d) * (o.dot(o) - 1.0), 0.0))) / d.dot(d)
	return to_global(LAMP + way * t)


func is_up(place: Vector3) -> bool:
	return to_local(spot(place)).y > RIM + 0.12


## The star that someone looks at, or -1. Bright ones are easier to hit.
func star_at(from: Vector3, way: Vector3) -> int:
	var best := -1
	var least := 1.0
	for i: int in stars.size():
		if not is_up(places[i]):
			continue
		var away := rad_to_deg((spot(places[i]) - from).normalized().angle_to(way))
		var reach := 2.4 - 0.25 * float(stars[i][3])
		if away / reach < least:
			least = away / reach
			best = i
	return best


func looks_at_moon(from: Vector3, way: Vector3) -> bool:
	return moon_lit and is_up(place_of(MOON)) and rad_to_deg((spot(place_of(MOON)) - from).normalized().angle_to(way)) < 2.5


func looks_at_comet(from: Vector3, way: Vector3) -> bool:
	return comet and is_up(place_of(COMET)) and rad_to_deg((spot(place_of(COMET)) - from).normalized().angle_to(way)) < 3.0


## Lights up the lines of one figure for a while.
func show_figure(index: int) -> void:
	_materials.lines.set_shader_parameter(&"chosen", float(index))
	var tween := create_tween()
	tween.tween_property(_materials.lines, "shader_parameter/glow", 1.0, 0.3).from(0.0)
	tween.tween_property(_materials.lines, "shader_parameter/glow", 0.0, 2.5).set_delay(3.0)


func draw_figures(now: bool) -> void:
	figures = now
	create_tween().tween_property(_materials.lines, "shader_parameter/drawn", 1.0 if now else 0.0, 0.8)


func find_pole() -> void:
	var first := not found
	found = true
	create_tween().tween_property(_materials.stars, "shader_parameter/pole", 0.5, 2.5).from(2.0)
	if first and _rome != null:
		_rome.tell(&"northern_star")
	changed.emit(&"pole")


## Hangs Caesar's comet, or takes it down. Everybody out of doors can see it too.
func hang_comet(now: bool, at_once := false) -> void:
	comet = now
	var tween := create_tween()
	_comet_node.show()
	for id: String in ["comet", "comet_far"]:
		tween.parallel().tween_property(_materials[id], "shader_parameter/grow", 1.0 if now else 0.0, 0.01 if at_once else 4.0)
	tween.tween_callback(_show)
	if _rome != null:
		_rome.memory["heavens_comet"] = now
		if not at_once:
			_rome.tell(&"comet", {"hung": now})
	for card: MeshInstance3D in _far:
		card.visible = now
	changed.emit(&"comet")


func set_moon(phase: float, shining: bool) -> void:
	moon = fposmod(phase, 1.0)
	moon_lit = shining
	_show()
	changed.emit(&"moon")


## A machine was set going or stopped. The wind and rain are heard all over Rome.
func set_running(id: StringName, now: bool) -> void:
	_on[String(id)] = now
	if _rome != null:
		_rome.memory["heavens_" + id] = now
		_rome.tell(&"weather", {"what": id, "on": now})
	_blow()


func capture() -> Dictionary:
	return {"hour": hour, "figures": figures, "comet": comet, "moon": moon, "moon_lit": moon_lit, "found": found, "on": _on}


func restore(state: Dictionary) -> void:
	hour = float(state.get("hour", hour))
	moon = float(state.get("moon", moon))
	moon_lit = bool(state.get("moon_lit", moon_lit))
	found = bool(state.get("found", found))
	_on = (state.get("on", {}) as Dictionary).duplicate()
	figures = bool(state.get("figures", figures))
	_materials.lines.set_shader_parameter(&"drawn", 1.0 if figures else 0.0)
	hang_comet(bool(state.get("comet", comet)), true)
	_show()


## A place among the stars from degrees of right ascension and declination.
func place_of(at: Vector2) -> Vector3:
	return _lean * _place(at)


var _lean := Basis.IDENTITY


static func _place(at: Vector2) -> Vector3:
	var a := deg_to_rad(at.x)
	var d := deg_to_rad(at.y)
	return Vector3(cos(d) * cos(a), cos(d) * sin(a), sin(d))


func _read_stars() -> void:
	var data := Building.read_json(STARS)
	stars = data.stars
	for figure: Dictionary in data.figures:
		figure_names.append(String(figure.name))
	# The real one is three quarters of a degree off the pole. This one is not.
	_lean = Basis(Quaternion(_place(Vector2(stars[0][1], stars[0][2])), Vector3(0, 0, 1)))
	for star: Array in stars:
		places.append(place_of(Vector2(star[1], star[2])))


## Red, white and blue, from the way astronomers measure it.
static func _color(b_v: float) -> Color:
	var cold := Color(0.62, 0.74, 1.0).lerp(Color(1.0, 0.98, 0.95), clampf((b_v + 0.3) / 0.8, 0.0, 1.0))
	return cold.lerp(Color(1.0, 0.62, 0.34), clampf((b_v - 0.5) / 1.1, 0.0, 1.0))


func _make_stars() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1599
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	card.material = _materials.stars
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = card
	const DUST := 1700 # Faint ones nobody named, thicker along the Milky Way.
	many.instance_count = stars.size() + DUST
	for i: int in stars.size():
		var mag := float(stars[i][3])
		var color := _color(float(stars[i][4]))
		color.a = clampf((2.2 - mag) / 2.5, 0.0, 1.0)
		var size := 0.052 + 0.30 * pow(2.0, -0.62 * (mag + 1.5))
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_color(i, color)
		many.set_instance_custom_data(i, Color(places[i].x, places[i].y, places[i].z, size))
	var pole := _lean * Vector3(-0.8677, -0.1981, 0.4560)
	for i: int in DUST:
		var at := Vector3(dice.randfn(), dice.randfn(), dice.randfn()).normalized()
		if i % 5 < 3:
			at = (at - pole * at.dot(pole) * 0.86).normalized()
		var color := _color(dice.randf_range(-0.2, 1.4)) * dice.randf_range(0.35, 0.8)
		color.a = 0.0
		many.set_instance_transform(stars.size() + i, Transform3D.IDENTITY)
		many.set_instance_color(stars.size() + i, color)
		many.set_instance_custom_data(stars.size() + i, Color(at.x, at.y, at.z, dice.randf_range(0.024, 0.05)))
	var node := MultiMeshInstance3D.new()
	node.name = "Stars"
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = _whole()
	add_child(node)


static func _whole() -> AABB:
	return AABB(Vector3(-DOME.x, RIM, -DOME.z), Vector3(DOME.x * 2, DOME.y, DOME.z * 2))


func _show_on_dome(mesh: Mesh, id: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = id
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = _whole()
	add_child(node)
	return node


## The lines of every figure, cut short so that the stars stand free.
func _star_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_LINES)
	tool.set_material(_materials.lines)
	var data := Building.read_json(STARS)
	for index: int in (data.figures as Array).size():
		for line: Array in data.figures[index].lines:
			var a := places[int(line[0])]
			var b := places[int(line[1])]
			var gap := minf(0.018 / a.angle_to(b), 0.3)
			var steps := maxi(ceili(rad_to_deg(a.angle_to(b)) / 3.0), 1)
			for i: int in steps:
				for end: int in [i, i + 1]:
					tool.set_uv(Vector2(index, 0))
					tool.add_vertex(a.slerp(b, lerpf(gap, 1.0 - gap, float(end) / steps)))
	return tool.commit()


## A curved card on the sky, `size` degrees across. `from` says how far along it `at` is.
func _patch(at: Vector2, size: Vector2, steps: int, material: Material, from: float) -> ArrayMesh:
	var middle := place_of(at)
	var east := Vector3(0, 0, 1).cross(middle).normalized()
	var north := middle.cross(east).normalized()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	var corner := func(u: float, v: float) -> void:
		tool.set_uv(Vector2(u, v))
		tool.add_vertex((middle + east * tan(deg_to_rad((u - from) * size.x)) - north * tan(deg_to_rad((v - 0.5) * size.y))).normalized())
	for i: int in steps:
		for j: int in steps:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				corner.call(float(i + step.x) / steps, float(j + step.y) / steps)
	return tool.commit()


## Caesar's words round the inside of the hoop, in gold.
func _write_rim() -> void:
	var said := RIM_WORDS.split(" ")
	var angle := deg_to_rad(-140.0)
	var step := deg_to_rad(280.0) / RIM_WORDS.length()
	for word: String in said:
		var middle := angle + step * word.length() / 2.0
		var way := Vector3(sin(middle), 0, -cos(middle))
		var label := words(word, 0.15, way * (DOME.x - 0.16) + Vector3(0, RIM - 0.13, 0), Color("c79a4c"), "serif_bold")
		label.rotation.y = atan2(-way.x, -way.z)
		label.visibility_range_end = 16.0
		angle += step * (word.length() + 1)


## A card with the comet under each painted sky below.
func _hang_far_comets() -> void:
	var data := Building.read_json(FLOOR)
	var holes: Array[Rect2] = []
	for well: Dictionary in data.get("wells", []):
		if String(well.id) == "forum_well":
			holes.append(Rect2(well.rect[0], well.rect[1], well.rect[2] - well.rect[0], well.rect[3] - well.rect[1]))
	var card := PlaneMesh.new()
	card.size = Vector2(6.0, 2.6)
	card.material = _materials.comet_far
	for room: Dictionary in data.rooms:
		if String(room.ceiling) != "rome_sky":
			continue
		var rect := Rect2(room.rect[0], room.rect[1], room.rect[2] - room.rect[0], room.rect[3] - room.rect[1])
		if rect.size.x < 6.5 or rect.size.y < 5.0:
			continue
		var storey := int(room.get("storey", 0))
		var at := rect.position + rect.size * Vector2(0.5, 0.38)
		if storey == 0 and holes.any(func(hole: Rect2) -> bool: return hole.grow(1.5).has_point(at)):
			continue
		var node := MeshInstance3D.new()
		node.mesh = card
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 30.0
		node.visible = false
		add_child(node)
		node.position = Vector3(at.x, 4.0 * (storey - 3) + float(room.get("height", 3.75)) - 0.025, at.y) - Vector3(position.x, 0, position.z)
		node.rotation.y = 0.6
		_far.append(node)


func _turn() -> void:
	var way := turned()
	for id: String in ["dome", "stars", "lines", "comet", "moon"]:
		_materials[id].set_shader_parameter(&"turn", way)


func _show() -> void:
	_turn()
	var storm := _rome.storm if _rome != null else 0.3
	for id: String in _materials:
		_materials[id].set_shader_parameter(&"storm", storm)
	_materials.stars.set_shader_parameter(&"pole", 0.5 if found else 0.0)
	_materials.moon.set_shader_parameter(&"phase", moon)
	_comet_node.visible = comet
	_moon_node.visible = moon_lit
	for card: MeshInstance3D in _far:
		card.visible = comet


## The wind and the rain, wherever the player is out of doors below.
func _blow() -> void:
	var outside := _rome != null and _rome.is_outdoors() and not RomeHeavensKit.is_near(self, 60.0)
	for id: String in ["wind", "rain"]:
		var wanted := outside and bool(_on.get(id, false))
		var speaker: AudioStreamPlayer = _winds.get(StringName(id))
		if wanted and speaker == null:
			Sounds.set_up()
			speaker = AudioStreamPlayer.new()
			speaker.stream = Sounds.stream("loop_rome_heavens_" + id)
			speaker.bus = Sounds.ROOM_BUS
			speaker.volume_db = -16.0
			add_child(speaker)
			speaker.play()
			_winds[StringName(id)] = speaker
		elif not wanted and speaker != null:
			speaker.queue_free()
			_winds.erase(StringName(id))
