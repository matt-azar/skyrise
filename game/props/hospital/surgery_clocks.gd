class_name HospitalSurgeryClocks
extends Prop
## Three dials for elapsed time, each with a lever that starts and stops it and a
## button that sets it back. The origin is on the wall at their middle.

const NAMES: Array[String] = ["OPERATION", "ANESTHESIA", "STERILIZER"]
const APART := 0.42

var elapsed: Array[float] = [0.0, 0.0, 0.0]
var going: Array[bool] = [false, false, true]

var _minute: Array[Node3D] = []
var _second: Array[Node3D] = []
var _levers: Array[Node3D] = []
var _prompts: Array[Interactable] = []
var _lights: Array[MeshInstance3D] = []


func _ready() -> void:
	var still := pivot(Vector3.ZERO)
	for i: int in 3:
		var x := (i - 1) * APART
		for j: int in 60:
			var angle := TAU * j / 60.0
			var long := 0.018 if j % 5 == 0 else 0.007
			HospitalSurgery.add(still, Blocks.box_mesh(Vector3(0.0045 if j % 5 == 0 else 0.0018, long, 0.001), HospitalSurgery.RUBBER), Vector3(x + sin(angle) * (0.147 - long / 2), cos(angle) * (0.147 - long / 2) + 0.06, 0.0505), Vector3(0, 0, -angle))
		for j: int in 4:
			words(str((j + 1) * 15 if j < 3 else 60), 0.03, Vector3(x + sin(TAU * (j + 1) / 4.0) * 0.105, 0.06 + cos(TAU * (j + 1) / 4.0) * 0.105, 0.052), HospitalSurgery.INK, "sign")
		words(NAMES[i], 0.03, Vector3(x, -0.165, 0.044), Color("17307f"), "sign")
		var minute := pivot(Vector3(x, 0.06, 0.054))
		HospitalSurgery.cut(minute, [Vector2(-0.006, -0.02), Vector2(0.006, -0.02), Vector2(0.002, 0.095), Vector2(-0.002, 0.095)], 0.0015, HospitalSurgery.RUBBER)
		_minute.append(minute)
		var second := pivot(Vector3(x, 0.06, 0.058))
		HospitalSurgery.cut(second, [Vector2(-0.003, -0.035), Vector2(0.003, -0.035), Vector2(0.0008, 0.135), Vector2(-0.0008, 0.135)], 0.0012, HospitalSurgery.COBALT)
		HospitalSurgery.add(second, Blocks.cylinder_mesh(Vector3(0.014, 0.008, 0.014), HospitalSurgery.COBALT), Vector3.ZERO, Vector3(PI / 2, 0, 0))
		_second.append(second)
		var lever := pivot(Vector3(x - 0.07, -0.25, 0.045))
		HospitalSurgery.bar(lever, [Vector3.ZERO, Vector3(0, 0, 0.03), Vector3(0, 0.035, 0.05)], 0.006, HospitalSurgery.STEEL)
		ball(0.012, Vector3(0, 0.04, 0.053), HospitalSurgery.COBALT, lever)
		_levers.append(lever)
		HospitalSurgery.add(still, Blocks.cylinder_mesh(Vector3(0.036, 0.022, 0.036), HospitalSurgery.BRASS), Vector3(x + 0.07, -0.25, 0.05), Vector3(PI / 2, 0, 0))
		HospitalSurgery.add(still, Blocks.cylinder_mesh(Vector3(0.024, 0.034, 0.024), HospitalSurgery.ENAMEL), Vector3(x + 0.07, -0.25, 0.052), Vector3(PI / 2, 0, 0))
		_lights.append(part(null, Vector3(x, -0.25, 0.046)))
		_prompts.append(handle("", Vector3(0.12, 0.12, 0.1), Vector3(x - 0.07, -0.24, 0.07), func(_player: Player) -> void: toggle(i)))
		handle("Set %s back" % NAMES[i].to_lower(), Vector3(0.11, 0.12, 0.1), Vector3(x + 0.07, -0.24, 0.07), func(_player: Player) -> void:
			elapsed[i] = 0.0
			sound("hospital_surgery_lever", Vector3(x, 0, 0), -10.0, 1.4)
			_show())
	HospitalSurgery.weld(still)
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(_step)
	add_child(timer)
	timer.start()
	HospitalSurgery.small_print(self)
	remember()
	_show()


func capture() -> Variant:
	return {"elapsed": elapsed.duplicate(), "going": going.duplicate()}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	var times: Array = saved.get("elapsed", [])
	var runs: Array = saved.get("going", [])
	for i: int in 3:
		elapsed[i] = float(times[i]) if i < times.size() else 0.0
		going[i] = bool(runs[i]) if i < runs.size() else i == 2
	_show()


func is_running(i: int) -> bool:
	return going[i]


func toggle(i: int) -> void:
	going[i] = not going[i]
	sound("hospital_surgery_lever", Vector3((i - 1) * APART, -0.2, 0), -10.0)
	_show()


## Moves a dial on by some seconds.
func pass_time(i: int, seconds: float) -> void:
	elapsed[i] += seconds
	_show()


func _step() -> void:
	var near := HospitalSurgery.distance(self) < 7.0
	for i: int in 3:
		if going[i]:
			elapsed[i] = fmod(elapsed[i] + 1.0, 3600.0)
	if near and going.has(true):
		sound("office80_ratchet_tick", Vector3.ZERO, -30.0)
	_show()


func _show() -> void:
	for i: int in 3:
		_minute[i].rotation.z = -TAU * elapsed[i] / 3600.0
		_second[i].rotation.z = -TAU * fmod(elapsed[i], 60.0) / 60.0
		_levers[i].rotation.x = 0.0 if going[i] else 1.0
		_prompts[i].prompt = ("Stop %s" if going[i] else "Start %s") % NAMES[i].to_lower()
		_lights[i].mesh = Shapes.sphere(Vector3(0.022, 0.022, 0.014), Blocks.material("#ffd98a r0.3 g2" if going[i] else "#6a604c r0.3"), 14)
