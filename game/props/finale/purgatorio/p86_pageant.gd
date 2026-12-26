class_name P86Pageant
extends Prop
## Who came to the garden, as Dante saw them in cantos 28 to 33, in marble, gold and enamel:
## Matelda with her flowers, seven candlesticks whose flames paint the air, the elders, the four
## creatures, the griffin and the car, those who dance, and the bare tree, which blooms
## when the car is touched.

const FLOWERS := preload("res://art/textures/p86_leaves/flowers.png")
## "And of the hues all seven whence the sun his bow doth make, and Delia her girdle."
const BANDS: Array[Color] = [Color("#ff2a18"), Color("#ff7a14"), Color("#ffd428"), Color("#38d84a"), Color("#2aa8ff"), Color("#3a4cff"), Color("#a03cff")]
const RED := Color("#a8281c")
const GREEN := Color("#1f7a48")
const SNOW := Color("#f4f1ea")
const PURPLE := Color("#6a2358")
const DRIFTS := 0.95 ## Meters in a second, for what floats on Lethe.

var bloomed := false

var _scene: P86Scene
var _garden: P86Garden
var _data: Dictionary
var _blossom: ShaderMaterial
var _rings: Array[Node3D] = []
var _turning: Array[Tween] = [null, null]
var _afloat: Array[Dictionary] = []
var _set_afloat: Interactable
var _stream := PackedVector2Array()
var _seen := false


func _ready() -> void:
	remember()
	add_to_group(&"p86_pageant")
	_scene = P86Scene.of(self)
	_garden = P86Garden.of(self)
	_data = P86Scene.data()
	_stream = _garden.line_of("lethe")
	_place_matelda()
	_light_candles()
	await FloorManager.breathe(self)
	_place_elders()
	_place_creatures()
	await FloorManager.breathe(self)
	_place_dancers()
	_raise_tree()
	_fill_fountain()
	_furnish()
	if bloomed:
		_open_tree(0.0)


func capture() -> Dictionary:
	return {"bloomed": bloomed}


func restore(state: Dictionary) -> void:
	bloomed = state.get("bloomed", false)
	if bloomed and _blossom != null:
		_open_tree(0.0)


func _spot(id: String) -> Transform3D:
	var spot: Array = _data.spots[id]
	return _at(spot[0], spot[1], spot[2])


func _at(x: float, z: float, yaw: float, size := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * size), Vector3(x, P86Garden.height(Vector2(x, z)), z))


static func _stone(color: Color, veins := 0.18, shine := 0.16) -> ShaderMaterial:
	var stone := FinaleFigures.stone(color, 0.5, 0.0, veins)
	stone.set_shader_parameter(&"rim", 0.25)
	stone.set_shader_parameter(&"depth", 0.55) # It is an open meadow, and light comes from everywhere.
	stone.set_shader_parameter(&"through", 0.35)
	stone.set_shader_parameter(&"shine", shine)
	stone.set_shader_parameter(&"seen", Vector2(0.8, 0.9))
	return stone


static func _enamel(first: Color, polish := 0.25) -> ShaderMaterial:
	var paint := P86Garden.paint("enamel")
	paint.set_shader_parameter(&"first", first)
	paint.set_shader_parameter(&"polish", polish)
	return paint


func _put(mesh: Mesh, place: Transform3D, material: Material, under: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.lod_bias = 0.4 # They have plain versions, which at this size nobody can tell apart.
	node.transform = place
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(under if under != null else _scene.day).add_child(node)
	return node


func _thing(id: String) -> Mesh:
	return P86Garden.mesh_of(P86Scene.CARVED % ("p86_" + id), "part_0")


func _crowd(mesh: Mesh, places: Array[Transform3D], material: Material) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.lod_bias = 0.4 # They have plain versions, which at this size nobody can tell apart.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene.day.add_child(node)


## --- Matelda ---

func _place_matelda() -> void:
	var place := _spot("matelda")
	_put(FinaleFigures.mesh("p86_matelda"), place, _stone(Color("#f0dcc4")))
	var posy := _stone(Color("#d9486a"), 0.0, 0.05)
	_put(FinaleFigures.mesh("p86_matelda_flowers"), place, posy)
	_garden.stop(place.origin + Vector3.UP * 0.9, 0.42, 1.8)
	handle("Take a flower", Vector3(1.0, 1.5, 1.0), place.origin + Vector3.UP * 0.9, _take_flower)
	_set_afloat = handle("Set the flower on the water", Vector3(3.6, 0.5, 3.6), Vector3.ZERO, _let_go)
	_set_afloat.collision_layer = 0


static func _bloom_mesh(cell: int, size: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)] as Array[Vector2]:
		tool.set_uv((corner * 0.96 + Vector2(0.02, 0.02) + Vector2(cell % 4, cell / 4)) / Vector2(4, 2))
		tool.set_normal(Vector3.UP)
		tool.add_vertex(Vector3(corner.x - 0.5, 0, corner.y - 0.5) * size)
	return tool.commit()


static func _petal_paint() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = FLOWERS
	paint.albedo_color = Color(1.25, 1.12, 1.0)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.alpha_scissor_threshold = 0.4
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


func _take_flower(player: Player) -> void:
	if Hands.has(self, "p86_flower"):
		return
	var flower := Held.new(&"p86_flower", "Flower", Vector3(0.12, 0.22, 0.12))
	var stem := CylinderMesh.new()
	stem.top_radius = 0.003
	stem.bottom_radius = 0.003
	stem.height = 0.2
	stem.radial_segments = 5
	var green := StandardMaterial3D.new()
	green.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	green.albedo_color = Color("#4c7a2a")
	_put(stem, Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)), green, flower)
	_put(_bloom_mesh(4, 0.11), Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0, 0.205, 0)), _petal_paint(), flower)
	flower.pose = Transform3D(Basis(Vector3.FORWARD, 0.25), Vector3(0.16, -0.32, -0.5))
	Hands.of(player).take(flower)
	sound("p86_flower", _spot("matelda").origin + Vector3.UP, -6.0)


func _let_go(_player: Player) -> void:
	if not Hands.has(self, "p86_flower"):
		return
	Hands.of(player()).discard()
	sound("p86_water", _set_afloat.position, -8.0)
	_float(_nearest(player_at()), 4)


func _float(from: float, kind: int, late := 0.0) -> void:
	var node := _put(_bloom_mesh(kind, 0.2), Transform3D.IDENTITY, _petal_paint())
	node.visible = false
	_afloat.append({"node": node, "went": from, "late": late, "side": randf_range(-0.5, 0.5), "first": late == 0.0, "follow": 0})


## How far down the stream the nearest place on it is.
func _nearest(at: Vector3) -> float:
	var best := INF
	var result := 0.0
	var went := 0.0
	for i: int in range(1, _stream.size()):
		var near := Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), _stream[i - 1], _stream[i])
		if near.distance_to(Vector2(at.x, at.z)) < best:
			best = near.distance_to(Vector2(at.x, at.z))
			result = went + near.distance_to(_stream[i - 1])
		went += _stream[i].distance_to(_stream[i - 1])
	return result


func _down(went: float) -> Array[Vector2]:
	for i: int in range(1, _stream.size()):
		var long := _stream[i].distance_to(_stream[i - 1])
		if went <= long:
			return [_stream[i - 1].lerp(_stream[i], went / long), (_stream[i] - _stream[i - 1]).normalized()]
		went -= long
	return []


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func player_at() -> Vector3:
	return to_local(player().global_position)


## The flower goes down Lethe, and others from the banks go with it.
func _drift(delta: float) -> void:
	for one: Dictionary in _afloat.duplicate():
		var node := one.node as MeshInstance3D
		one.late -= delta
		if float(one.late) > 0.0:
			continue
		one.went += delta * DRIFTS
		var there := _down(one.went)
		if there.is_empty():
			node.queue_free()
			_afloat.erase(one)
			continue
		var out := there[1].orthogonal() * (float(one.side) + 0.2 * sin(float(one.went) * 0.8))
		var fell := clampf(1.0 + float(one.late) / 1.1, 0.0, 1.0) if not one.first else 0.0
		node.visible = true
		node.position = Vector3(there[0].x + out.x, float(_data.water) + 0.025 + 0.012 * sin(float(one.went) * 5.0) + fell * 1.1, there[0].y + out.y)
		node.rotation = Vector3(0.06 * sin(float(one.went) * 3.0), float(one.went) * 0.7, 0.06 * cos(float(one.went) * 2.3))
		if one.first and int(one.follow) < 9 and float(one.late) < -2.2 * (int(one.follow) + 1):
			one.follow += 1
			_float(float(one.went) + randf_range(-1.0, 1.4), [0, 1, 2, 3, 4, 5, 7][randi() % 7], 0.01)


## --- The seven candlesticks ---

func _light_candles() -> void:
	var gold := _enamel(Color.WHITE)
	gold.set_shader_parameter(&"inner", 0.10)
	var places: Array[Transform3D] = []
	for row: Array in _data.candles:
		var place := _at(row[0], row[1], 0.0)
		places.append(place)
		_garden.stop(place.origin + Vector3.UP * 1.5, 0.4, 3.0)
	_crowd(_thing("candlestick"), places, gold)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.3, 2.3)
	var flames: Array[Transform3D] = []
	for place: Transform3D in places:
		flames.append(Transform3D(Basis.IDENTITY, place.origin + Vector3.UP * 4.68))
	var flame := P86Garden.paint("candle")
	flame.render_priority = 2
	_crowd(quad, flames, flame)
	var bands := _put(_paint_air(flames), Transform3D.IDENTITY, P86Garden.paint("band"))
	bands.extra_cull_margin = 3.0


func _paint_air(flames: Array[Transform3D]) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 56
	for i: int in flames.size():
		var from := flames[i].origin
		var out := from.z - 3.0
		for j: int in STEPS + 1:
			var t := float(j) / STEPS
			var middle := Vector3(from.x + 70.0 * t, from.y + 0.2 + 13.5 * sin(t * PI * 0.62), 3.0 + out * (1.0 + 1.5 * t))
			var half := lerpf(0.16, 1.55, pow(t, 0.55))
			for k: int in 2:
				tool.set_color(BANDS[i])
				tool.set_uv(Vector2(k, t))
				tool.set_uv2(Vector2(i, 0))
				tool.set_normal(Vector3(-0.3, 1, 0).normalized())
				tool.add_vertex(middle + Vector3(0, 0.12 * absf(out) * (k - 0.5) * signf(-out), (k * 2 - 1) * half))
			if j > 0:
				var here := i * (STEPS + 1) * 2 + j * 2
				for index: int in [here - 2, here - 1, here + 1, here - 2, here + 1, here] as Array[int]:
					tool.add_index(index)
	return tool.commit()


## --- Those who walk with the car ---

func _place_elders() -> void:
	var white := _stone(Color("#ddd5c8"))
	var gilt := _enamel(Color("#fbf4e4"), 0.5)
	gilt.set_shader_parameter(&"first", Color("#ffd98a"))
	var places: Array[Array] = [[] as Array[Transform3D], [] as Array[Transform3D]]
	var dice := RandomNumberGenerator.new()
	dice.seed = 24
	for row: Array in _data.elders:
		var kind := (int(row[2]) + (1 if float(row[3]) > 0.0 else 0)) % 2
		var place := _at(row[0], row[1], 270.0 + dice.randf_range(-7.0, 7.0), dice.randf_range(0.96, 1.05))
		places[kind].append(place)
		_garden.stop(place.origin + Vector3.UP * 0.9, 0.38, 1.8)
	for kind: int in 2:
		var name_ := "elder_a" if kind == 0 else "elder_b"
		_crowd(FinaleFigures.mesh("p86_" + name_), places[kind], white)
		_crowd(FinaleFigures.mesh("p86_crown_a" if kind == 0 else "p86_crown_b"), places[kind], gilt)


func _place_creatures() -> void:
	var marble := _enamel(Color("#d9cdbb"), 0.35)
	for id: String in _data.beasts:
		var spot: Array = _data.beasts[id]
		var place := _at(spot[0], spot[1], 270.0, 0.95 if id != "man" else 1.05)
		if id == "man":
			_put(FinaleFigures.mesh("p86_winged_man"), place, _stone(Color("#ddd0bf")))
			_put(_thing("man_wings"), place, marble)
			_garden.stop(place.origin + Vector3.UP, 0.5, 2.0)
		else:
			_put(_thing(id), place, marble)
			for z: float in ([-0.7, 0.0, 0.7] if id != "eagle" else [0.0]):
				_garden.stop(place.translated_local(Vector3(0, 1.0, z)).origin, 0.5, 2.0)
	var griffin := _enamel(Color("#f6efe4"), 0.5)
	griffin.set_shader_parameter(&"stain", Color("#b02a18"))
	griffin.set_shader_parameter(&"stained", 0.9)
	var place := _spot("griffin").scaled_local(Vector3.ONE * 1.12)
	_put(_thing("griffin"), place, griffin)
	for z: float in [-1.0, -0.2, 0.6]:
		_garden.stop(place.translated_local(Vector3(0, 1.0, z)).origin, 0.55, 2.4)
	var car := _enamel(Color("#8e1f1a"), 0.7)
	var there := _spot("chariot").scaled_local(Vector3.ONE * 1.12)
	_put(_thing("car"), there, car)
	var lady := _stone(Color("#fbeee2"), 0.05, 0.25)
	lady.set_shader_parameter(&"glow", Color("#3a1a10"))
	_put(FinaleFigures.mesh("p86_lady"), there.translated_local(Vector3(0, 0.72, -0.12)), lady)
	for z: float in [-0.5, 0.4]:
		_garden.stop(there.translated_local(Vector3(0, 1.0, z)).origin, 1.15, 2.4)
	_garden.stop(there.translated_local(Vector3(0, 1.0, 1.8)).origin, 0.3, 2.0)
	handle("Touch the chariot", Vector3(2.8, 1.8, 2.8), there.origin + Vector3.UP * 1.1, func(_player: Player) -> void: _touch())
	# "And after, two old men in habit unlike", then four of humble aspect, and one who slept.
	var kinds: Array[String] = ["p86_paul", "p86_elder_c", "p86_elder_a", "p86_elder_c", "p86_elder_b", "p86_elder_c", "p86_john"]
	var stone := _stone(Color("#ddd0bf"))
	for i: int in kinds.size():
		var spot: Array = _data.last[i]
		var at := _at(spot[0], spot[1], 270.0 + (i * 37 % 13) - 6.0)
		_put(FinaleFigures.mesh(kinds[i]), at, stone)
		_garden.stop(at.origin + Vector3.UP * 0.9, 0.38, 1.8)


## --- Those who dance ---

func _place_dancers() -> void:
	var figures: Array[String] = ["p86_dance_a", "p86_dance_b", "p86_dance_c", "p86_dance_a"]
	for r: int in 2:
		var ring: Array = _data.rounds[r]
		var count := int(ring[3])
		var foot := _at(ring[0], ring[1], 0.0).origin
		var root := pivot(foot, _scene.day)
		_rings.append(root)
		for i: int in count:
			var a := TAU * i / count
			var color: Color = [RED, GREEN, SNOW][i] if r == 0 else PURPLE
			var stone := _stone(color, 0.35, 0.45)
			_put(FinaleFigures.mesh(figures[i]), Transform3D(Basis(Vector3.UP, a + PI), Vector3(sin(a), 0, cos(a)) * float(ring[2])), stone, root)
		_garden.stop(foot + Vector3.UP * 0.9, float(ring[2]) + 0.2, 1.8)
		handle("Dance", Vector3(3.6, 1.7, 3.6), foot + Vector3.UP * 0.9, func(_player: Player) -> void: _dance(r))


## The ring goes once around.
func _dance(which: int) -> void:
	if _turning[which] != null and _turning[which].is_running():
		return
	var root := _rings[which]
	sound("p86_dance", root.position + Vector3.UP, -4.0)
	_turning[which] = create_tween()
	_turning[which].tween_property(root, ^"rotation:y", root.rotation.y + TAU * (1.0 if which == 0 else -1.0), 11.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var up := create_tween()
	for i: int in 8:
		up.tween_property(root, ^"position:y", root.position.y + 0.05, 0.69).set_trans(Tween.TRANS_SINE)
		up.tween_property(root, ^"position:y", root.position.y, 0.69).set_trans(Tween.TRANS_SINE)


## --- The tree ---

func _raise_tree() -> void:
	var place := _spot("tree")
	var bark := P86Garden.paint("bark")
	for row: Array in [[&"bark", load("res://art/textures/greenhouse_bark/color.jpg")], [&"bark_normal", load("res://art/textures/greenhouse_bark/normal.jpg")], [&"tint", Color("#cdbfb2")], [&"ground_map", load(P86Garden.PICTURE % "ground")], [&"top", to_global(Vector3(0, P86Scene.TOP, 0)).y]]:
		bark.set_shader_parameter(row[0], row[1])
	_put(P86Garden.mesh_of(P86Garden.TREES, "bare_wood"), place, bark)
	_blossom = P86Garden.paint("leaf")
	_blossom.set_shader_parameter(&"leaves", load(P86Garden.PICTURE % "blossom"))
	_blossom.set_shader_parameter(&"blossom", 1.0)
	_blossom.set_shader_parameter(&"grown", 0.0)
	var leaves := _put(P86Garden.mesh_of(P86Garden.TREES, "bare_leaf"), place, _blossom)
	leaves.name = "Blossom"
	leaves.visible = false
	_leaves = leaves
	_shed(place.origin)
	_garden.stop(place.origin + Vector3.UP * 1.5, 0.75, 3.4)


var _leaves: MeshInstance3D
var _falling: MultiMeshInstance3D
var _fallen := P86Garden.paint("petals")


## Petals come down from the tree once it is in flower, and lie in the grass below it.
func _shed(foot: Vector3) -> void:
	var petal := QuadMesh.new()
	petal.size = Vector2(0.046, 0.038)
	var dice := RandomNumberGenerator.new()
	dice.seed = 32
	for lies: bool in [false, true]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = petal
		many.instance_count = 1900 if lies else 260
		for i: int in many.instance_count:
			var place := Transform3D.IDENTITY
			var out := Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf_range(0.01, 1.0)) * 6.5
			if lies:
				var at := Vector2(foot.x - 0.8 + out.x, foot.z + out.y)
				var size := dice.randf_range(0.9, 1.6)
				place = Transform3D(Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, PI / 2.0 + dice.randf_range(-0.5, 0.5)) * Basis.from_scale(Vector3.ONE * size), Vector3(at.x, P86Garden.height(at) + dice.randf_range(0.02, 0.22) * dice.randf(), at.y))
			many.set_instance_transform(i, place)
			many.set_instance_custom_data(i, Color(clampf(out.length() / 6.5 * 0.5 + dice.randf() * 0.4, 0.0, 0.9) if lies else dice.randf(), dice.randf(), dice.randf(), dice.randf()))
		many.custom_aabb = AABB(foot - Vector3(9, 2, 9), Vector3(18, 17, 18))
		var paint := _fallen if lies else P86Garden.paint("petals")
		paint.set_shader_parameter(&"blossom", 1.0)
		paint.set_shader_parameter(&"middle", to_global(foot + Vector3(-1.0, 6.0, 0.0)))
		paint.set_shader_parameter(&"cloud_size", Vector3(15.0, 12.0, 15.0))
		var node := _garden._show(many, paint)
		node.visible = false
		if lies:
			_ground_petals = node
		else:
			_falling = node


var _ground_petals: MultiMeshInstance3D


## For the pictures of the tree in flower.
func show_blossom() -> void:
	bloomed = true
	_open_tree(0.0)


func _touch() -> void:
	sound("p86_dance", _spot("chariot").origin + Vector3.UP * 1.5, -10.0, 0.7)
	if not bloomed:
		bloomed = true
		_open_tree(8.0)
	_garden.petals.set_shader_parameter(&"cloud", 2.2)


## "Less than of rose and more than violet a hue disclosing, was renewed the tree."
func _open_tree(seconds: float) -> void:
	_leaves.visible = true
	if seconds <= 0.0:
		_blossom.set_shader_parameter(&"grown", 1.0)
		_fallen.set_shader_parameter(&"lie", 1.0)
		_falling.visible = true
		_ground_petals.visible = true
		return
	sound("p86_blossom", _spot("tree").origin + Vector3.UP * 6.0, 2.0)
	var tween := create_tween()
	tween.tween_method(func(value: float) -> void: _blossom.set_shader_parameter(&"grown", value), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_falling.show)
	tween.tween_callback(_ground_petals.show)
	tween.tween_method(func(value: float) -> void: _fallen.set_shader_parameter(&"lie", value), 0.01, 1.0, 45.0)


## --- The fountain ---

func _fill_fountain() -> void:
	var place := _spot("fountain")
	var root := pivot(place.origin, _scene.day)
	_put(_thing("fountain"), Transform3D.IDENTITY, _enamel(Color("#f3ebdf"), 0.4), root)
	_garden.stop(place.origin + Vector3.UP * 0.3, 1.72, 1.0)
	var falls := P86Garden.paint("fall")
	var still := P86Garden.paint("fall")
	still.set_shader_parameter(&"falls", 0.0)
	var veil := CylinderMesh.new()
	veil.top_radius = 0.93
	veil.bottom_radius = 1.06
	veil.height = 1.1
	veil.cap_top = false
	veil.cap_bottom = false
	veil.radial_segments = 40
	_put(veil, Transform3D(Basis.IDENTITY, Vector3(0, 0.93, 0)), falls, root)
	for row: Array in [[1.36, 0.40], [0.84, 1.475]]:
		var pool := CylinderMesh.new()
		pool.top_radius = row[0]
		pool.bottom_radius = row[0]
		pool.height = 0.01
		pool.cap_bottom = false
		_put(pool, Transform3D(Basis.IDENTITY, Vector3(0, row[1], 0)), still, root)
	loop("loop_p86_stream", place.origin + Vector3.UP, -3.0, 16.0, _scene.day).play(2.0)
	# "On this side it descends with power to take away the memory of sin; on that, of every good deed done restores it."
	for row: Array in [["Drink from Lethe", Vector3(-1.5, 0.45, 0.6), _drink_lethe], ["Drink from Eunoe", Vector3(1.5, 0.45, 0.6), _drink_eunoe]]:
		handle(row[0], Vector3(1.1, 0.7, 2.0), place.origin + (row[1] as Vector3), row[2])


func _drink_lethe(_player: Player) -> void:
	sound("p86_water", _spot("fountain").origin + Vector3.UP, 0.0)
	fact("p86_lethe")
	var tween := create_tween()
	tween.tween_method(func(value: float) -> void: _garden.lethe.set_shader_parameter(&"silver_at", value), 0.0, 170.0, 24.0)
	tween.tween_callback(func() -> void: _garden.lethe.set_shader_parameter(&"silver_at", -10.0))


func _drink_eunoe(_player: Player) -> void:
	sound("p86_water", _spot("fountain").origin + Vector3.UP, 0.0, 1.12)
	fact("p86_eunoe")
	_garden.open_flowers(Vector2(_spot("fountain").origin.x, _spot("fountain").origin.z))
	var tween := create_tween()
	tween.tween_method(func(value: float) -> void: _garden.eunoe.set_shader_parameter(&"silver_at", value), 0.0, 90.0, 13.0)
	tween.tween_callback(func() -> void: _garden.eunoe.set_shader_parameter(&"silver_at", -10.0))


## --- The bench, the stones in the stream and the door at the rim ---

func _furnish() -> void:
	var marble := _enamel(Color("#ece2d2"), 0.2)
	var bench := _spot("bench")
	_put(_thing("bench"), bench, marble)
	for x: float in [-0.45, 0.45]:
		var seat := Seat.new()
		seat.size = Vector3(0.8, 1.0, 0.6)
		seat.transform = bench.translated_local(Vector3(x, 0.5, 0))
		add_child(seat)
	for x: float in [-0.6, 0.0, 0.6]:
		_garden.stop(bench.translated_local(Vector3(x, 0.24, 0)).origin, 0.27, 0.48)
	var arch := _spot("arch")
	marble = _enamel(Color("#f0e7da"), 0.25)
	marble.set_shader_parameter(&"gold", Color("#3f6a24")) # Ivy.
	arch.origin.y = P86Scene.TOP + P86Scene.MOUND
	_put(_thing("arch"), arch.translated_local(Vector3(0, -0.04, 0)), marble)
	for side: float in [-1.36, 1.36]:
		_garden.stop(arch.translated_local(Vector3(side, 1.5, 0)).origin, 0.36, 3.2)
	var rim := _enamel(Color("#e9dfd0"), 0.12)
	rim.set_shader_parameter(&"gold", Color("#3f6a24"))
	_put(_thing("ledges"), Transform3D(arch.basis, Vector3(arch.origin.x, P86Scene.TOP, arch.origin.z)), rim)
	# Those who sang of the golden age "dreamed of this place", and what they built has fallen here.
	for row: Array in [["column_0", 119.6, -7.2, 40.0, 0.5, 4.0], ["column_1", 119.4, 4.9, 200.0, 0.5, 2.8], ["column_2", 115.8, -8.6, 100.0, 0.5, 1.6], ["drum", 116.6, 4.2, 62.0, 0.55, 0.7], ["drum", 120.9, -5.5, -28.0, 0.55, 0.7], ["column_2", 121.8, 21.6, 10.0, 0.5, 1.6]]:
		var place := _at(row[1], row[2], row[3])
		_put(_thing(row[0]), place.translated_local(Vector3(0, -0.06, 0)), rim)
		_garden.stop(place.origin + Vector3.UP * float(row[5]) / 2.0, row[4], row[5])
	var stones: Array[Transform3D] = []
	for i: int in (_data.steps as Array).size():
		var step: Array = _data.steps[i]
		stones.append(Transform3D(Basis(Vector3.UP, i * 1.9).scaled(Vector3(1.05, 1.0, 1.05)), Vector3(step[0], float(_data.water) + 0.06, step[1])))
		_garden.stop(stones[-1].origin + Vector3.DOWN * 0.24, 0.44, 0.68)
	_crowd(_thing("step_0"), stones, _enamel(Color("#d8cdbb"), 0.2))


func _process(delta: float) -> void:
	if _set_afloat == null or not _scene.day.visible:
		return
	_drift(delta)
	var at := player_at() if player() != null else Vector3.ZERO
	# The flower can be set on the water wherever the stream is near.
	var by := _down(_nearest(at))
	var near := not by.is_empty() and by[0].distance_to(Vector2(at.x, at.z)) < 3.4 and Hands.has(self, "p86_flower")
	_set_afloat.collision_layer = Interactable.LAYER if near else 0
	if near:
		_set_afloat.position = Vector3(by[0].x, float(_data.water), by[0].y)
	if not bloomed and not _seen and at.y > 9.0 and at.distance_to(_spot("tree").origin) < 6.5:
		_seen = true
		_touch()
