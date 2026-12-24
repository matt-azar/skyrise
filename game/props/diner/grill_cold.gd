extends Prop
## What moves in the cold room: the heavy latch, the bulbs, the milk cans, breath, and frost on
## the back wall that keeps a chart of the sky. The origin is the middle of its floor.

const ROOM := Vector2(1.47, 2.9) ## Half its size.
const CANS: Array[Vector3] = [Vector3(1.05, 0, 1.15), Vector3(0.66, 0, 1.3), Vector3(1.1, 0, 1.58)]

var lit := true

var _bulbs: MeshInstance3D
var _use: Interactable
var _frost: ShaderMaterial
var _hum: AudioStreamPlayer3D
var _breath: MultiMesh
var _door: Door
var _was_open := false
var _wait := 1.0
var _crossing := 0


func _ready() -> void:
	remember()
	var glow := BowlingAssembly.new()
	for z: float in [-1.3, 1.1]:
		glow.ball(Vector3(0.06, 0.08, 0.06), Vector3(0.1, 2.08, z), "#ffe9c0 r1 g3")
	_bulbs = part(glow.build(), Vector3.ZERO)
	_bulbs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tube([Vector3(0.1, 2.0, -1.3), Vector3(0.12, 1.72, -1.3)], 0.002, "#d8d4c8 r0.6")
	_use = handle("", Vector3(0.14, 0.4, 0.14), Vector3(0.12, 1.8, -1.3), func(_player: Player) -> void:
		lit = not lit
		sound("diner_grill_switch", Vector3(0.1, 1.9, -1.3), -10.0, 1.3)
		_show())
	for i: int in CANS.size():
		_add_lid(i)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(3.4, 2.0)
	_frost = ShaderMaterial.new()
	_frost.shader = preload("res://game/props/diner/grill_frost.gdshader")
	sheet.material = _frost
	var frost := part(sheet, Vector3(ROOM.x - 0.03, 1.4, -0.2))
	frost.rotation.y = -PI / 2.0
	frost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	handle("Look at the frost", Vector3(0.06, 1.2, 2.2), Vector3(ROOM.x - 0.05, 1.45, -0.5), func(_player: Player) -> void:
		Captions.say(self, ["Frost. It has got the Dipper right.", "That one with the tail wasn't there before.", "Cold, and quite sure of itself."][_crossing % 3]))
	_hum = loop("loop_diner_grill_cold", Vector3(0, 2.3, -2.2), -16.0, 9.0)
	var puff := QuadMesh.new()
	puff.size = Vector2(0.26, 0.2)
	puff.center_offset = Vector3(0, 0.05, 0)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/diner/grill_smoke.gdshader")
	puff.material = paint
	_breath = MultiMesh.new()
	_breath.transform_format = MultiMesh.TRANSFORM_3D
	_breath.use_custom_data = true
	_breath.mesh = puff
	_breath.instance_count = 1
	_breath.custom_aabb = AABB(Vector3(-2, 0, -3), Vector3(4, 3, 6))
	_puff(0.0)
	var clouds := MultiMeshInstance3D.new()
	clouds.multimesh = _breath
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(clouds)
	var timer := Timer.new()
	timer.wait_time = 0.2
	timer.autostart = true
	timer.timeout.connect(_look_round)
	add_child(timer)
	FloorManager.when_complete(_find_door)
	_move_star()
	_show()


func _find_door() -> void:
	if not is_inside_tree():
		return
	for node: Node in get_parent().get_parent().find_children("*", "Door", true, false):
		if (node as Door).global_position.distance_to(to_global(Vector3(-ROOM.x, 0, 0))) < 0.5:
			_door = node as Door


func _add_lid(i: int) -> void:
	var lid := pivot(CANS[i] + Vector3(0, 0.62, 0))
	const TIN := "#aab0b2 r0.42 m0.75"
	lathe([Vector2(0, 0), Vector2(0.105, 0.0), Vector2(0.11, 0.012), Vector2(0.1, 0.02), Vector2(0.07, 0.035), Vector2(0, 0.045)], Vector3.ZERO, TIN, lid)
	tube([Vector3(-0.045, 0.035, 0), Vector3(-0.04, 0.075, 0), Vector3(0.04, 0.075, 0), Vector3(0.045, 0.035, 0)], 0.005, TIN, lid)
	var use := handle("Lift the lid", Vector3(0.28, 0.34, 0.28), CANS[i] + Vector3(0, 0.6, 0), Callable(self, &"_nothing"))
	var is_open := [false]
	use.used.connect(func(_player: Player) -> void:
		is_open[0] = not is_open[0]
		use.prompt = "Put the lid back" if is_open[0] else "Lift the lid"
		sound("diner_grill_can", CANS[i] + Vector3(0, 0.6, 0), -8.0, 1.0 + 0.06 * i)
		var move := create_tween().set_trans(Tween.TRANS_SINE)
		move.tween_property(lid, "transform", Transform3D(Basis(Vector3.BACK, 1.25), CANS[i] + Vector3(-0.17, 0.5, 0.0)) if is_open[0] else Transform3D(Basis.IDENTITY, CANS[i] + Vector3(0, 0.62, 0)), 0.35)
		if is_open[0]:
			Captions.say(self, ["Milk, to the brim.", "Cream. It's holding a very good reflection of the bulb.", "Buttermilk, by the look and the smell."][i]))


func _nothing(_player: Player) -> void:
	pass


func _show() -> void:
	_bulbs.visible = lit
	_use.prompt = "Pull the light string"


func _move_star() -> void:
	_crossing += 1
	_frost.set_shader_parameter(&"traveler", Vector2(fposmod(_crossing * 0.37, 0.8) + 0.12, 0.2 + fposmod(_crossing * 0.618, 0.62)))


func _look_round() -> void:
	if _door != null and _door.is_open != _was_open:
		_was_open = _door.is_open
		sound("diner_grill_latch" if _was_open else "diner_grill_shut", Vector3(-ROOM.x, 1.0, 0), -1.0)
	var camera := get_viewport().get_camera_3d()
	var here := to_local(camera.global_position) if camera != null else Vector3(99, 0, 0)
	var inside := absf(here.x) < ROOM.x and absf(here.z) < ROOM.y
	var near := here.length() < 8.0
	if near != _hum.playing:
		if near:
			_hum.play()
		else:
			_hum.stop()
	_wait -= 0.2
	if _wait > 0.0:
		return
	_wait = 3.6
	if inside:
		var ahead := to_local(camera.global_transform * Vector3(0, -0.14, -0.42))
		_breath.set_instance_transform(0, Transform3D(Basis.IDENTITY, ahead))
		var sigh := create_tween()
		sigh.tween_method(_puff, 0.0, 0.32, 0.4)
		sigh.tween_method(_puff, 0.32, 0.0, 1.3)
	else:
		var diner := Diner.of(self)
		if near and (diner == null or not diner.is_watched(to_global(Vector3(ROOM.x - 0.2, 1.4, -0.2)))):
			_move_star()


func _puff(strength: float) -> void:
	_breath.set_instance_custom_data(0, Color(strength, 0, 0, 0))


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = bool(state)
	_show()
