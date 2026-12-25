class_name D90Hall
extends Prop
## The great clock on 90: its walls, vault, floor, wheels and dial, the twenty-four lamps and
## their light. The act (D90Sharing) says what is lit and how fast the clock runs.
##
## The shapes come from tools/finale/land/d90.py. All of them are lit by d90_light.gdshaderinc,
## whose values are set here with `tell`.

const HERE := "res://game/props/finale/paradiso/"
const GOLD := preload("res://game/props/finale/paradiso/d90_gold.gdshader")
const GROUND := preload("res://game/props/finale/paradiso/d90_floor.gdshader")
const VAULT := preload("res://game/props/finale/paradiso/d90_vault.gdshader")
const FLAME := preload("res://game/props/finale/paradiso/d90_flame.gdshader")
const WAKE := preload("res://game/props/finale/paradiso/d90_wake.gdshader")
const THINGS := "res://art/models/finale_rock/d90_clock.glb"
const PICTURES := "res://art/pictures/finale_d90/%s"
const TRAINS := "res://data/finale/d90.json"

const WALL := 39.6 ## How far the bays are from the middle.
const FLOOR := 1.8 ## The walk round the lamps.
const RINGS: Array[float] = [11.0, 18.6] ## The two rings of lamps, and how high they stand.
const STEPS: Array[float] = [0.0, 0.9]
const LAMP := 1.4 ## How large the lamps are made.
const BOWL: Array[float] = [5.74, 5.7] ## Where a light stands above its lamp's foot.
const RISEN: Array[float] = [8.4, 11.6] ## And above the hall's floor, once the clock goes.
const DIAL := Vector3(0, 23.6, -29.3)
const DIAL_SCALE := 1.25
const DOOR := Vector3(0, 7.1, -26.9)
const CROWN := 40.0
const TOOTH := TAU / 38.0 ## Of the door's wheel.
const TURNING := [4.65, 8.7] ## The ring in the floor that turns.
## Who stands in each lamp, in the order the two garlands are named.
const WHO: Array[String] = ["friar", "bishop", "teacher", "monk", "king", "prophet", "writer", "heart", "writer", "teacher", "monk", "friar",
	"heart", "friar", "monk", "writer", "teacher", "heart", "prophet", "bishop", "monk", "teacher", "bishop", "prophet"]
const GOLDS: Array[Color] = [Color("#ffc05c"), Color("#ff9e2c"), Color("#ffd896"), Color("#ff8a30"), Color("#ffe8bc"), Color("#ffb040")]

static var _things: Dictionary[String, ArrayMesh] = {}

var lit := PackedFloat32Array()
## How far the great wheel has turned, in radians, and how fast it goes, from 0 to 1.
var clock := 0.0
var going := 0.0
## The door's wheel. At 0 its opening is at the bottom, and half a turn away at the top.
var door := -PI
var turned := 0.0 ## The ring in the floor.
var wave := 0.0
var crowns := Vector4(0, 0, 5.74, 6.6)
var third := 0.0 ## The faint ring outside the other two.
var awake := 0.0 ## The sun's eyes.
var souls: FinaleSouls

var _all: Array[ShaderMaterial] = []
var _wheels: ShaderMaterial
var _pinions: ShaderMaterial
var _floor: ShaderMaterial
var _face: ShaderMaterial
var _wakes: Array[ShaderMaterial] = []
var _dial: Dictionary[String, Node3D] = {}
var _door: Node3D
var _flames: MultiMesh
var _stars: FinaleSouls
var _outer: FinaleSouls
var _shut: Array[CollisionShape3D] = []


static func of(node: Node) -> D90Hall:
	return node.get_tree().get_first_node_in_group(&"d90_hall") as D90Hall


static func thing(name: String) -> ArrayMesh:
	if _things.is_empty():
		var scene := (load(THINGS) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_things[String(node.name)] = (node as MeshInstance3D).mesh as ArrayMesh
		scene.free()
	return _things[name]


## Where lamp i stands: 0 to 11 are the inner ring, 12 to 23 the outer. They are counted from the south, eastward.
static func foot(i: int) -> Vector3:
	var a := (i % 12 + 0.5) * TAU / 12.0
	var ring := i / 12
	return Vector3(sin(a) * RINGS[ring], STEPS[ring], cos(a) * RINGS[ring])


func _ready() -> void:
	add_to_group(&"d90_hall")
	lit.resize(24)
	_stand_walls()
	_hang_wheels()
	_set_dial()
	_set_lamps()
	_add_lights()
	_add_ground()
	turn_door(door)
	show_all()


func _process(delta: float) -> void:
	if going > 0.0:
		# It goes by beats, as a clock does, but never quite stops between them.
		var beat := Time.get_ticks_msec() / 1000.0 * TAU
		clock += delta * 0.045 * going * (1.0 + 0.75 * sin(beat))
		turned = fposmod(turned + delta * 0.022 * going, TAU)
		crowns.x = fposmod(crowns.x + delta * 0.10 * going, TAU)
		crowns.y = fposmod(crowns.y - delta * 0.075 * going, TAU)
		_show_motion()


func _physics_process(delta: float) -> void:
	if going <= 0.0:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var at := to_local(player.global_position)
	var out := Vector2(at.x, at.z).length()
	if out > TURNING[0] and out < TURNING[1] and at.y < 0.25 and player.is_on_floor() and player.station == null and player.seat == null:
		player.carry(at.rotated(Vector3.UP, -delta * 0.022 * going) - at)


## Sets a value of the light for everything here.
func tell(id: StringName, value: Variant) -> void:
	for material: ShaderMaterial in _all:
		material.set_shader_parameter(id, value)


## A material of the clock. `values` are in d90_gold.gdshader.
func gold(values: Dictionary[StringName, Variant] = {}) -> ShaderMaterial:
	return painted(GOLD, values)


func put(name: String, material: Material, at := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = thing(name)
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node


## How bright lamp i burns, from 0 to 1, or more while it flares.
func burn(i: int, bright: float) -> void:
	lit[i] = bright
	tell(&"burning", lit)
	_flames.set_instance_custom_data(i, Color(minf(bright, 1.3) * (1.0 - clampf(_rise(), 0.0, 1.0) * 0.55), i * 0.137, 0, 0))
	var at := soul_at(i)
	souls.put(i, at, 2.1 * clampf(bright, 0.0, 1.6))
	souls.tint(i, GOLDS[(i * 5 + i / 12) % 6], clampf(bright, 0.0, 1.0))
	_stars.tint(i, Color("#ffeccb"), clampf(bright, 0.0, 1.0))


func soul_at(i: int) -> Vector3:
	var ring := i / 12
	var a := (i % 12 + 0.5) * TAU / 12.0 + crowns[ring]
	return Vector3(sin(a) * RINGS[ring], crowns[ring + 2], cos(a) * RINGS[ring])


## Puts everything where the values above say.
func show_all() -> void:
	tell(&"wave", wave)
	for i: int in 24:
		burn(i, lit[i])
	_face.set_shader_parameter(&"shut", 1.0 - awake)
	for i: int in _outer.places.size():
		_outer.tint(i, Color("#ffe9c0"), third * 0.55)
	_show_motion()


## The lids alone.
func open_eyes(amount: float) -> void:
	awake = amount
	_face.set_shader_parameter(&"shut", 1.0 - amount)


func show_third(amount: float) -> void:
	third = amount
	for i: int in _outer.places.size():
		_outer.tint(i, Color("#ffe9c0"), clampf(amount * 1.6 - 0.6 * (i % 5) / 5.0, 0.0, 1.0) * 0.55)


func turn_door(to: float) -> void:
	door = to
	_door.rotation.z = to
	_pinions.set_shader_parameter(&"clock", to)


## Whether anybody can walk through the opening.
func set_open(open: bool) -> void:
	for solid: CollisionShape3D in _shut:
		solid.disabled = open


func _rise() -> float:
	return inverse_lerp(BOWL[0], RISEN[0], crowns.z)


func _show_motion() -> void:
	_wheels.set_shader_parameter(&"clock", clock)
	_floor.set_shader_parameter(&"turned", turned)
	tell(&"crowns", crowns)
	_dial.dial_outer.rotation.z = clock
	_dial.dial_signs.rotation.z = -clock * 2.0
	_dial.dial_stars.rotation.z = clock * 3.0
	_dial.sun.rotation.z = -clock * 0.7
	for i: int in 24:
		souls.put(i, soul_at(i))
	for ring: int in 2:
		var wake := _wakes[ring]
		wake.set_shader_parameter(&"turned", crowns[ring])
		wake.set_shader_parameter(&"shown", clampf(_rise() * 1.5 - 0.5, 0.0, 1.0) * 1.0)
	_outer.rotation.y = turned * 0.5


## A material whose shader includes d90_light.gdshaderinc.
func painted(shader: Shader, values: Dictionary[StringName, Variant] = {}) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"home", global_position)
	material.set_shader_parameter(&"room", load(PICTURES % "room.jpg"))
	material.set_shader_parameter(&"rows", load(PICTURES % "rows.png"))
	material.set_shader_parameter(&"signs", load(PICTURES % "signs.png"))
	material.set_shader_parameter(&"burning", lit)
	material.set_shader_parameter(&"crowns", crowns)
	material.set_shader_parameter(&"wave", wave)
	for id: StringName in values:
		material.set_shader_parameter(id, values[id])
	_all.append(material)
	return material


func _many(mesh: Mesh, places: Array[Transform3D], data: Array[Color], material: Material) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_custom_data(i, data[i] if i < data.size() else Color(0, 0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Bay i, counted from the south, eastward. Its +Z looks at the middle.
static func bay(i: int) -> Transform3D:
	var a := i * TAU / 24.0
	return Transform3D(Basis(Vector3.UP, a + PI), Vector3(sin(a) * WALL, FLOOR, cos(a) * WALL))


func _stand_walls() -> void:
	var material := gold()
	put("ribs", material)
	put("vault", painted(VAULT))
	put("case", material)
	# Drawn by thirds, so that what is behind the player costs nothing.
	for third_: int in 4:
		for kind: String in ["niche", "works"]:
			var places: Array[Transform3D] = []
			var data: Array[Color] = []
			for k: int in 6:
				var i := (third_ * 6 + k + 21) % 24
				if (i % 2 == 0) == (kind == "niche") and i != 0:
					places.append(bay(i))
					data.append(Color((24 - i) % 8, 0, 25.0 + i, 0))
			_many(thing("bay_" + kind), places, data, material)
	_many(thing("bay_porch"), [bay(0)], [Color(0, 0, 25, 0)], material)
	var crowds: Dictionary[String, Array] = {}
	for i: int in range(2, 24, 2):
		var name := "d90_" + WHO[[4, 1, 6, 0, 5, 3, 7, 2, 19, 8, 12, 4][i / 2]]
		if i == 12:
			continue
		var place := bay(i) * Transform3D(Basis.from_scale(Vector3.ONE * 2.9), Vector3(0, 1.32, -1.15))
		crowds.get_or_add(name, []).append(place)
	for name: String in crowds:
		var places: Array[Transform3D] = []
		places.assign(crowds[name])
		_many(FinaleFigures.mesh(name), places, [], _figure_gold())
	for i: int in 24:
		var place := bay(i)
		if i == 0:
			for side: float in [-1.0, 1.0]:
				_block(Vector3(3.9, 14, 1.2), place * Transform3D(Basis.IDENTITY, Vector3(side * 3.28, 7, -0.25)))
		else:
			_block(Vector3(10.5, 14, 0.8), place * Transform3D(Basis.IDENTITY, Vector3(0, 7, -0.05)))
		_block(Vector3(1.2, 14, 0.8), place * Transform3D(Basis.IDENTITY, Vector3(-5.21, 7, 0.36)))


## Figures have only a gray, so their green and blue are not to be read.
func _figure_gold() -> ShaderMaterial:
	return person()


## The material of sculpted people, with the marks of the chisel.
func person(values: Dictionary[StringName, Variant] = {}) -> ShaderMaterial:
	var made := gold({&"figure": true, &"dust": Color.TRANSPARENT, &"marks": 0.12, &"pits": 0.12, &"grime": 0.6})
	for id: StringName in values:
		made.set_shader_parameter(id, values[id])
	FinaleFigures.carve(made)
	return made


func _block(size: Vector3, place: Transform3D) -> CollisionShape3D:
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	solid.shape = shape
	solid.transform = place
	add_child(solid)
	return solid


func _post(radius: float, height: float, at: Vector3) -> void:
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	solid.shape = shape
	solid.position = at + Vector3.UP * height / 2.0
	add_child(solid)


func _hang_wheels() -> void:
	var trains := Building.read_json(TRAINS)
	_wheels = gold({&"turns": true})
	_pinions = gold({&"turns": true})
	var groups: Dictionary[String, Array] = {}
	for row: Array in trains.wall:
		groups.get_or_add("%s n" % row[0], []).append([Transform3D.IDENTITY, row])
	for i: int in 24:
		if i % 2 == 0 or i in [11, 13]: # Behind the dial nobody sees them.
			continue
		for row: Array in trains.alcove[(i / 2) % 2]:
			groups.get_or_add("%s %s" % [row[0], "e" if i < 12 else "w"], []).append([bay(i), row])
	var crown := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, CROWN, 0))
	for row: Array in trains.crown:
		groups.get_or_add("%s c" % row[0], []).append([crown, row])
	for id: String in groups:
		_add_wheels(id.get_slice(" ", 0), groups[id], _wheels)
	_add_wheels("wheel_12", (trains.door as Array).map(func(row: Array) -> Array: return [Transform3D.IDENTITY, row]), _pinions)
	# The crown hangs from the ribs.
	var rod := CylinderMesh.new()
	rod.top_radius = 0.07
	rod.bottom_radius = 0.07
	rod.height = 14.0
	rod.radial_segments = 8
	var rods: Array[Transform3D] = []
	for k: int in 12:
		var a := (k + 0.5) * TAU / 12.0
		rods.append(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 17.19, CROWN + 7.0, sin(a) * 17.19)))
	_many(rod, rods, [], gold({&"figure": true}))


func _add_wheels(kind: String, rows: Array, material: ShaderMaterial) -> void:
	var places: Array[Transform3D] = []
	var data: Array[Color] = []
	for pair: Array in rows:
		var row: Array = pair[1]
		places.append((pair[0] as Transform3D) * Transform3D(Basis.from_scale(Vector3.ONE * float(row[4])), Vector3(row[1], row[2], row[3])))
		data.append(Color(row[5], row[6], 0, 0))
	_many(thing(kind), places, data, material)


func _set_dial() -> void:
	var material := gold()
	put("dial_still", gold({&"row": 0.0}), DIAL).scale = Vector3.ONE * DIAL_SCALE
	for name: String in ["dial_outer", "dial_signs", "dial_stars", "sun"]:
		_dial[name] = put(name, material, DIAL)
		_dial[name].scale = Vector3.ONE * DIAL_SCALE
	_face = gold({&"eyes": true})
	put("face", _face, DIAL).scale = Vector3.ONE * DIAL_SCALE
	_door = put("door", material, DOOR)
	# Its lower part is under the floor. Whoever comes near stands before a wall, with one way through.
	for side: float in [-1.0, 1.0]:
		_block(Vector3(6.4, 8, 3.4), Transform3D(Basis.IDENTITY, Vector3(side * 4.42, FLOOR + 4, -28.4)))
	_shut.append(_block(Vector3(2.6, 4, 0.7), Transform3D(Basis.IDENTITY, Vector3(0, FLOOR + 2, -26.9))))


func _set_lamps() -> void:
	var material := gold()
	var bowls := gold()
	var people: Dictionary[String, Array] = {}
	for ring: int in 2:
		var places: Array[Transform3D] = []
		var data: Array[Color] = []
		for k: int in 12:
			var i := ring * 12 + k
			var at := foot(i)
			# The first of them stands north of the middle, before the dial, and the rest follow eastward.
			var place := Transform3D(Basis(Vector3.UP, atan2(-at.x, -at.z)).scaled(Vector3.ONE * LAMP), at)
			places.append(place)
			data.append(Color(0, 0, ring * 12 + soul_of(i) % 12 + 1.0, 0))
			people.get_or_add("d90_" + WHO[ring * 12 + soul_of(i) % 12], []).append(place * Transform3D(Basis.from_scale(Vector3.ONE * 0.60), Vector3(0, 1.34, 0.08)))
			_post(1.08, 5.0, at)
		_many(thing("lamp_a" if ring == 0 else "lamp_b"), places, data, material)
		# A bowl shines by the lamp it stands on, and not by whose it is.
		var by_place: Array[Color] = []
		for k: int in 12:
			by_place.append(Color(0, 0, ring * 12 + k + 1.0, 0))
		_many(thing("bowl_a" if ring == 0 else "bowl_b"), places, by_place, bowls)
	for name: String in people:
		var places: Array[Transform3D] = []
		places.assign(people[name])
		_many(FinaleFigures.mesh(name), places, [], _figure_gold())


## Which of the wise has lamp i. The first stands left of the way on, and the others follow to the right.
static func soul_of(i: int) -> int:
	return i / 12 * 12 + (6 - i % 12 + 12) % 12


func _add_lights() -> void:
	var places: Array[Vector3] = []
	var spots: Array[Transform3D] = []
	var crown: Array[Vector3] = []
	for i: int in 24:
		places.append(soul_at(i))
		spots.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.55), foot(i) + Vector3.UP * (BOWL[i / 12] - 0.3)))
		var a := (i % 12 + 0.5) * TAU / 12.0
		var out := 5.4 if i < 12 else 8.8
		crown.append(Vector3(sin(a) * out, 58.2 if i < 12 else 57.2, cos(a) * out))
	souls = FinaleSouls.crowd(places, GOLDS[0], 1.6)
	souls.value(&"rays", 0.28)
	souls.value(&"core", 0.7)
	souls.value(&"ring", 0.4)
	souls.value(&"drift", 0.05)
	souls.roam(Vector3(0, 6, 0), 24.0)
	add_child(souls)
	_stars = FinaleSouls.crowd(crown, Color.WHITE, 1.5)
	_stars.value(&"drift", 0.0)
	add_child(_stars)
	var ring: Array[Vector3] = []
	for i: int in 48:
		var a := i * TAU / 48.0
		ring.append(Vector3(sin(a) * 30.5, 15.5 + sin(i * 2.4) * 0.5, cos(a) * 30.5))
	_outer = FinaleSouls.crowd(ring, Color("#ffe9c0"), 1.0)
	add_child(_outer)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var fire := ShaderMaterial.new()
	fire.shader = FLAME
	_flames = _many(quad, spots, [], fire).multimesh
	for k: int in 2:
		var wake := ShaderMaterial.new()
		wake.shader = WAKE
		wake.set_shader_parameter(&"way", 1.0 if k == 0 else -1.0)
		_wakes.append(wake)
		var band := MeshInstance3D.new()
		band.mesh = _band(RINGS[k], 1.3)
		band.material_override = wake
		band.position.y = RISEN[k]
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(band)


## A strip that stands in a ring. Its UV goes round from the south, eastward.
func _band(out: float, high: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 144:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var a := (i + corner.x) * TAU / 144.0
			tool.set_uv(Vector2((i + corner.x) / 144.0, corner.y))
			tool.add_vertex(Vector3(sin(a) * out, (corner.y - 0.5) * high, cos(a) * out))
	return tool.commit()


func _add_ground() -> void:
	_floor = painted(GROUND)
	put("ground", _floor)
	var solid := CollisionShape3D.new()
	solid.shape = thing("solid").create_trimesh_shape()
	add_child(solid)
