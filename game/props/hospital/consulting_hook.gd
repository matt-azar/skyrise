extends HospitalConsultingProp
## Where the stethoscope hangs. If it is left somewhere, it finds its own way back
## while nobody is looking.

const HOOK := Vector3(0, 0.02, 0.05)
const PATIENCE := 40.0

var _hanging: MeshInstance3D
var _handle: Interactable
var _out: HospitalConsultingStethoscope
var _alone := 0.0


func _ready() -> void:
	_hanging = part(HospitalConsultingStethoscope.shape(true), HOOK)
	_hanging.visibility_range_end = 0.0
	var label := BowlingAssembly.new()
	label.text("PLEASE BORROW", 0.018, Vector3(0, 0.062, 0.0245), INK, "sign")
	part(label.build(), Vector3.ZERO)
	_handle = handle("Take the stethoscope", Vector3(0.3, 0.66, 0.12), Vector3(0.02, -0.18, 0.07), _use)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.timeout.connect(_check)
	add_child(timer)
	timer.start()
	FloorManager.when_complete(func() -> void:
		var held := Hands.carried(self) as HospitalConsultingStethoscope
		if held != null:
			_out = held
			_hanging.hide())


func _use(player: Player) -> void:
	sound("hospital_consulting_hook", HOOK, -8.0, randf_range(0.95, 1.05))
	if Hands.has(self, String(HospitalConsultingStethoscope.ID)):
		Hands.of(player).discard()
		_back()
	elif _hanging.visible:
		_hanging.hide()
		_out = HospitalConsultingStethoscope.new()
		Hands.of(player).take(_out)


func _back() -> void:
	_out = null
	_alone = 0.0
	_hanging.show()


func _check() -> void:
	var carried := Hands.has(self, String(HospitalConsultingStethoscope.ID))
	_handle.prompt = "Hang up the stethoscope" if carried else "Take the stethoscope"
	_handle.enabled = carried or _hanging.visible
	if _hanging.visible or carried:
		_alone = 0.0
		return
	if not is_instance_valid(_out):
		_back()
		return
	_alone += 0.5
	var hospital := Hospital.of(self)
	if _alone > PATIENCE and hospital != null and _out.is_inside_tree() and not hospital.is_watched(_out.global_position) and not hospital.is_watched(to_global(HOOK)):
		var lying := _out.get_parent()
		if lying is Hands.Dropped:
			lying.queue_free()
		_back()
