class_name B12People
extends Prop
## The gluttons, who lie in the mud: a crowd, five who turn over in their sleep, and Ciacco,
## who sits up as the player passes and then "fell therewith prone like the other blind".

const FILE := "res://data/finale/b12_people.json"
const CIACCO := Vector3(-2.7, 0, 2.6)
const TURNERS: Array[Vector3] = [Vector3(3.3, 1.9, -1.6), Vector3(-3.6, 0.4, -5.2), Vector3(-6.0, 2.6, 13.0)] # x, which way it faces, z.
const BURIED := Vector3(-3.2, 0.9, 6.6) ## One on his back, whose face the mud has covered.
const CLEAN := 45.0 # Seconds until the rain has covered it again.
const NEAR := 4.6
const RISES := 3.4 ## Seconds.
const SITS := 13.0
const FLESH := Color("#6f6353")

var ciacco: B12Mover

var _turners: Array[B12Mover] = []
var _time := 0.0
var _sat := 0.0
var _may_rise := true
var _buried: ShaderMaterial
var _clean := 0.0
var _linear := 0.0 # How far he has risen, before it is eased.


func _ready() -> void:
	var base := global_position.y
	var kinds: Dictionary[String, Array] = {}
	for entry: Array in JSON.parse_string(FileAccess.get_file_as_string(FILE)) as Array:
		var kind := String(entry[0])
		if not kinds.has(kind):
			kinds[kind] = []
		(kinds[kind] as Array).append(entry)
	var skin := B12Weather.flesh(FLESH, base, 1.05)
	skin.set_shader_parameter(&"crowd", true)
	for kind: String in kinds:
		_lay(kind, kinds[kind], skin)
	var his := B12Weather.flesh(Color("#8d7961"), base, 1.0)
	his.set_shader_parameter(&"seen", Vector2(0.7, 0.8))
	ciacco = _mover("b12_ciacco", CIACCO, 1.15, his, 0.05)
	for i: int in TURNERS.size():
		_turners.append(_mover("b12_turner", Vector3(TURNERS[i].x, 0, TURNERS[i].z), TURNERS[i].y, his, 0.09))
	_bury(base)
	var body := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.5
	shape.height = 1.6
	body.shape = shape
	body.position = ciacco.position
	add_child(body)


func _process(delta: float) -> void:
	_time += delta
	for i: int in _turners.size(): # Each turns over now and then, and back.
		var at := fposmod(_time + i * 11.0, 34.0)
		_turners[i].risen = smoothstep(4.0, 9.0, at) * (1.0 - smoothstep(20.0, 25.0, at))
	if _clean > 0.0:
		_clean = maxf(0.0, _clean - delta)
		_buried.set_shader_parameter(&"wiping", minf(minf(_clean / 20.0, 1.0), (CLEAN - _clean) / 0.8))
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var far := Vector2(player.global_position.x - ciacco.global_position.x, player.global_position.z - ciacco.global_position.z).length()
	if far > 12.0:
		_may_rise = true
	if far < NEAR and _may_rise and _sat <= 0.0:
		_may_rise = false
		_sat = SITS
		sound("finale_b12_mud_pull", ciacco.position, -8.0, 0.8)
	_sat = maxf(0.0, _sat - delta)
	ciacco.risen = _eased(move_toward(_linear, 1.0 if _sat > 0.0 else 0.0, delta / RISES))


func _eased(to: float) -> float:
	if to <= 0.0 and _linear > 0.0:
		sound("finale_b12_mud_fall", ciacco.position, -10.0)
	_linear = to
	return smoothstep(0.0, 1.0, to)


func _bury(base: float) -> void:
	_buried = B12Weather.flesh(Color("#a3937c"), base, 2.6)
	_buried.set_shader_parameter(&"seen", Vector2(0.6, 0.9))
	var man := FinaleFigures.one("b12_supine", _buried)
	man.position = Vector3(BURIED.x, B12Field.of().height(BURIED.x, BURIED.z) - 0.1, BURIED.z)
	man.rotation.y = BURIED.y
	add_child(man)
	var face := man.position + Basis(Vector3.UP, BURIED.y) * Vector3(0.0, 0.24, -0.74)
	var there := to_global(face)
	_buried.set_shader_parameter(&"wiped", Vector4(there.x, there.y, there.z, 0.24))
	handle("Wipe the mud from his face", Vector3(0.4, 0.4, 0.4), face, func(_player: Player) -> void:
		_clean = CLEAN if _clean <= 0.0 else minf(CLEAN - 0.8, _clean + 20.0)
		sound("finale_b12_wipe", face, -4.0))


func _mover(figure: String, at: Vector3, yaw: float, material: Material, sink: float) -> B12Mover:
	var mover := B12Mover.make(figure, material)
	mover.position = Vector3(at.x, B12Field.of().height(at.x, at.z) - sink, at.z)
	mover.rotation.y = yaw
	add_child(mover)
	return mover


func _lay(kind: String, entries: Array, skin: Material) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = FinaleFigures.mesh(kind)
	many.instance_count = entries.size()
	for i: int in entries.size():
		var e: Array = entries[i]
		var lean := Vector3(-float(e[5]), 1.0, -float(e[6])).normalized()
		var basis_ := Basis(Quaternion(Vector3.UP, lean)) * Basis(Vector3.UP, e[4])
		many.set_instance_transform(i, Transform3D(basis_.scaled(Vector3.ONE * float(e[7])), Vector3(e[1], e[2], e[3])))
		many.set_instance_custom_data(i, Color(e[8], e[9], fposmod(i * 0.618, 1.0), 1.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
