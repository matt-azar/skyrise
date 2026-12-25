class_name D91Company
extends Prop
## Those who fought, on their knees round the bowl, each on a drum with his name: the eight whom Cacciaguida
## names in canto 18. When a name is touched, a light goes from him to the cross. Also the standing stones on
## the rim, the garnets and the fallen rocks.

const FIGURE := preload("res://game/props/finale/paradiso/d91_figure.gdshader")
const GARNET := preload("res://game/props/finale/paradiso/d91_garnet.gdshader")
const MODEL := "res://art/models/finale_rock/%s.glb"
const PLACES := "res://data/finale/d91.json"
const AXIS := -4.0 # These are the same as in tools/finale/land/d91.py.
const OUT := 40.5
const DRUM_TOP := 2.5
const SCALE := 6.0
const NAMES: Array[String] = ["Joshua", "Maccabeus", "Charlemagne", "Orlando", "William", "Renouard", "Godfrey", "Robert Guiscard"] ## As in canto 18.
const FIGURES: Array[String] = ["joshua", "maccabeus", "charlemagne", "orlando", "william", "renouard", "godfrey", "guiscard"]
const DEGREES: Array[float] = [112.0, -112.0, 78.0, -78.0, 46.0, -148.0, 148.0, -46.0]
const STELE_OUT := 57.6

var hearts: FinaleSouls
var _paint: Array[ShaderMaterial] = []
var _named: Array[float] = []


## A place round the bowl, by degrees from the south.
static func on(degrees: float, out: float, y := 0.0) -> Vector3:
	var a := deg_to_rad(degrees)
	return Vector3(sin(a) * out, y, cos(a) * out + AXIS)


## The first mesh of a carved model, or its solid.
static func carved(model: String, solid := false) -> Mesh:
	var scene := (load(MODEL % model) as PackedScene).instantiate()
	var mesh: Mesh
	for node: Node in scene.get_children():
		if (String(node.name) == "solid") == solid and node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
			break
	scene.free()
	return mesh


## Touches one of the names, by its place in NAMES.
func call_name(which: int) -> void:
	_named[which] = 1.0
	sound("d91_name", on(DEGREES[which], OUT - 4.0, 2.0), 0.0, [1.0, 1.122, 0.891, 1.335, 1.0, 0.749, 1.189, 0.841][which])
	D91Mars.of(self).splendor(hearts.places[which])


func _ready() -> void:
	var mars := D91Mars.of(self)
	var drum := carved("d91_drum")
	var red := mars.stone({"shine": 0.5, "meters": 1.6, "depth": 0.35, "bright": 1.1})
	var drums: Array[Transform3D] = []
	var breasts: Array[Vector3] = []
	for i: int in NAMES.size():
		var turn := deg_to_rad(DEGREES[i]) + PI # Toward the middle.
		var at := on(DEGREES[i], OUT)
		drums.append(Transform3D(Basis(Vector3.UP, turn), at))
		var paint := mars.wear(FIGURE)
		FinaleFigures.carve(paint)
		paint.set_shader_parameter(&"dust", Color(0.55, 0.16, 0.12, 0.25))
		_paint.append(paint)
		_named.append(0.0)
		var figure := FinaleFigures.one("d91_" + FIGURES[i], paint)
		figure.position = at + Vector3.UP * (DRUM_TOP + 0.06) # Their hems hang a little lower than their feet.
		figure.rotation.y = turn
		figure.scale = Vector3.ONE * SCALE
		add_child(figure)
		breasts.append(figure.transform * Vector3(0, 0.9, 0.24))
		var solid := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 4.3
		shape.height = DRUM_TOP * 2.0
		solid.shape = shape
		solid.position = at
		add_child(solid)
		var front := pivot(at + Vector3.UP * 1.5)
		front.rotation.y = turn
		var words_ := words(NAMES[i].to_upper(), 0.4 if NAMES[i].length() < 12 else 0.29, Vector3(0, 0, 4.02), Color("#ffcf86"), "garamond", front)
		words_.shaded = false
		handle("Touch the name", Vector3(3.2, 1.6, 0.4), Vector3(0, 0, 4.3), func(_player: Player) -> void: call_name(i), front)
	_many(drum, drums, red)
	hearts = FinaleSouls.crowd(breasts, Color(1.0, 0.72, 0.6), 0.55, 5)
	hearts.value(&"drift", 0.04)
	add_child(hearts)
	_add_steles(mars)
	_add_garnets(mars)
	_add_rocks(mars)


func _process(delta: float) -> void:
	for i: int in _named.size():
		if _named[i] > 0.0:
			_named[i] = maxf(_named[i] - delta / 5.0, 0.0)
			_paint[i].set_shader_parameter(&"named", smoothstep(0.0, 0.7, _named[i]) * smoothstep(1.0, 0.9, _named[i]))
			hearts.tint(i, Color(1.0, 0.72, 0.6), 1.0 + _named[i] * 2.0)


func _add_steles(mars: D91Mars) -> void:
	var places: Array[Transform3D] = []
	var dice := RandomNumberGenerator.new()
	dice.seed = 14
	for i: int in 24:
		var degrees := 7.5 + i * 15.0
		if i in [0, 23, 9, 17]:
			continue # Near the gate, and two that are gone.
		var turn := Basis(Vector3.UP, deg_to_rad(degrees) + PI) * Basis(Vector3.BACK, dice.randf_range(-0.05, 0.05)) * Basis(Vector3.RIGHT, dice.randf_range(-0.04, 0.03))
		var at := on(degrees, STELE_OUT, 5.0)
		if i in [5, 20]: # These have fallen toward the bowl.
			turn = Basis(Vector3.UP, deg_to_rad(degrees) + PI + 0.5) * Basis(Vector3.RIGHT, PI / 2.0 - 0.27)
			at = on(degrees, STELE_OUT - 1.5, 4.75)
		places.append(Transform3D(turn.scaled(Vector3.ONE * dice.randf_range(1.0, 1.25)), at))
		var solid := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.3, 3.6, 0.45)
		solid.shape = shape
		solid.transform = Transform3D(turn, at + turn * Vector3(0, 1.8, 0))
		add_child(solid)
	_many(carved("d91_stele"), places, mars.stone({"shine": 0.25, "meters": 1.2, "depth": 0.5, "bright": 1.15}))


func _add_garnets(mars: D91Mars) -> void:
	var places: Array[Transform3D] = []
	for row: Array in Building.read_json(PLACES).garnets:
		var at := Vector3(row[0], row[1], row[2])
		places.append(Transform3D(Basis.from_euler(Vector3(row[4], row[5], row[6])).scaled(Vector3.ONE * float(row[3])), at))
		if float(row[3]) > 0.45 and at.y < 7.0:
			var solid := CollisionShape3D.new()
			var shape := SphereShape3D.new()
			shape.radius = float(row[3]) * 0.85
			solid.shape = shape
			solid.position = at
			add_child(solid)
	for degrees: float in DEGREES: # Set in the drums, one over each pillar.
		for i: int in 20:
			var turn := deg_to_rad(18.0 * i + 9.0)
			if absf(wrapf(turn, -PI, PI)) > 0.42:
				var frame := Basis(Vector3.UP, deg_to_rad(degrees) + PI + turn)
				places.append(Transform3D(frame.scaled(Vector3.ONE * 0.085), on(degrees, OUT, 2.34) + frame * Vector3(0, 0, 4.34)))
	_many(_garnet(), places, mars.wear(GARNET))


func _add_rocks(mars: D91Mars) -> void:
	var places: Array[Transform3D] = []
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var form := carved("d91_boulder", true).create_convex_shape()
	for spot: Array in [[24.0, 45.5, 2.0, 1.5], [27.5, 47.4, 2.6, 0.8], [-22.0, 49.0, 3.0, 1.7], [-26.0, 46.6, 2.4, 0.7], [62.0, 47.0, 2.5, 1.9], [95.0, 49.0, 3.0, 1.6], [131.0, 44.0, 1.7, 2.2], [165.0, 47.0, 2.5, 1.8], [-168.0, 43.0, 1.4, 2.0],
			[-130.0, 46.0, 2.3, 1.5], [-95.0, 47.5, 2.7, 2.1], [-62.0, 45.0, 2.0, 1.3], [128.0, 24.0, 0.0, 1.5], [-140.0, 22.0, 0.0, 1.8], [-133.0, 25.0, 0.0, 0.7], [84.0, 27.0, 0.0, 0.8]] as Array[Array]:
		var turn := Basis.from_euler(Vector3(dice.randf_range(-0.3, 0.3), dice.randf_range(0, TAU), dice.randf_range(-0.3, 0.3)))
		var place := Transform3D(turn.scaled(Vector3.ONE * float(spot[3])), on(spot[0], spot[1], spot[2]))
		places.append(place)
		var solid := CollisionShape3D.new()
		solid.shape = form
		solid.transform = place
		add_child(solid)
	_many(carved("d91_boulder"), places, mars.stone({"meters": 3.0, "bright": 1.0}))


func _many(mesh: Mesh, places: Array[Transform3D], material: Material) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## A crystal with twelve sides, each a rhombus.
func _garnet() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis: int in 3:
		for one: float in [-1.0, 1.0]:
			for other: float in [-1.0, 1.0]:
				# Two points on the axes and two corners of a cube make each side.
				var a := Vector3.ZERO
				var b := Vector3.ZERO
				var c := Vector3.ONE * 0.5
				a[(axis + 1) % 3] = one
				b[(axis + 2) % 3] = other
				c[(axis + 1) % 3] = one * 0.5
				c[(axis + 2) % 3] = other * 0.5
				var d := c
				c[axis] = 0.5
				d[axis] = -0.5
				for corner: Vector3 in [a, c, b, a, b, d]:
					tool.set_normal((a + b).normalized())
					tool.add_vertex(corner)
	return tool.commit()
