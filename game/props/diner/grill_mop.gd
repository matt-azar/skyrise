extends Prop
## A mop in a rolling bucket with a wringer. The mop leaves a wet shine that dries.

const DRY_SECONDS := 40.0
const MOST := 24

var _mop: Node3D
var _lever: Node3D
var _use: Interactable
var _wet: MultiMesh
var _ages: Array[float] = []
var _damp := 1.0


func _ready() -> void:
	_mop = look()
	add_child(_mop)
	_mop.transform = Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0.02, 0.16, -0.08))
	_lever = pivot(Vector3(0.12, 0.48, 0.1))
	var made := BowlingAssembly.new()
	made.tube([Vector3.ZERO, Vector3(0.0, 0.22, 0.03)], 0.009, "#c3c8cb r0.35 m0.8", 6)
	made.rounded(Vector3(0.03, 0.09, 0.03), 0.012, Vector3(0, 0.25, 0.034), "#c4202b r0.4")
	part(made.build(), Vector3.ZERO, _lever)
	handle("Work the wringer", Vector3(0.12, 0.34, 0.14), Vector3(0.12, 0.62, 0.12), func(_player: Player) -> void:
		_damp = 1.0
		sound("diner_grill_wring", Vector3(0, 0.5, 0), -7.0)
		var move := create_tween().set_trans(Tween.TRANS_SINE)
		move.tween_property(_lever, "rotation:x", 1.1, 0.4)
		move.tween_property(_lever, "rotation:x", 0.0, 0.4))
	_use = handle("Take the mop", Vector3(0.34, 1.3, 0.26), Vector3(-0.08, 0.75, -0.05), _take)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(0.62, 0.4)
	var shine := ShaderMaterial.new()
	shine.shader = preload("res://game/props/diner/grill_wet.gdshader")
	sheet.material = shine
	_wet = MultiMesh.new()
	_wet.transform_format = MultiMesh.TRANSFORM_3D
	_wet.use_custom_data = true
	_wet.mesh = sheet
	_wet.instance_count = MOST
	_wet.visible_instance_count = 0
	_wet.custom_aabb = AABB(Vector3(-20, -0.1, -20), Vector3(40, 0.3, 40))
	var spots := MultiMeshInstance3D.new()
	spots.multimesh = _wet
	spots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spots)
	set_process(false)


static func look() -> Node3D:
	var made := BowlingAssembly.new()
	made.cylinder(0.013, 1.25, Vector3(0, 0.72, 0), "#c9a062 r0.6", Vector3.ZERO, 10)
	made.rounded(Vector3(0.13, 0.03, 0.03), 0.01, Vector3(0, 0.11, 0), "#c4202b r0.4")
	for i: int in 22:
		var a := i * 2.4
		var out := 0.02 + 0.05 * sqrt(i / 22.0)
		made.tube([Vector3(cos(a) * out * 0.6, 0.11, sin(a) * 0.012), Vector3(cos(a) * out * 1.2, 0.05, sin(a) * out * 0.7), Vector3(cos(a) * out * 1.8, 0.0, sin(a) * out * 1.3)], 0.006, "#d9d2bf r1" if i % 3 else "#bdb49c r1", 4)
	var node := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = made.build()
	mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.add_child(mesh)
	return node


func _take(player: Player) -> void:
	var hands := Hands.of(player)
	if not _mop.visible:
		if hands.item != null and hands.item.id == &"diner_mop":
			hands.discard()
		_mop.show()
		_use.prompt = "Take the mop"
		_damp = 1.0
		return
	_mop.hide()
	_use.prompt = "Put the mop back"
	var held := Held.new(&"diner_mop", "Wet mop", Vector3(0.2, 1.3, 0.2))
	held.add_child(look())
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.5, 0, 0.12)), Vector3(0.2, -1.2, -0.75))
	held.verb = "Mop"
	held.on_use = _swab.bind(held)
	hands.take(held)
	sound("diner_grill_drip", Vector3(0, 0.3, 0), -10.0)


func _swab(player: Player, held: Held) -> void:
	if _damp <= 0.05:
		Captions.say(self, "It's dry. The bucket's by the sink.")
		return
	_damp -= 0.06
	sound("diner_grill_mop", to_local(player.global_position), -8.0, randf_range(0.9, 1.1))
	var home := held.pose
	var move := held.create_tween().set_trans(Tween.TRANS_SINE)
	held.pose = home.translated(Vector3(-0.22, 0, -0.08))
	move.tween_interval(0.3)
	move.tween_callback(func() -> void: held.pose = home.translated(Vector3(0.16, 0, 0)))
	move.tween_interval(0.25)
	move.tween_callback(func() -> void: held.pose = home)
	var ahead := Basis(Vector3.UP, player.yaw) * Vector3(0, 0, -0.95)
	var from := player.global_position + ahead
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.4, from + Vector3.DOWN * 0.5, 1))
	if hit.is_empty():
		return
	if _ages.size() >= MOST:
		_ages.pop_front()
		for i: int in _ages.size():
			_wet.set_instance_transform(i, _wet.get_instance_transform(i + 1))
	_ages.append(0.0)
	_wet.visible_instance_count = _ages.size()
	_wet.set_instance_transform(_ages.size() - 1, global_transform.affine_inverse() * Transform3D(Basis(Vector3.UP, player.yaw), (hit.position as Vector3) + Vector3.UP * (0.003 + 0.0002 * _ages.size())))
	set_process(true)


func _process(delta: float) -> void:
	for i: int in _ages.size():
		_ages[i] += delta
		_wet.set_instance_custom_data(i, Color(1.0 - clampf(_ages[i] / DRY_SECONDS, 0.0, 1.0), 0, 0, 0))
	if _ages.is_empty() or _ages[-1] > DRY_SECONDS:
		_ages.clear()
		_wet.visible_instance_count = 0
		set_process(false)
