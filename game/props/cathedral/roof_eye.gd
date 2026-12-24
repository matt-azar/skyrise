class_name CathedralRoofEye
extends Prop
## A hole through the vault's crown, under a lid. The view hangs just below the stone, 13 m over
## the nave's floor, and blue petals can be let fall through it.

const UNDER := Vector3(0.45, -1.35, 0)
const DOWN := Vector3(0.02, -1.0, 0.0)

var is_open := false

var _lid: Node3D
var _petals: CPUParticles3D
var _station: PropStation
var _draft: AudioStreamPlayer3D
var _left := 5


func _ready() -> void:
	_lid = pivot(Vector3(0, 0.03, -0.24))
	var board := BowlingAssembly.new()
	board.box(Vector3(0.5, 0.03, 0.48), Vector3(0, 0, 0.24), CathedralRoof.OAK)
	for x: float in [-0.17, 0.17]:
		board.box(Vector3(0.05, 0.012, 0.44), Vector3(x, 0.02, 0.23), CathedralRoof.IRON)
	board.tube([Vector3(-0.04, 0.018, 0.4), Vector3(-0.03, 0.04, 0.4), Vector3(0.03, 0.04, 0.4), Vector3(0.04, 0.018, 0.4)], 0.006, CathedralRoof.IRON, 6)
	part(board.build(), Vector3.ZERO, _lid)
	_petals = CPUParticles3D.new()
	var petal := QuadMesh.new()
	petal.size = Vector2(0.035, 0.05)
	var look := StandardMaterial3D.new()
	look.albedo_color = Color("5f78d8")
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	petal.material = look
	_petals.mesh = petal
	_petals.position = UNDER + Vector3(-0.3, -0.25, 0)
	_petals.amount = 60
	_petals.lifetime = 11.0
	_petals.one_shot = true
	_petals.explosiveness = 0.8
	_petals.emitting = false
	_petals.direction = Vector3.DOWN
	_petals.spread = 60.0
	_petals.initial_velocity_min = 0.1
	_petals.initial_velocity_max = 0.5
	_petals.gravity = Vector3(0, -0.22, 0)
	_petals.angular_velocity_min = -180.0
	_petals.angular_velocity_max = 180.0
	_petals.angle_max = 360.0
	_petals.damping_min = 0.05
	_petals.visibility_aabb = AABB(Vector3(-6, -16, -6), Vector3(12, 17, 12))
	_petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_petals)
	_draft = loop("loop_cathedral_roof_draft", Vector3.ZERO, -12.0, 8.0)
	_station = station("Lift the lid and look down", "[Space]  Let some petals fall      [Esc]  Close the lid", Vector3(0.56, 0.12, 0.54), Vector3(0, 0.05, 0), UNDER, UNDER + DOWN)
	_station.field_of_view = 74.0
	_station.began.connect(func() -> void: _open(true))
	_station.finished.connect(func() -> void: _open(false))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			drop())


func _open(now: bool) -> void:
	is_open = now
	sound("cathedral_roof_lid", Vector3.ZERO, -8.0, 1.0 if now else 0.85)
	create_tween().tween_property(_lid, "rotation:x", -1.75 if now else 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	if now:
		_draft.play()
	else:
		_draft.stop()


func drop() -> void:
	if _petals.emitting:
		return
	_petals.restart()
	sound("cathedral_roof_petals", UNDER, -14.0)
	_left -= 1
	if _left == 4:
		Captions.say(self, "They take their time. Somebody will wonder, tomorrow, about the petals.", 4.0)
