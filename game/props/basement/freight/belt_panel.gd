extends Prop
## The conveyor's switch box: one switch to run it and three levers for the arms.
## It hangs on a post or a wall, facing +Z.

var _levers: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	var m := FreightMesh.new()
	m.look(0.2, 0.5).box(Vector3(1.24, 0.62, 0.14), Vector3(0, -0.31, 0), "#5f6d5c").box(Vector3(1.18, 0.56, 0.01), Vector3(0, -0.28, 0.072), "#c9c3a6")
	for i: int in 4:
		m.look(0.4, 0.5).box(Vector3(0.05, 0.2, 0.012), Vector3(-0.44 + i * 0.29, -0.16, 0.076), "#1e1c1b")
	part(m.mesh(), Vector3.ZERO)
	words("PARCEL CONVEYOR", 0.05, Vector3(0, 0.225, 0.079), Color("7a2a22"), "bold")
	for i: int in 4:
		var x := -0.44 + i * 0.29
		var lever := pivot(Vector3(x, -0.06, 0.07))
		cylinder(0.011, 0.13, Vector3(0, 0, 0.065), "#a9abad r0.3 m0.8", lever).rotation.x = PI / 2.0
		ball(0.028, Vector3(0, 0, 0.14), "#8f2f22 r0.3" if i == 0 else "#1e1c1b r0.3", lever)
		_levers.append(lever)
		_lamps.append(cylinder(0.02, 0.016, Vector3(x, 0.115, 0.08), "#3a4a34 r0.3"))
		_lamps[i].rotation.x = PI / 2.0
		words(["RUN", "LOST AND\nFOUND", "WARE-\nHOUSE", "NO SUCH\nFLOOR"][i], 0.026, Vector3(x, -0.235, 0.079), Color("25211c"), "sign")
		_handles.append(handle("", Vector3(0.24, 0.44, 0.24), Vector3(x, -0.02, 0.1), _throw.bind(i)))
	Basement.of(self).power_changed.connect(func(_on: bool) -> void: _show())
	FloorManager.when_complete(_show)


func _belts() -> FreightBelts:
	return get_tree().get_first_node_in_group(&"freight_belts") as FreightBelts


func _throw(_player: Player, i: int) -> void:
	var belts := _belts()
	if i == 0:
		belts.set_running(not belts.running)
	else:
		belts.set_arm(i - 1, not belts.arms[i - 1])
	sound("freight_lever", Vector3(0, 0, 0.1), -6.0)
	_show()


func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 30 == 0: # Restored state, or a switch thrown elsewhere.
		_show()


func _show() -> void:
	var belts := _belts()
	if belts == null:
		return
	for i: int in 4:
		var on := belts.running if i == 0 else belts.arms[i - 1]
		_levers[i].rotation.x = -0.7 if on else 0.7
		_lamps[i].material_override = Blocks.material("#8dff8a r0.3 g2") if on and Basement.of(self).power() else null
		_handles[i].prompt = ("Stop the belts" if on else "Start the belts") if i == 0 \
				else ("Close the arm: " if on else "Open the arm: ") + belts.branch_name(i - 1)
