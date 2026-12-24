extends Prop
## Dr. Hale's desk: a tin of peppermints, a tuning fork, a metronome, and a drawer
## of things taken from choristers.

const TOP := 0.796
const TEMPOS: Array[int] = [0, 60, 84, 112]
const MINTS := 9

var mints := MINTS
var tempo := 0 ## Which of TEMPOS.
var is_open := false

var _lid: Node3D
var _sweets: MultiMeshInstance3D
var _arm: Node3D
var _time := 0.0
var _side := 1.0
var _fork: Node3D
var _drawer: Node3D
var _pull: Interactable
var _sorry := 0


func _ready() -> void:
	remember()
	# The tin
	var tin := Vector3(0.5, TOP, 0.12)
	part(Ironwork.join([[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.057, 0.003), Vector2(0.057, 0.028), Vector2(0.054, 0.028), Vector2(0.054, 0.005), Vector2(0, 0.005)]), Blocks.material("#1f3f94 r0.35 m0.5")), Vector3.ZERO]]), tin)
	_lid = pivot(tin + Vector3(0.085, 0.004, 0.02))
	_lid.rotation.z = 0.55
	part(Ironwork.join([[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.059, 0), Vector2(0.059, 0.009), Vector2(0.056, 0.011), Vector2(0, 0.011)]), Blocks.material("#1f3f94 r0.35 m0.5")), Vector3.ZERO],
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.036, 0.0015), Vector2(0, 0.0015)]), Blocks.material("#e8dcbd r0.55")), Vector3(0, 0.0105, 0)]]), Vector3.ZERO, _lid)
	_sweets = MultiMeshInstance3D.new()
	_sweets.multimesh = MultiMesh.new()
	_sweets.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_sweets.multimesh.mesh = Shapes.sphere(Vector3(0.02, 0.012, 0.02), Blocks.material("#f3f0e6 r0.4"), 10)
	_sweets.multimesh.instance_count = MINTS
	for i: int in MINTS:
		var angle := i * 2.4
		_sweets.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cos(angle), 0, sin(angle)) * sqrt(i) * 0.0145 + Vector3(0, 0.011 + (i % 3) * 0.004, 0)))
	_sweets.position = tin
	_sweets.visibility_range_end = SMALL_REACH
	add_child(_sweets)
	handle("Take a peppermint", Vector3(0.18, 0.09, 0.15), tin + Vector3(0.02, 0.03, 0), func(_player: Player) -> void: _take())
	# The tuning fork, on its box
	_fork = pivot(Vector3(0.16, TOP, 0.2))
	var steel := "#b9bdc2 r0.2 m0.95"
	part(Ironwork.join([
		[Ironwork.box(Vector3(0.09, 0.045, 0.17), 0.004, "cathedral_oak_loose"), Vector3(0, 0.0225, 0)], [Ironwork.rod(Vector3(0, 0.045, 0), Vector3(0, 0.1, 0), 0.0045, steel), Vector3.ZERO],
		[Shapes.tube(PackedVector3Array([Vector3(-0.012, 0.24, 0), Vector3(-0.012, 0.115, 0), Vector3(-0.007, 0.103, 0), Vector3(0.007, 0.103, 0), Vector3(0.012, 0.115, 0), Vector3(0.012, 0.24, 0)]), 0.0042, Blocks.material(steel), 6), Vector3.ZERO],
	]), Vector3.ZERO, _fork)
	handle("Strike the tuning fork", Vector3(0.12, 0.26, 0.18), _fork.position + Vector3(0, 0.13, 0), func(_player: Player) -> void:
		sound("cathedral_school_fork", _fork.position, -6.0)
		Captions.say(self, "A. It has always been A.", 2.5)
		var tween := create_tween()
		for i: int in 8:
			tween.tween_property(_fork, "rotation:z", 0.012 * (1.0 if i % 2 == 0 else -1.0) * (1.0 - i / 8.0), 0.03)
		tween.tween_property(_fork, "rotation:z", 0.0, 0.03))
	# The metronome
	var at := Vector3(-0.02, TOP, 0.05)
	var case := PackedVector2Array([Vector2(-0.06, 0), Vector2(0.06, 0), Vector2(0.03, 0.2), Vector2(0, 0.225), Vector2(-0.03, 0.2)])
	part(Ironwork.join([[Shapes.prism(case, 0.085, Blocks.material("cathedral_oak_loose")), Vector3.ZERO], [Shapes.prism(PackedVector2Array([Vector2(-0.032, 0.05), Vector2(0.032, 0.05), Vector2(0.018, 0.19), Vector2(-0.018, 0.19)]), 0.002, Blocks.material("#1c1714 r0.6")), Vector3(0, 0, 0.0435)],
		[Ironwork.box(Vector3(0.14, 0.012, 0.105), 0.003, "#2a1c13 r0.5"), Vector3(0, 0.006, 0)]]), at)
	_arm = pivot(at + Vector3(0, 0.05, 0.052))
	part(Ironwork.join([[Ironwork.rod(Vector3.ZERO, Vector3(0, 0.17, 0), 0.0018, steel, 6), Vector3.ZERO], [Shapes.prism(PackedVector2Array([Vector2(-0.009, 0), Vector2(0.009, 0), Vector2(0.013, 0.02), Vector2(-0.013, 0.02)]), 0.006, Blocks.material("#a8843f r0.32 m0.9")), Vector3(0, 0.1, 0)]]), Vector3.ZERO, _arm)
	handle("Set the metronome", Vector3(0.15, 0.24, 0.12), at + Vector3(0, 0.12, 0), func(_player: Player) -> void:
		_beat((tempo + 1) % TEMPOS.size())
		Captions.say(self, "It stops, a little after you ask it to." if tempo == 0 else "%d to the minute." % TEMPOS[tempo], 2.5))
	# The drawer of taken things
	_drawer = pivot(Vector3(0, 0.7, 0.0))
	part(Ironwork.join([[Blocks.box_mesh(Vector3(0.54, 0.075, 0.016), "#4a3322 r0.6"), Vector3(0, 0, -0.312)], [Blocks.box_mesh(Vector3(0.5, 0.008, 0.36), "#7a5a3a r0.8"), Vector3(0, -0.03, -0.13)], [Shapes.sphere(Vector3.ONE * 0.026, Blocks.material("#a8843f r0.32 m0.9"), 8), Vector3(0, 0, -0.33)],
		[Shapes.sphere(Vector3(0.04, 0.034, 0.055), Blocks.material("#4d7a3d r0.6"), 10), Vector3(-0.17, -0.01, -0.2)], [Shapes.sphere(Vector3(0.03, 0.03, 0.03), Blocks.material("#b03a2a r0.3"), 10), Vector3(-0.09, -0.012, -0.23)], [Shapes.sphere(Vector3(0.024, 0.024, 0.024), Blocks.material("#2f6fb0 r0.15"), 10), Vector3(-0.05, -0.014, -0.17)],
		[Shapes.lathe(PackedVector2Array([Vector2(0.002, 0), Vector2(0.02, 0.022), Vector2(0.022, 0.03), Vector2(0.004, 0.04), Vector2(0.004, 0.05), Vector2(0, 0.052)]), Blocks.material("#c79a45 r0.4"), 12), Transform3D(Basis(Vector3.BACK, 1.3), Vector3(0.03, -0.004, -0.2))]]), Vector3.ZERO, _drawer)
	for i: int in 3:
		part(CathedralSchoolDart.shape(), Vector3(0.15, 0.012 + i * 0.012, -0.17 - i * 0.02), _drawer).rotation.y = 0.5 + i * 0.4
	_pull = handle("Open the drawer", Vector3(0.54, 0.09, 0.06), Vector3(0, 0, -0.32), func(_player: Player) -> void: _open(not is_open), _drawer)
	var dart := handle("Take a paper dart", Vector3(0.2, 0.08, 0.2), Vector3(0.15, 0.03, -0.18), func(player: Player) -> void:
		Hands.of(player).take(CathedralSchoolDart.make()), _drawer)
	dart.enabled = false
	dart.collision_layer = 0
	_pull.set_meta(&"dart", dart)
	set_process(false)
	_count()


func _take() -> void:
	if mints == 0:
		Captions.say(self, "The tin is empty. It smells as if it weren't.")
		return
	mints -= 1
	sound("cathedral_school_wrapper", _sweets.position, -10.0)
	Captions.say(self, (CathedralSchoolKit.words().mints as Array)[MINTS - 1 - mints], 3.5)
	_count()


func _count() -> void:
	_sweets.multimesh.visible_instance_count = mints


func _beat(now: int) -> void:
	tempo = now
	_time = 0.0
	set_process(true)


func _process(delta: float) -> void:
	if tempo == 0:
		_arm.rotation.z = move_toward(_arm.rotation.z, 0.0, delta * 0.8)
		if _arm.rotation.z == 0.0:
			set_process(false)
		return
	_time += delta * TEMPOS[tempo] / 60.0
	_arm.rotation.z = sin(_time * PI) * 0.42
	var side := signf(cos(_time * PI))
	if side != _side:
		_side = side
		sound("cathedral_school_tick", _arm.position, -10.0, 1.0 + 0.06 * side)


func _open(now: bool, instant := false) -> void:
	is_open = now
	_pull.prompt = "Close the drawer" if now else "Open the drawer"
	var dart := _pull.get_meta(&"dart") as Interactable
	dart.enabled = now
	dart.collision_layer = Interactable.LAYER if now else 0
	var to := -0.24 if now else 0.0
	if instant:
		_drawer.position.z = to
		return
	sound("cathedral_school_drawer", _drawer.position, -8.0)
	create_tween().tween_property(_drawer, "position:z", to, 0.35).set_trans(Tween.TRANS_SINE)
	if now:
		var said: Array = CathedralSchoolKit.words().taken
		Captions.say(self, said[_sorry % said.size()])
		_sorry += 1


func capture() -> Dictionary:
	return {"mints": mints, "tempo": tempo, "open": is_open}


func restore(state: Dictionary) -> void:
	mints = clampi(int(state.get("mints", MINTS)), 0, MINTS)
	_count()
	_open(bool(state.get("open", false)), true)
	_beat(clampi(int(state.get("tempo", 0)), 0, TEMPOS.size() - 1))
