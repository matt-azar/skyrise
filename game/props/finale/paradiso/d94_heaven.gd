class_name D94Heaven
extends Prop
## The sky of level 94 and the ring that the player stands on: stars in their real places, the
## figures that Dürer drew for them on a crystal sphere, the seven spheres passed below with the
## earth in the middle, and the garden of lights of canto 23. `D94Heaven.of(node)` finds it.
##
## The sky is turned so that the Twins stand upright in the north, where the player looks first.
## Everything about it is in ecliptic coordinates, as in tools/finale/p94_sky.py.

const RING := "res://art/models/finale_paradiso/ring.glb"
const STARS := "res://data/finale/p94_stars.bin"
const FIGURES := "res://data/finale/p94_sky.json"
const PICTURE := "res://art/textures/finale_stars/%s.png"
const DOME := preload("res://game/props/finale/paradiso/d94_dome.gdshader")
const STAR := preload("res://game/props/finale/paradiso/d94_star.gdshader")
const SPHERES := preload("res://game/props/finale/paradiso/d94_spheres.gdshader")
const GOLD := preload("res://game/props/finale/paradiso/d94_gold.gdshader")
const FLOOR := preload("res://game/props/finale/paradiso/d94_floor.gdshader")
const SUN := preload("res://game/props/finale/paradiso/d94_sun.gdshader")
const HERE := Vector3(0, 1.67, 10.4) ## Where the sky is seen from without any error.
const DOME_FAR := 500.0
const TWINS := Vector2(104.0, 4.0) # Their longitude and latitude.
const TWINS_UP := 27.0 # Degrees above the horizon in the north.
const LEAN := 24.0 # How far the sky is rolled, so that they stand.
const SEVEN := Vector3(0, -62, -115) ## The middle of the spheres.
const RADII: Array[float] = [9.5, 15.5, 21.5, 28.5, 36.0, 44.0, 53.0]
const COLORS: Array[String] = ["#d8e6ff", "#86e0a0", "#ff8f9c", "#ffc233", "#ff4530", "#a8c8ff", "#ffd27c"]
const PLANETS: Array[float] = [0.75, 0.55, 0.7, 1.7, 0.75, 1.1, 1.0] # Larger than they are.
const ROUND: Array[float] = [90.0, 140.0, 190.0, 260.0, 380.0, 560.0, 800.0] # Seconds.
const GARDEN := Vector3(6, 66, 92) ## The rose of lights, over the way in.
const LANDINGS: Array[float] = [0.0, -130.0]
const LANDING_AT := 17.9

## How far the sky is turned about the pole of the ecliptic, in radians. The globe turns it.
var turned := 0.0:
	set(to):
		turned = to
		_turn_sky()
var figures: Array[Dictionary] = []
## While somebody looks at something else that lies in front of the sky.
var quiet := false

var _shaders: Array[ShaderMaterial] = [] # Everything that shows or mirrors the sky.
var _dome := ShaderMaterial.new()
var _stars := ShaderMaterial.new()
var _spheres := ShaderMaterial.new()
var _metal := ShaderMaterial.new()
var _paving: Array[ShaderMaterial] = []
var _pivot: Node3D # Turns with the sky.
var _names: Image
var _title: Label3D
var _looked := 0
var _since := 0.0
var _shown := 0.0
var _went := 0.0
var _crown: FinaleSouls
var _time := 0.0
var _data: Image


static func of(node: Node) -> D94Heaven:
	return node.get_tree().get_first_node_in_group(&"d94_heaven") as D94Heaven


## Where a place in the sky is, before the globe turns it: a direction in this prop.
static func way_of(longitude: float, latitude: float) -> Vector3:
	return base() * _ecliptic(longitude, latitude)


## A direction by compass and height, in degrees: 0 is north, 90 east.
static func toward(compass: float, height: float) -> Vector3:
	var a := deg_to_rad(compass)
	var h := deg_to_rad(height)
	return Vector3(sin(a) * cos(h), sin(h), -cos(a) * cos(h))


static func base() -> Basis:
	var lon := deg_to_rad(TWINS.x)
	var lat := deg_to_rad(TWINS.y)
	var there := _ecliptic(TWINS.x, TWINS.y)
	var east := Vector3(-sin(lon), cos(lon), 0)
	var north := Vector3(-sin(lat) * cos(lon), -sin(lat) * sin(lon), cos(lat))
	var up := deg_to_rad(TWINS_UP)
	var roll := deg_to_rad(LEAN)
	var over := Vector3(0, cos(up), sin(up))
	var to_there := Vector3(0, sin(up), -cos(up))
	var to_east := Vector3.LEFT * cos(roll) + over * sin(roll)
	var to_north := over * cos(roll) - Vector3.LEFT * sin(roll)
	return Basis(to_there, to_east, to_north) * Basis(there, east, north).transposed()


static func _ecliptic(longitude: float, latitude: float) -> Vector3:
	var lon := deg_to_rad(longitude)
	var lat := deg_to_rad(latitude)
	return Vector3(cos(lat) * cos(lon), cos(lat) * sin(lon), sin(lat))


## Runs on the thread that reads the floor.
func prepare() -> void:
	var bytes := FileAccess.get_file_as_bytes(STARS)
	var dots := bytes.size() / 8
	var wide := 512
	var high := ceili(dots / float(wide))
	bytes.resize(wide * high * 8)
	_data = Image.create_from_data(wide, high, false, Image.FORMAT_RGBAH, bytes)
	_data.set_meta(&"stars", dots / 2)


func _ready() -> void:
	add_to_group(&"d94_heaven")
	figures.assign(Building.read_json(FIGURES).figures)
	_names = (load(PICTURE % "names") as Texture2D).get_image()
	if _names != null and _names.is_compressed():
		_names.decompress()
	_pivot = pivot(HERE)
	_add_dome()
	_add_stars()
	_add_spheres()
	_add_ring()
	_add_garden()
	_title = words("", 13.0, Vector3.ZERO, Color("#ffd78c"), "garamond_italic")
	_title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_title.no_depth_test = false
	_title.render_priority = 5
	_title.modulate.a = 0.0
	_turn_sky()
	add_child(FinaleMotes.new())
	loop("loop_d94_heaven", Vector3(0, 6, 0), -9.0, 400.0).play()


func _process(delta: float) -> void:
	_time += delta
	_move_planets()
	_look(delta)
	if _crown != null:
		for i: int in _crown.places.size():
			var a := i * TAU / _crown.places.size() + _time * 0.35
			var high := 1.0 + 0.09 * sin(a * 6.0 - _time)
			_crown.put(i, GARDEN + _garden_basis() * Vector3(cos(a) * 7.4, sin(a) * 7.4, 0.0) * high)


## Something that mirrors the sky or shows it gets its pictures here, and turns with it.
func follow(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"milky_way", load(PICTURE % "milky_way"))
	material.set_shader_parameter(&"figures", load(PICTURE % "figures"))
	_shaders.append(material)
	if _pivot != null:
		material.set_shader_parameter(&"sky", _pivot.global_basis.orthonormalized() * base())


func gold(enameled := 1.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = GOLD
	material.set_shader_parameter(&"enameled", enameled)
	follow(material)
	return material


## A piece of the model that tools/finale/p94_ring.py makes.
func piece(name: String, material: Material, parent: Node3D = self) -> void:
	var scene := (load(RING) as PackedScene).instantiate()
	for node: Node in scene.find_children(name + "*", "MeshInstance3D", true, false):
		var made := part((node as MeshInstance3D).mesh, Vector3.ZERO, parent)
		made.material_override = material
		made.visibility_range_end = 0.0
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.free()


## A node that turns with the sky and has its middle where the sky is seen from.
func turning() -> Node3D:
	return _pivot


## The warm light that the tower throws on the gold round it.
func lamp_at(at: Vector3, color: Color, energy: float) -> void:
	var linear := color.srgb_to_linear() * energy
	for material: ShaderMaterial in [_metal] + _paving:
		material.set_shader_parameter(&"lamp", to_global(at))
		material.set_shader_parameter(&"lamp_color", Vector3(linear.r, linear.g, linear.b))


## The whole sky answers: a wave of light goes from the Twins round to the other side, and
## everything is brighter from then on.
func answer(slowly := true) -> void:
	var done := {&"figure": [0.15, 0.24], &"glow": [0.03, 0.05], &"rule": [0.10, 0.16]}
	if not slowly:
		for id: StringName in done:
			_dome.set_shader_parameter(id, done[id][1])
		_stars.set_shader_parameter(&"energy", 1.12)
		_spheres.set_shader_parameter(&"swell", 0.22)
		return
	var tween := create_tween().set_parallel()
	fade(tween, _dome, &"wave", 0.0, 1.25, 7.0)
	for id: StringName in done:
		fade(tween, _dome, id, done[id][0], done[id][1], 6.0)
	fade(tween, _stars, &"energy", 1.0, 1.12, 6.0)
	fade(tween, _spheres, &"swell", 0.0, 1.0, 2.6).set_trans(Tween.TRANS_SINE)
	fade(tween, _spheres, &"swell", 1.0, 0.22, 4.4).set_trans(Tween.TRANS_SINE).set_delay(2.6)
	tween.chain().tween_callback(func() -> void: _dome.set_shader_parameter(&"wave", -1.0))


## All of heaven turns red for a moment, as in canto 27.
func blush() -> void:
	var red := Color(0.62, 0.16, 0.12)
	var tween := create_tween()
	fade(tween, _dome, &"blush", Color.BLACK, red, 2.5)
	tween.tween_interval(3.5)
	fade(tween, _dome, &"blush", red, Color.BLACK, 5.0)


## Moves a value of a shader. A plain tween can't when the material has never had the value.
static func fade(tween: Tween, material: ShaderMaterial, id: StringName, from: Variant, to: Variant, seconds: float) -> MethodTweener:
	return tween.tween_method(func(now: Variant) -> void: material.set_shader_parameter(id, now), from, to, seconds)


## The figure in a direction of the world, from 1, or 0.
func figure_in(way: Vector3) -> int:
	if _names == null:
		return 0
	var own := (_pivot.global_basis.orthonormalized() * base()).inverse() * way.normalized()
	var u := fposmod(atan2(own.y, own.x) / TAU, 1.0)
	var v := acos(clampf(own.z, -1.0, 1.0)) / PI
	var at := Vector2i(mini(int(u * _names.get_width()), _names.get_width() - 1), mini(int(v * _names.get_height()), _names.get_height() - 1))
	return roundi(_names.get_pixelv(at).r * 255.0)


func _turn_sky() -> void:
	if _pivot == null:
		return
	_pivot.basis = Basis((base() * Vector3(0, 0, 1)).normalized(), turned)
	var sky := _pivot.global_basis.orthonormalized() * base()
	for material: ShaderMaterial in _shaders:
		material.set_shader_parameter(&"sky", sky)


## A figure that somebody looks at for a moment comes up, with its name.
func _look(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var way := -eye.global_basis.z
	var now := figure_in(way) if way.y > -0.35 and not quiet else 0
	if now == _looked:
		_since += delta
	else:
		_dome.set_shader_parameter(&"before", _looked)
		_went = maxf(_shown, _went * 0.3)
		_looked = now
		_shown = 0.0
		_since = 0.0
		_dome.set_shader_parameter(&"looked", now)
	var wanted := 1.0 if _looked > 0 and _since > 0.35 else 0.0
	_shown = move_toward(_shown, wanted, delta / 1.1)
	_went = move_toward(_went, 0.0, delta / 1.6)
	_dome.set_shader_parameter(&"looked_far", smoothstep(0.0, 1.0, _shown))
	_dome.set_shader_parameter(&"before_far", smoothstep(0.0, 1.0, _went))
	var named := _looked > 0 and _since > 1.0
	_title.modulate.a = move_toward(_title.modulate.a, 0.9 if named else 0.0, delta / 0.8)
	if named and _title.modulate.a < 0.1:
		var about := figures[_looked - 1]
		_title.text = about.name
	if named and _title.text == figures[_looked - 1].name:
		var at: Array = figures[_looked - 1].at
		var there := _pivot.basis * way_of(at[0], at[1])
		_title.position = HERE + (there + Vector3.DOWN * 0.17).normalized() * 330.0


func _add_dome() -> void:
	_dome.shader = DOME
	_dome.render_priority = -100 # Before the stars and all that is made of light.
	follow(_dome)
	_dome.set_shader_parameter(&"names", load(PICTURE % "names"))
	var ball_ := SphereMesh.new()
	ball_.radius = DOME_FAR
	ball_.height = DOME_FAR * 2.0
	ball_.radial_segments = 96
	ball_.rings = 48
	var node := part(ball_, HERE)
	node.material_override = _dome
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_stars() -> void:
	if _data == null:
		prepare()
	_stars.shader = STAR
	_stars.set_shader_parameter(&"stars", ImageTexture.create_from_image(_data))
	_stars.render_priority = -20
	_shaders.append(_stars)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	many.mesh = quad
	many.instance_count = _data.get_meta(&"stars")
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _stars
	node.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_data = null


func _add_spheres() -> void:
	_spheres.shader = SPHERES
	_spheres.render_priority = -10
	var colors := PackedColorArray()
	for color: String in COLORS:
		colors.append(Color(color))
	_spheres.set_shader_parameter(&"color", colors)
	_spheres.set_shader_parameter(&"radius", PackedFloat32Array(RADII))
	_spheres.set_shader_parameter(&"earth", load("res://art/textures/museum_earth/color.jpg"))
	var ball_ := SphereMesh.new()
	ball_.radius = RADII[-1] * 1.012
	ball_.height = ball_.radius * 2.0
	ball_.radial_segments = 64
	ball_.rings = 32
	var node := part(ball_, SEVEN)
	node.material_override = _spheres
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_time = 40.0
	_move_planets()


func _move_planets() -> void:
	var at := PackedVector4Array()
	var turns := PackedFloat32Array() # A shader takes a list of matrices as plain numbers.
	for i: int in RADII.size():
		var tilt := Basis(Vector3(1, 0, 0.4).normalized(), 0.10 + 0.05 * sin(i * 2.3)) * Basis(Vector3.BACK, 0.09 * cos(i * 1.7))
		var a := _time * TAU / ROUND[i] + i * 2.4 + 0.6
		var there := tilt * Vector3(sin(a), 0, cos(a)) * RADII[i]
		at.append(Vector4(there.x, there.y, there.z, PLANETS[i]))
		var turn := tilt * Basis(Vector3.UP, a)
		for column: Vector3 in [turn.x, turn.y, turn.z]:
			turns.append_array([column.x, column.y, column.z])
	_spheres.set_shader_parameter(&"planet", at)
	_spheres.set_shader_parameter(&"turn", turns)


func _add_ring() -> void:
	_metal = gold()
	piece("gold", _metal)
	piece("great", _metal)
	var middles := PackedVector2Array()
	for angle: float in LANDINGS:
		var a := deg_to_rad(angle)
		middles.append(Vector2(sin(a), cos(a)) * LANDING_AT)
	for landing: bool in [false, true]:
		var paving := ShaderMaterial.new()
		paving.shader = FLOOR
		follow(paving)
		paving.set_shader_parameter(&"signs", load(PICTURE % "signs"))
		paving.set_shader_parameter(&"landing", landing)
		paving.set_shader_parameter(&"middles", middles)
		paving.set_shader_parameter(&"ways", PackedFloat32Array(LANDINGS.map(func(angle: float) -> float: return deg_to_rad(angle))))
		_paving.append(paving)
		piece("landing" if landing else "floor", paving)
	var scene := (load(RING) as PackedScene).instantiate()
	var solid := scene.find_child("solid", true, false) as MeshInstance3D
	var shape := CollisionShape3D.new()
	var hull := solid.mesh.create_trimesh_shape()
	hull.backface_collision = true
	shape.shape = hull
	add_child(shape)
	scene.free()


func _garden_basis() -> Basis:
	return Basis.looking_at(GARDEN - HERE, Vector3.UP)


## The garden of canto 23: a sun, below it a rose of lights with lilies round it, and a flame that
## goes round the sapphire in its heart as a crown.
func _add_garden() -> void:
	var turn := _garden_basis()
	var dice := RandomNumberGenerator.new()
	dice.seed = 23
	var rose: Array[Vector3] = []
	var shades: Array[Color] = []
	for ring: int in 8: # Petals: each ring has more of them and lies half a petal on.
		var petals := 5 + ring
		var out := 9.0 + ring * 2.7
		for petal: int in petals:
			var middle := (petal + ring * 0.5) * TAU / petals
			var half := PI / petals * 1.08
			for i: int in 15: # Its rim, a round one, and a second line of fainter lights inside.
				var s := i / 7.0 - 1.0
				var r := out + 4.2 * pow(maxf(1.0 - s * s, 0.0), 0.42) - 1.6
				for deep: int in 2:
					if deep == 1 and i % 2 == 0:
						continue
					var a := middle + half * s * (1.0 - 0.3 * deep)
					rose.append(GARDEN + turn * Vector3(cos(a) * (r - deep * 1.5), sin(a) * (r - deep * 1.5), -ring * 0.9))
					shades.append(Color("#ffd070").lerp(Color("#ff4a5e"), ring / 8.0 + 0.12 * deep))
	for i: int in 12: # Lilies, white, each of six lights on a bent stem.
		var a := (i + 0.5) * TAU / 12.0
		var out := Vector3(cos(a), sin(a), 0)
		var side := Vector3(-sin(a), cos(a), 0)
		for petal: int in [-1, 0, 1]:
			for j: int in 9:
				var s := j / 8.0
				var bow := sin(s * PI) * 0.9 * petal + petal * s * s * 2.3
				rose.append(GARDEN + turn * (out * (37.0 + s * (6.6 if petal == 0 else 5.0) - (0.0 if petal == 0 else s * s * s * 1.9)) + side * bow))
				shades.append(Color("#dfe9ff"))
		for j: int in 5:
			rose.append(GARDEN + turn * (out * (33.0 + j * 0.8) + side * sin(j * 0.6) * 0.5))
			shades.append(Color("#a8dca0"))
	var garden := FinaleSouls.crowd(rose, Color.WHITE, 1.5, 23)
	for i: int in shades.size():
		garden.tint(i, shades[i], dice.randf_range(0.45, 0.95))
	garden.value(&"rays", 0.0)
	garden.value(&"ring", 0.0)
	garden.value(&"energy", 1.7)
	garden.value(&"core", 0.10)
	garden.value(&"least", 0.0)
	garden.value(&"drift", 0.25)
	add_child(garden)
	var heart := FinaleSouls.one(GARDEN, Color("#5c8cff"), 8.5)
	heart.value(&"energy", 2.0)
	heart.value(&"rays", 0.8)
	add_child(heart)
	var places: Array[Vector3] = []
	for i: int in 46:
		places.append(GARDEN)
	_crown = FinaleSouls.crowd(places, Color("#ffb45a"), 1.3, 5)
	_crown.value(&"drift", 0.0)
	_crown.roam(GARDEN, 14.0)
	add_child(_crown)
	var sun := ShaderMaterial.new()
	sun.shader = SUN
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var node := part(quad, GARDEN + turn * Vector3(0, 66, 0))
	node.scale = Vector3.ONE * 30.0
	node.material_override = sun
	node.custom_aabb = AABB(Vector3.ONE * -1.5, Vector3.ONE * 3.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
