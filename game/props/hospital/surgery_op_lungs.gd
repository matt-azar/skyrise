class_name HospitalSurgeryOpLungs
extends HospitalSurgeryOp
## The lungs: two leather bellows to fill and empty in time with the anesthetist's
## little lamp, which rises and falls ever more slowly.

const NEEDED := 5

var breath := 0.0
var good := 0

var _leaves: Array[Array] = []
var _bead: MeshInstance3D
var _own: Node3D
var _lights: Array[MeshInstance3D] = []
var _clock := 0.0
var _miss := 0.0
var _count := 0
var _was_rising := false


func build(done: bool) -> void:
	var still := Node3D.new()
	add_child(still)
	HospitalSurgery.bar(still, [Vector3(-0.012, 0.075, 0.03), Vector3(-0.012, 0.05, 0.03), Vector3(-0.022, 0.035, 0.026)], 0.0045, HospitalSurgery.BRASS, 10)
	HospitalSurgery.bar(still, [Vector3(-0.012, 0.05, 0.03), Vector3(-0.002, 0.035, 0.026)], 0.0045, HospitalSurgery.BRASS, 10)
	HospitalSurgery.add(still, Blocks.rounded_mesh(Vector3(0.024, 0.142, 0.004), 0.0018, "#ece4cc r0.5"), Vector3(0.06, 0, 0.006))
	for i: int in 9:
		HospitalSurgery.add(still, Blocks.box_mesh(Vector3(0.012 if i % 4 == 0 else 0.007, 0.0008, 0.0008), HospitalSurgery.RUBBER), Vector3(0.056, -0.056 + i * 0.014, 0.0085))
	HospitalSurgery.weld(still)
	for side: int in 2:
		var ribs: Array[Node3D] = []
		for i: int in 8:
			var rib := Node3D.new()
			add_child(rib)
			HospitalSurgery.add(rib, Shapes.sphere(Vector3(0.043 - absf(i - 3.0) * 0.0022, 0.011, 0.046), Blocks.material("#7a3b22 r0.6" if i % 2 == 0 else "#8d4a2a r0.55"), 20))
			ribs.append(rib)
		for end: float in [0.0, 1.0]: # Wooden boards above and below
			var board := Node3D.new()
			add_child(board)
			HospitalSurgery.add(board, Blocks.rounded_mesh(Vector3(0.044, 0.006, 0.044), 0.002, HospitalSurgery.WOOD))
			HospitalSurgery.add(board, Blocks.cylinder_mesh(Vector3(0.008, 0.007, 0.008), HospitalSurgery.BRASS), Vector3(0, 0, 0.022), Vector3(PI / 2, 0, 0))
			ribs.append(board)
		_leaves.append(ribs)
	_bead = HospitalSurgery.add(self, Shapes.sphere(Vector3.ONE * 0.0105, Blocks.material("#ffd98a r0.3 g2.4"), 14), Vector3(0.064, 0, 0.012))
	_own = Node3D.new()
	add_child(_own)
	HospitalSurgery.cut(_own, [Vector2(-0.008, 0.0035), Vector2(0.0, 0.0), Vector2(-0.008, -0.0035)], 0.002, HospitalSurgery.COBALT)
	for i: int in NEEDED:
		_lights.append(HospitalSurgery.add(self, Shapes.sphere(Vector3.ONE * 0.0052, Blocks.material("#5a5140 r0.3"), 12), Vector3(-0.062 + i * 0.0105, 0.069, 0.012)))
	good = NEEDED if done else 0
	_show()


func start() -> void:
	super()
	good = 0
	breath = 0.0
	_clock = 0.0
	_miss = 0.0
	_count = 0
	_show()


func press() -> void:
	holding = true
	note("hospital_surgery_breath_in", -10.0, 0.9)


func let_go() -> void:
	if holding:
		note("hospital_surgery_breath_out", -10.0, 0.9)
	holding = false


func tick(delta: float) -> void:
	_clock += delta / (3.4 + minf(good, 4) * 0.45)
	breath = lerpf(breath, 1.0 if holding else 0.0, 1.0 - exp(-1.9 * delta))
	var off := absf(wanted() - breath)
	_miss = lerpf(_miss, off, 1.0 - exp(-1.1 * delta))
	var rising := fmod(_clock, 1.0) < 0.5
	if _was_rising and not rising:
		note("hospital_surgery_pip", -22.0, 0.75)
	elif rising and not _was_rising:
		note("hospital_surgery_pip", -20.0)
		_count += 1
		if _count > 1:
			_judge()
	_was_rising = rising
	_show()


func solve() -> void:
	good = NEEDED
	_show()
	_finish()


func words_when_done() -> String:
	return "His breathing is regular."


## How full the anesthetist's lamp says he should be.
func wanted() -> float:
	return 0.5 - cos(_clock * TAU) * 0.42


func _judge() -> void:
	if _miss < 0.3:
		good += 1
		said.emit("%d of %d breaths in time." % [good, NEEDED])
	else:
		touches += 1
		note("hospital_surgery_cough", -10.0)
		said.emit("Hold as the lamp rises, and let go as it falls.")
	if good >= NEEDED:
		_show()
		_finish()


func _show() -> void:
	for side: int in _leaves.size():
		var tall := lerpf(0.03, 0.1, breath)
		var ribs: Array = _leaves[side]
		var x := -0.047 + side * 0.048
		for i: int in 8:
			(ribs[i] as Node3D).position = Vector3(x, 0.03 - tall * (i + 0.5) / 8.0, 0.02)
			(ribs[i] as Node3D).scale = Vector3(lerpf(1.06, 0.98, breath), lerpf(0.55, 1.35, breath), 1)
		(ribs[8] as Node3D).position = Vector3(x, 0.033, 0.021)
		(ribs[9] as Node3D).position = Vector3(x, 0.027 - tall, 0.021)
	_bead.position.y = lerpf(-0.056, 0.056, wanted())
	_own.position = Vector3(0.054, lerpf(-0.056, 0.056, breath), 0.011)
	for i: int in NEEDED:
		_lights[i].mesh = Shapes.sphere(Vector3.ONE * 0.0052, Blocks.material("#ffd98a r0.3 g2" if i < good else "#5a5140 r0.3"), 12)
