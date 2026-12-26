class_name B18Lake
extends Prop
## Cocytus: the giants, the ice and those in it, Lucifer and the wind of his six wings.
## Once the player has climbed past him the wings are still, and the wind with them.
##
## Where everybody is comes from tools/finale/land/b18.py, and what stands there from tools/finale/b18_titans.py.

const FOLDER := "res://game/props/finale/inferno/b18_%s.gdshader"
const MODEL := "res://art/models/finale_rock/b18_%s.glb"
const PLACES := "res://data/finale/b18.json"
const TEXTURE := "res://art/textures/%s.%s"
const BEAT := 0.92 ## Radians of a stroke in each second.
const CELL := 14.0 # Those under the ice are drawn by the patch.
const SEEN_FROM := 34.0 # Farther off the ice only mirrors.
const PUSH := 5.5
const BIG := 4.2 # How large the three in his mouths are.
const MADE_OF: Array[String] = ["part", "bone", "flesh", "ice", "eye"] ## The parts of Lucifer's models, in the order that b18_titan.gdshader counts them.
const FROM_ICE := Vector3(1.3, 2.4, 3.4) ## The cold light that he stands in.
const EVERYWHERE := AABB(Vector3(-200, -40, -200), Vector3(400, 120, 400))

## Those of the wings' shoulders on his left, how far each is lifted and swept back, in degrees, and its size.
const WINGS: Array[Array] = [[Vector3(3.4, 13.4, -4.6), 50.0, 14.0, 1.22], [Vector3(6.0, 11.6, -4.6), 20.0, 8.0, 1.36], [Vector3(6.8, 8.6, -4.2), -2.0, 26.0, 0.98]]

static var _data: Dictionary = {}

var ice: ShaderMaterial
var strength := 1.0 ## Of the wings and their wind, from 0 to 1.
var beat := 0.0

var _wings: Array[ShaderMaterial] = []
var _windy: Array[ShaderMaterial] = []
var _drifts: Array[ShaderMaterial] = []
var _blown := 0.0
var _fallen := 0.0
var _loose := 0.0 # Snow shaken down.
var _wind: AudioStreamPlayer3D
var _bed: AudioStreamPlayer3D
var _chewed: Array[Node3D] = []
var _shaken := 0.0
var _bound: Node3D
var _wiped: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]


static func of(node: Node) -> B18Lake:
	return node.get_tree().get_first_node_in_group(&"b18_lake") as B18Lake


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PLACES)
	return _data


static func place(of_: Array) -> Vector3:
	return Vector3(of_[0], of_[1], of_[2])


static func paint(shader: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(FOLDER % shader)
	return material


## Gives a material the pictures of the ice.
static func freeze(material: ShaderMaterial) -> ShaderMaterial:
	material.set_shader_parameter(&"cracks", load(TEXTURE % ["finale_ice/cracks", "png"]))
	material.set_shader_parameter(&"frost", load(TEXTURE % ["finale_ice/frost", "png"]))
	return material


## Snow and ice that have gathered somewhere.
static func snow() -> ShaderMaterial:
	var material := paint("collar")
	material.set_shader_parameter(&"frost", load(TEXTURE % ["finale_ice/frost", "png"]))
	material.set_shader_parameter(&"rock_color", load(TEXTURE % ["moby_snow/color", "jpg"]))
	material.render_priority = 1 # On the ice.
	return material


func _ready() -> void:
	add_to_group(&"b18_lake")
	set_process(false)
	freeze(FinaleGround.of(self).material_of("b18_rim"))
	_raise_giants()
	await FloorManager.breathe(self)
	_raise_lucifer()
	await FloorManager.breathe(self)
	_freeze_lake()
	_put_in_ice()
	await FloorManager.breathe(self)
	_blow()
	if Finale.act_is_done(-18):
		strength = 0.0
	_wind = loop("loop_b18_wind", place(data().lucifer) + Vector3(0, 12, 30), -4.0, 190.0)
	_wind.unit_size = 40.0
	_wind.play()
	_bed = loop("loop_finale_inferno", Vector3(0, 8, -160), -14.0, 160.0)
	_bed.unit_size = 40.0
	_bed.play()
	set_process(true)


## Whoever is in the ice, or was: livid with cold, with frost on whatever is level.
static func frozen(color: Color) -> ShaderMaterial:
	var material := FinaleFigures.stone(color, 0.5, 0.0, 0.5)
	FinaleFigures.carve(material, {&"marks": 0.9, &"pits": 0.9, &"wear": 0.8, &"grime": 0.95, &"through": 0.1, &"dust": Color(0.6, 0.72, 0.82, 0.5)})
	return material


## The stone of the bodies, which shows its own shadows.
func flesh(color: Color, mirrored := false) -> ShaderMaterial:
	var material := paint("titan")
	material.set_shader_parameter(&"rock_color", load(TEXTURE % ["moby_rock/color", "jpg"]))
	material.set_shader_parameter(&"rock_normal", load(TEXTURE % ["moby_rock/normal", "jpg"]))
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"ice", global_position.y)
	FinaleFigures.carve(material, {&"carved_by": 0.0 if mirrored else 6.0, &"marks": 0.6, &"pits": 0.8, &"wear": 0.0, &"grime": 0.6, &"dust": Color.TRANSPARENT})
	material.set_shader_parameter(&"mirror", 1.0 if mirrored else 0.0)
	return material


## One of the great bodies. What is solid of it can't be walked through.
static func body(model: String, material: Material, under: Node3D, solid := true, which := "part") -> MeshInstance3D:
	var scene := (load(MODEL % model) as PackedScene).instantiate()
	var made := MeshInstance3D.new()
	made.mesh = (scene.get_node(NodePath(which)) as MeshInstance3D).mesh
	made.material_override = material
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(made)
	if solid and which == "part" and scene.has_node(^"solid"):
		var stands := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = (scene.get_node(^"solid") as MeshInstance3D).mesh.create_trimesh_shape()
		stands.add_child(shape)
		made.add_child(stands)
	scene.free()
	return made


func _raise_giants() -> void:
	for name_: String in data().giants:
		var at: Array = data().giants[name_]
		var holder := pivot(place(at))
		holder.rotation.y = deg_to_rad(at[3])
		var stone := flesh(Color("#6f6a68"))
		stone.set_shader_parameter(&"snow", 0.75)
		stone.set_shader_parameter(&"rime", 0.5)
		body(name_, stone, holder)
		if name_ == "ephialtes":
			_bound = holder
	var far := flesh(Color("#50525a"))
	far.set_shader_parameter(&"snow", 0.6)
	for row: Array in data().far_giants:
		var holder := pivot(place(row[1]))
		holder.rotation.y = deg_to_rad(row[2])
		holder.scale = Vector3.ONE * float(row[3])
		body(row[0], far, holder, false).lod_bias = 0.2


func _raise_lucifer() -> void:
	var holder := pivot(place(data().lucifer))
	var glass := pivot(place(data().lucifer))
	glass.scale.y = -1.0
	for mirrored: bool in [false, true]:
		var under := glass if mirrored else holder
		for part_: String in ["lucifer_body", "lucifer_head"]:
			var scene_ := (load(MODEL % part_) as PackedScene).instantiate()
			for made_of: int in MADE_OF.size():
				if not scene_.has_node(NodePath(MADE_OF[made_of])):
					continue
				var skin := flesh(Color("#6d6266"), mirrored)
				skin.set_shader_parameter(&"faces", 1.0 if part_ == "lucifer_head" else 0.0)
				skin.set_shader_parameter(&"made_of", float(made_of))
				skin.set_shader_parameter(&"rime", 0.45)
				skin.set_shader_parameter(&"snow", 0.12 if made_of == 0 else 0.0)
				skin.set_shader_parameter(&"weathered", 0.8)
				skin.set_shader_parameter(&"meters", 5.0)
				skin.set_shader_parameter(&"from_front", 3.4)
				skin.set_shader_parameter(&"rim", 2.4)
				skin.set_shader_parameter(&"ice_reach", 24.0)
				skin.set_shader_parameter(&"combed", 48.0)
				skin.set_shader_parameter(&"shine", 2.6 if part_ == "lucifer_head" else 1.3)
				skin.set_shader_parameter(&"from_ice", FROM_ICE)
				var made := body(part_, skin, under, not mirrored, MADE_OF[made_of])
				made.lod_bias = 0.4 if part_ == "lucifer_head" else 0.35 # Nobody comes nearer to the head than twelve meters.
				if mirrored:
					made.lod_bias = 0.2
					made.visibility_range_begin = 30.0 # Nearer, the broken ice hides it.
			scene_.free()
	var scene := (load(MODEL % "wing") as PackedScene).instantiate()
	var sail := (scene.get_node(^"part") as MeshInstance3D).mesh
	scene.free()
	for i: int in WINGS.size() * 4:
		var wing: Array = WINGS[i / 4]
		var side := 1.0 if i % 2 == 0 else -1.0
		var mirrored := i % 4 > 1
		var paint_ := paint("wing")
		paint_.set_shader_parameter(&"ice", global_position.y)
		paint_.set_shader_parameter(&"mirror", 1.0 if mirrored else 0.0)
		var made := MeshInstance3D.new()
		made.mesh = sail
		made.material_override = paint_
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		made.lod_bias = 0.2 if mirrored else 0.8
		made.custom_aabb = AABB(Vector3(-6, -32, -12), Vector3(48, 64, 24))
		var turn := Basis(Vector3.UP, deg_to_rad(wing[2])) * Basis(Vector3.BACK, deg_to_rad(wing[1]))
		var root: Vector3 = wing[0]
		made.transform = Transform3D(Basis.from_scale(Vector3(side, 1, 1)) * turn.scaled_local(Vector3.ONE * float(wing[3])), Vector3(root.x * side, root.y, root.z))
		(glass if mirrored else holder).add_child(made)
		_wings.append(paint_)
	# "At every mouth he with his teeth was crunching a sinner."
	var pale := frozen(Color("#a08f84"))
	pale.set_shader_parameter(&"cut_size", 0.25)
	pale.set_shader_parameter(&"rim", 0.25)
	for row: Array in [["b18_judas", Vector3(-0.63, 15.5, 12.9), Vector3(0.45, 0, 0), Vector3(0, 0.95, 0.05)], ["b18_brutus", Vector3(10.4, 17.0, 9.7), Vector3(0, 0.64, 0), Vector3(0, 0.98, -0.16)], ["b18_cassius", Vector3(-11.2, 15.7, 8.1), Vector3(0, -0.76, 0), Vector3(0, 0.98, -0.16)]]:
		var jaw := pivot(row[1], holder)
		jaw.rotation = row[2]
		var one := FinaleFigures.one(row[0], pale)
		one.scale = Vector3.ONE * BIG
		one.position = -(row[3] as Vector3) * BIG
		jaw.add_child(one)
		_chewed.append(jaw)


func _freeze_lake() -> void:
	var mouth: Array = data().mouth
	var out := deg_to_rad(mouth[3])
	ice = freeze(paint("ice"))
	ice.set_shader_parameter(&"bumps", load(TEXTURE % ["finale_ice/normal", "png"]))
	ice.set_shader_parameter(&"mouth", Vector4(global_position.x + mouth[0], global_position.z + mouth[2], sin(out), cos(out)))
	ice.set_shader_parameter(&"heart", _heart())
	var plane := PlaneMesh.new()
	plane.size = Vector2(210, 196)
	var sheet := part(plane, Vector3(0, 0, -242))
	sheet.material_override = ice
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# To stand on, with a gap at his flank.
	var gap := 1.9
	for edge: Array in [[-105.0, float(mouth[0]) - gap, -340.0, -144.0], [float(mouth[0]) + gap, 105.0, -340.0, -144.0],
			[float(mouth[0]) - gap, float(mouth[0]) + gap, -340.0, float(mouth[2]) - gap], [float(mouth[0]) - gap, float(mouth[0]) + gap, float(mouth[2]) + gap, -144.0]]:
		var solid := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(edge[1] - edge[0], 2.0, edge[3] - edge[2])
		solid.shape = shape
		solid.position = Vector3((edge[0] + edge[1]) / 2.0, -1.0, (edge[2] + edge[3]) / 2.0)
		add_child(solid)
	for i: int in 10: # The gap is round.
		var solid := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.6, 2.0, 1.2)
		solid.shape = shape
		var a := TAU * i / 10.0
		solid.position = Vector3(float(mouth[0]) + sin(a) * 2.2, -1.0, float(mouth[2]) + cos(a) * 2.2)
		solid.rotation.y = a
		add_child(solid)


func _heart() -> Vector2:
	var at := place(data().lucifer)
	return Vector2(global_position.x + at.x, global_position.z + at.z)


## Puts figures in the ice: { figure: places }.
func _put_in_ice() -> void:
	var under := paint("sunk")
	FinaleFigures.carve(under)
	under.set_shader_parameter(&"ice", global_position.y)
	var patches: Dictionary[Vector2i, Dictionary] = {}
	for row: Array in data().sunk:
		var patch := Vector2i(floori(row[1] / CELL), floori(row[3] / CELL))
		var here: Dictionary = patches.get_or_add(patch, {})
		(here.get_or_add(row[0], []) as Array).append(row)
	for patch: Vector2i in patches:
		for name_: String in patches[patch]:
			var crowd := FinaleFigures.crowd(name_, _transforms(patches[patch][name_]), under)
			crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			crowd.visibility_range_end = SEEN_FROM
			crowd.lod_bias = 0.4
			add_child(crowd)
	var skins: Array[ShaderMaterial] = []
	for color: Color in [Color("#62646e"), Color("#5a5460")]: # Livid with cold.
		var stone := frozen(color)
		stone.set_shader_parameter(&"rim", 0.5)
		skins.append(stone)
	var kinds: Dictionary[String, Array] = {}
	var collars: Array[Transform3D] = []
	for row: Array in data().out:
		kinds.get_or_add(row[0], []).append(row)
		collars.append(_collar(place(row.slice(1)), row[5]))
		_stop(place(row.slice(1)))
	var n := 0
	for name_: String in kinds:
		var near: Dictionary[Vector2i, Array] = {} # In patches, so that only those close by are drawn finely.
		for row: Array in kinds[name_]:
			near.get_or_add(Vector2i(floori(row[1] / CELL), floori(row[3] / CELL)), []).append(row)
		for patch: Vector2i in near:
			var heads := FinaleFigures.crowd(name_, _transforms(near[patch]), skins[n % 2])
			heads.lod_bias = 0.6
			add_child(heads)
		n += 1
	# Those the poem stops for.
	var set_: Dictionary = data().set
	var brothers := Vector3(set_.brothers[0], 0, set_.brothers[1])
	for side: float in [-1.0, 1.0]:
		var one := FinaleFigures.one("b18_brother", skins[0])
		one.position = brothers + Vector3(0.05 * side, 0, 0.29 * side)
		one.rotation.y = PI if side > 0.0 else 0.0
		add_child(one)
	collars.append(_collar(brothers, 1.5))
	_stop(brothers, 0.6)
	var hole := Vector3(set_.ugolino[0], 0, set_.ugolino[1])
	for row: Array in [["b18_ruggieri", Vector3(0, 0, 0.36), 0.12], ["b18_ugolino", Vector3(0, 0.05, -0.36), 0.0]]:
		var one := FinaleFigures.one(row[0], skins[1])
		one.position = hole + Basis(Vector3.UP, 0.9) * (row[1] as Vector3)
		one.rotation.y = 0.9 + float(row[2])
		add_child(one)
	collars.append(_collar(hole, 1.7))
	_stop(hole, 0.65)
	var bocca := Vector3(set_.bocca[0], 0, set_.bocca[1])
	var him := FinaleFigures.one("b18_bocca", skins[0])
	him.position = bocca
	him.rotation.y = -0.9
	add_child(him)
	collars.append(_collar(bocca, 1.0))
	_stop(bocca)
	collars.append(_collar(Vector3(set_.alberigo[0], 0, set_.alberigo[1]), 1.0)) # He is b18_tears.gd's.
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _ring()
	many.instance_count = collars.size()
	for i: int in collars.size():
		many.set_instance_transform(i, collars[i])
	var rings := MultiMeshInstance3D.new()
	rings.multimesh = many
	rings.material_override = snow()
	rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rings)


func _transforms(rows: Array) -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	for row: Array in rows:
		places.append(Transform3D(Basis(Vector3.UP, deg_to_rad(row[4])).scaled(Vector3.ONE * float(row[5])), place(row.slice(1))))
	return places


static func _collar(at: Vector3, size: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, at.x * 7.0).scaled(Vector3(size, 1.0, size)), Vector3(at.x, 0.0, at.z))


func _stop(at: Vector3, wide := 0.3) -> void:
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = wide
	shape.height = 1.0
	solid.shape = shape
	solid.position = Vector3(at.x, 0.3, at.z)
	add_child(solid)


## Snow and ice that have gathered round a neck, thinning out to nothing.
static func _ring() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 36
	var outline: Array[Vector3] = [Vector3(0.02, 0.030, 1.0), Vector3(0.16, 0.034, 1.0), Vector3(0.27, 0.040, 1.0), Vector3(0.36, 0.030, 0.8), Vector3(0.48, 0.014, 0.35), Vector3(0.68, 0.006, 0.0)] # How far out, how high, and how much lies there.
	for ring: Vector3 in outline:
		for i: int in around:
			var a := TAU * i / around
			var r := ring.x * (1.0 + 0.13 * sin(a * 3.0 + 1.0) + 0.07 * sin(a * 7.0 + 2.0))
			tool.set_color(Color(0.95, 0.9, 0.9, ring.z))
			tool.add_vertex(Vector3(cos(a) * r, ring.y * (1.0 + 0.4 * sin(a * 5.0 + ring.x * 9.0) * smoothstep(0.1, 0.3, ring.x)), sin(a) * r))
	for j: int in outline.size() - 1:
		for i: int in around:
			var a := j * around + i
			var b := j * around + (i + 1) % around
			for index: int in [a, a + around, b, b, a + around, b + around]: # Seen from above.
				tool.add_index(index)
	tool.generate_normals()
	return tool.commit()


func _blow() -> void:
	var heart := _heart()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(150, 150)
	var height := 0.07
	for i: int in 4:
		var drift := freeze(paint("drift"))
		drift.set_shader_parameter(&"heart", heart)
		drift.set_shader_parameter(&"seed", float(i))
		drift.render_priority = i + 1
		var node := part(sheet, Vector3(0, height, -242))
		node.material_override = drift
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = EVERYWHERE
		_drifts.append(drift)
		_windy.append(drift)
		height *= 2.3
	var quad := QuadMesh.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = 1700
	var dice := RandomNumberGenerator.new()
	dice.seed = 34
	for i: int in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	many.custom_aabb = EVERYWHERE
	var flakes := MultiMeshInstance3D.new()
	flakes.multimesh = many
	flakes.position = Vector3(0, 0, -200)
	var white := paint("flakes")
	white.set_shader_parameter(&"heart", heart)
	white.render_priority = 6
	flakes.material_override = white
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flakes)
	_windy.append(white)
	for i: int in 3: # Mist that hides him from afar.
		var bank := freeze(paint("mist"))
		bank.set_shader_parameter(&"heart", heart)
		bank.set_shader_parameter(&"seed", 0.31 * i)
		bank.set_shader_parameter(&"strength", 0.40)
		bank.render_priority = 7
		var before := QuadMesh.new()
		before.size = Vector2(150, 86)
		var veil := part(before, Vector3(6.0 * i - 6.0, 12, -231 + 5 * i))
		veil.material_override = bank
		veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The light that he stands against.
	for bank: Array in [[Vector3(0, 24, -277), Vector2(142, 100), 2.1, "#5f8fc0"], [Vector3(3, 36, -276), Vector2(92, 74), 1.1, "#a9cdf0"], [Vector3(0, 6, -280), Vector2(100, 30), 0.3, "#6f9cc6"]]:
		var mist := paint("glow")
		mist.set_shader_parameter(&"strength", bank[2])
		mist.set_shader_parameter(&"color", Color(String(bank[3])))
		mist.render_priority = -10
		var wide := QuadMesh.new()
		wide.size = bank[1]
		var node := part(wide, bank[0])
		node.material_override = mist
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## How hard it blows just now, from 0 to 1. The wind follows the wings.
func gust() -> float:
	return strength * (0.55 + 0.45 * sin(beat - 1.2))


func _process(delta: float) -> void:
	if not visible:
		return
	beat += delta * BEAT * (0.35 + 0.65 * strength)
	_blown += delta * (0.4 + 7.0 * gust() + 1.4 * strength)
	_loose = move_toward(_loose, 0.0, delta * 0.16)
	_fallen += delta * (0.25 + 1.6 * _loose)
	for i: int in _wings.size():
		_wings[i].set_shader_parameter(&"beat", beat - 0.75 * (i / 4))
		_wings[i].set_shader_parameter(&"strength", strength)
	for material: ShaderMaterial in _windy:
		material.set_shader_parameter(&"blown", _blown)
	for drift: ShaderMaterial in _drifts:
		drift.set_shader_parameter(&"strength", strength * (0.45 + 0.75 * gust()))
	_windy[-1].set_shader_parameter(&"strength", maxf(0.12 + 0.88 * gust(), _loose))
	_windy[-1].set_shader_parameter(&"fallen", _fallen)
	_wind.volume_db = linear_to_db(0.03 + 0.75 * gust())
	_wind.pitch_scale = 0.86 + 0.22 * gust()
	var t := beat * 1.9
	_chewed[0].rotation.x = 0.45 + 0.10 * sin(t * 1.7) * (0.3 + strength)
	_chewed[0].rotation.z = 0.12 * sin(t * 1.1)
	_chewed[1].rotation.x = 0.10 * sin(t * 0.8 + 1.0)
	_chewed[1].rotation.y = 0.64 + 0.14 * sin(t * 0.53)
	_chewed[2].rotation.x = 0.05 * sin(t * 0.6)
	if _shaken > 0.0:
		_shaken = maxf(_shaken - delta * 0.4, 0.0)
		_bound.rotation.z = 0.011 * _shaken * sin(_shaken * 61.0)


## The wind leans on whoever is out on the ice.
func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or strength < 0.05 or not visible or player.station != null or player.frozen:
		return
	var away := to_local(player.global_position) - place(data().lucifer)
	away.y = 0.0
	var far := away.length()
	if far > 14.0 and far < 92.0:
		player.velocity += global_basis * away / far * PUSH * gust() * smoothstep(14.0, 26.0, far) * delta


## The horn sounds. Ephialtes shakes himself, and snow comes down.
func shake() -> void:
	_shaken = 1.0
	_loose = 1.0
	sound("b18_chains", place(data().giants.ephialtes) + Vector3(0, 7, 0), 4.0)


## Rubs a place on the ice clear. `clean` is from 0 to 1.
func wipe(which: int, at: Vector3, wide: float, clean: float) -> void:
	var there := to_global(at)
	_wiped[which] = Vector4(there.x, there.z, wide, clean)
	ice.set_shader_parameter(&"wiped", PackedVector4Array(_wiped))


## Everything comes to rest.
func fall_still(seconds: float) -> void:
	create_tween().tween_property(self, "strength", 0.0, seconds)
