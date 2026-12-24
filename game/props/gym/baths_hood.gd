extends Prop
## A salon dryer over a chair. Sit under it and it comes on.

var _air: AudioStreamPlayer3D
var _hood: Node3D
var _light: MeshInstance3D
var _seat: Seat


func _ready() -> void:
	_hood = pivot(Vector3(0, 1.5, -0.16))
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.19, -0.16), Vector2(0.21, -0.1), Vector2(0.2, 0.04), Vector2(0.14, 0.15), Vector2(0.05, 0.19), Vector2(0, 0.195)], Vector3.ZERO, "#f2b632 r0.3", Vector3.ZERO, 32)
	made.lathe([Vector2(0, 0.18), Vector2(0.12, 0.14), Vector2(0.185, 0.03), Vector2(0.19, -0.1), Vector2(0.18, -0.16), Vector2(0.19, -0.16)], Vector3.ZERO, "#dfe4e2 r0.5", Vector3.ZERO, 32)
	made.lathe([Vector2(0.196, -0.165), Vector2(0.204, -0.15), Vector2(0.196, -0.14)], Vector3.ZERO, "chrome", Vector3.ZERO, 32)
	part(made.build(), Vector3.ZERO, _hood)
	_hood.rotation.x = -0.9
	_light = cylinder(0.012, 0.008, Vector3(0.0, 0.1, 0.18), "#7a2a18 r0.3", _hood)
	_light.rotation.x = 1.0
	_air = loop("loop_gym_baths_dryer", Vector3(0, 1.5, 0), -7.0, 11.0)
	_seat = get_node(^"Seat1") as Seat
	_seat.prompt = "Sit under the dryer"
	_seat.used.connect(func(_player: Player) -> void: _run())


func _run() -> void:
	create_tween().tween_property(_hood, "rotation:x", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.8, false).timeout
	_air.play()
	_light.material_override = Blocks.material("#ff5a2c g2")
	Captions.say(self, GymBaths.data().says.hood)
	while is_inside_tree() and _seat.sitter != null:
		await get_tree().create_timer(0.3, false).timeout
	if not is_inside_tree():
		return
	_air.stop()
	_light.material_override = null
	create_tween().tween_property(_hood, "rotation:x", -0.9, 0.7).set_trans(Tween.TRANS_SINE)
