class_name P84People
extends Prop
## The avaricious, who lie in the dust with their backs to heaven. Pope Adrian answers whoever kneels to him,
## and at the end Statius rises, after five hundred years and more.

const STATIUS := 12 ## Which of them it is, as in tools/finale/land/p84.py.
const STANDS := Vector3(18.7, 0, -3.1)
const ADRIAN := 0
const GREAT := 1.3 ## How much larger he lies there than the others. Also in tools/finale/land/p84.py.
const TOGETHER := 12.0 ## How wide a group of those farther off is on Low.
const KNEELS := 3.0 ## How near.
const ANSWERS: Array[String] = ["“Straighten thy legs, and upward raise thee, brother,”", "“Err not, fellow-servant am I\nWith thee and with the others to one power.”"]
const SOLID := {"p84_folded": Vector3(0.62, 0.44, 0.9), "": Vector3(0.62, 0.3, 1.75), "p84_adrian": Vector3(0.75, 0.42, 2.7)}

var statius: MeshInstance3D
var adrian: MeshInstance3D

var _lying: MeshInstance3D
var _still: CollisionShape3D
var _crowds: Array[Node] = []
var _knelt := 0.0
var _answered := false


func _ready() -> void:
	var scenery := P84Scenery.of(self)
	var flesh := scenery.paint("figure", {"crowd": true, "color": Color("#c9b9a2")})
	var kinds: Dictionary[String, Array] = {}
	var people := P84Ground.of().people
	for i: int in people.size():
		var entry: Array = people[i]
		var kind := String(entry[0])
		_lie_solid(i, kind, entry)
		if i == STATIUS or i == ADRIAN:
			continue
		if not kinds.has(kind):
			kinds[kind] = []
		var size := (0.98 if kind.ends_with("_far") else 1.07) + 0.1 * fposmod(kinds[kind].size() * 0.618, 1.0)
		(kinds[kind] as Array).append(entry + [size])
	_lay_all(kinds, flesh)
	Settings.graphics_changed.connect(_lay_all.bind(kinds, flesh))
	adrian = _one(people[ADRIAN], scenery.paint("figure", {"color": Color("#eee2cc"), "seen": Vector2(0.9, 1.0), "rim": 0.6, "dusty": 0.35, "lies_low": 0.3, "cope": 1.0}))
	adrian.scale = Vector3.ONE * GREAT
	_lying = _one(people[STATIUS], scenery.paint("figure", {"color": Color("#c9b9a2"), "seen": Vector2(float(people[STATIUS][5]), float(people[STATIUS][6]))}))
	statius = FinaleFigures.one("p84_statius", scenery.paint("figure", {"color": Color("#e4d9c6"), "rim": 0.6, "dusty": 0.35, "seen": Vector2(0.9, 1.0)}))
	statius.position = P84Ground.of().on(STANDS.x, STANDS.z, -0.02)
	statius.rotation.y = 0.9 + PI
	add_child(statius)
	statius.visible = false


## He gets up behind the falling dust, or has long been standing.
func raise() -> void:
	statius.visible = true
	_lying.visible = false
	var shape := CylinderShape3D.new()
	shape.radius = 0.36
	shape.height = 1.8
	_still.shape = shape
	_still.transform = Transform3D(Basis.IDENTITY, statius.position + Vector3.UP * 0.9)


func _process(delta: float) -> void:
	if _answered:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var near := player.global_position.distance_to(adrian.global_position) < KNEELS
	_knelt = _knelt + delta if near and player.station == null and Input.is_action_pressed(&"crouch") else 0.0
	if _knelt > 0.8:
		_answered = true
		sound("p84_adrian", adrian.position + Vector3.UP * 0.2, -4.0)
		Captions.say(self, ANSWERS[0], 4.0)
		get_tree().create_timer(4.2, false).timeout.connect(func() -> void: Captions.say(self, ANSWERS[1], 5.5))
		fact("p84_adrian")
		get_tree().create_timer(14.0, false).timeout.connect(func() -> void: _answered = false)


func _place(entry: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(entry[4])), Vector3(entry[1], entry[2], entry[3]))


func _one(entry: Array, material: Material) -> MeshInstance3D:
	var node := FinaleFigures.one(String(entry[0]), material)
	node.transform = _place(entry)
	add_child(node)
	return node


## How plainly a crowd is drawn goes by whoever of it is nearest, so on Low they are laid in small groups.
func _lay_all(kinds: Dictionary[String, Array], material: Material) -> void:
	for crowd: Node in _crowds:
		crowd.queue_free()
	_crowds.clear()
	for kind: String in kinds:
		var groups: Dictionary[Vector2i, Array] = {}
		var wide := 1000.0 if not P84Scenery.is_low() else TOGETHER if kind.ends_with("_far") else 1.0
		for entry: Array in kinds[kind]:
			var group := Vector2i(floori(float(entry[1]) / wide), floori(float(entry[3]) / wide)) if wide < 1000.0 else Vector2i.ZERO
			(groups.get_or_add(group, []) as Array).append(entry)
		for group: Vector2i in groups:
			_lay(kind, groups[group], material)


func _lay(kind: String, entries: Array, material: Material) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = FinaleFigures.mesh(kind)
	many.instance_count = entries.size()
	for i: int in entries.size():
		var e: Array = entries[i]
		var size: float = e[7]
		many.set_instance_transform(i, _place(e).scaled_local(Vector3.ONE * size))
		many.set_instance_custom_data(i, Color(e[5], e[6], fposmod(float(e[1]) * 0.7, 1.0), 1.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.lod_bias = P84Scenery.ON_LOW if P84Scenery.is_low() else 1.0
	add_child(node)
	_crowds.append(node)


func _lie_solid(i: int, kind: String, entry: Array) -> void:
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = SOLID.get(kind.trim_suffix("_far"), SOLID[""])
	solid.shape = shape
	solid.transform = _place(entry) * Transform3D(Basis.IDENTITY, Vector3(0, shape.size.y / 2.0, 0.25 if shape.size.z < 1.0 else -0.12 if i != ADRIAN else -0.4))
	add_child(solid)
	if i == STATIUS:
		_still = solid
