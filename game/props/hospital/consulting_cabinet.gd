extends HospitalConsultingProp
## The instrument cabinet: two glass doors, and three drawers that hold less medicine
## than they should.

var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _open := [false, false]


func _ready() -> void:
	remember()
	for side: int in 2:
		var out := -1.0 if side == 0 else 1.0
		var hinge := pivot(Vector3(out * 0.455, 1.33, 0.172))
		var made := BowlingAssembly.new()
		for y: float in [-0.46, 0.46]:
			made.rounded(Vector3(0.45, 0.045, 0.02), 0.005, Vector3(-out * 0.226, y, 0), ENAMEL)
		for x: float in [0.0225, 0.43]:
			made.rounded(Vector3(0.045, 0.94, 0.02), 0.005, Vector3(-out * x, 0, 0), ENAMEL)
		made.box(Vector3(0.38, 0.89, 0.004), Vector3(-out * 0.226, 0, 0), "glass")
		made.rounded(Vector3(0.012, 0.09, 0.024), 0.005, Vector3(-out * 0.43, 0, 0.02), STEEL)
		part(made.build(), Vector3.ZERO, hinge)
		_doors.append(hinge)
		_handles.append(handle("Open the cabinet", Vector3(0.44, 0.94, 0.05), Vector3(-out * 0.226, 0, 0.01), func(_player: Player) -> void: _swing(side, not _open[side]), hinge))
	var told: Array[String] = ["Bandages, rolled by somebody who minds.", "Tongue depressors. About forty are missing.", "A ukulele. Labeled: for the ears."]
	for i: int in 3:
		drawer(Vector3(0.84, 0.22, 0.28), Vector3(0, 0.69 - i * 0.25, 0.185), ENAMEL, told[i], [_bandages, _depressors, _ukulele][i])
	Hospital.listen_to(self, "loop_hospital_consulting_heard_metal", "Instruments, all in tune with each other.")


func _bandages(tray: Node3D) -> void:
	var made := BowlingAssembly.new()
	for i: int in 14:
		made.cylinder(0.032, 0.07, Vector3(-0.33 + (i % 7) * 0.11, 0.036, 0.04 + (i / 7) * 0.075), "#ece4d2 r0.95", Vector3.ZERO, 16)
		made.cylinder(0.008, 0.072, Vector3(-0.33 + (i % 7) * 0.11, 0.036, 0.04 + (i / 7) * 0.075), "#b9ab88 r0.95", Vector3.ZERO, 8)
	part(made.build(), Vector3.ZERO, tray)


func _depressors(tray: Node3D) -> void:
	var made := BowlingAssembly.new()
	for i: int in 26:
		made.rounded(Vector3(0.14, 0.0025, 0.018), 0.001, Vector3(-0.2 + (i % 3) * 0.16 + (i % 2) * 0.02, 0.006 + (i / 3) * 0.0028, 0.05 + ((i * 5) % 7) * 0.012), "#d9b98a r0.8", Vector3(0, (i * 13) % 50 - 25, 0))
	part(made.build(), Vector3.ZERO, tray)


func _ukulele(tray: Node3D) -> void:
	var made := BowlingAssembly.new()
	var body := PackedVector2Array()
	for i: int in 40:
		var turn := TAU * i / 40.0
		body.append(Vector2(cos(turn) * 0.125, sin(turn) * (0.062 + 0.022 * cos(turn * 2.0) - 0.016 * cos(turn))))
	made.prism(body, 0.05, Vector3(-0.2, 0.03, 0.05), "#8a4a22 r0.35", Vector3(-90, 0, 0))
	made.cylinder(0.024, 0.002, Vector3(-0.16, 0.0565, 0.05), "#1c120a r0.8", Vector3.ZERO, 20)
	made.box(Vector3(0.26, 0.016, 0.032), Vector3(0.04, 0.058, 0.05), "#3a2414 r0.4")
	made.rounded(Vector3(0.075, 0.012, 0.044), 0.004, Vector3(0.2, 0.056, 0.05), "#8a4a22 r0.35")
	made.box(Vector3(0.01, 0.006, 0.05), Vector3(-0.27, 0.058, 0.05), "#3a2414 r0.4")
	for i: int in 4:
		made.box(Vector3(0.45, 0.0008, 0.0008), Vector3(-0.045, 0.0675, 0.039 + i * 0.0073), "#f0ead8 r0.4")
		made.cylinder(0.005, 0.03, Vector3(0.185 + (i / 2) * 0.028, 0.056, 0.022 + (i % 2) * 0.056), "#ece4cc r0.4", Vector3(90, 0, 0), 8)
	part(made.build(), Vector3.ZERO, tray)


func _swing(side: int, now: bool, instant := false) -> void:
	_open[side] = now
	_handles[side].prompt = "Close the cabinet" if now else "Open the cabinet"
	var turn := deg_to_rad(108.0) * (-1.0 if side == 0 else 1.0) if now else 0.0
	if instant:
		_doors[side].rotation.y = turn
		return
	sound("cupboard_open" if now else "cupboard_close", Vector3(0, 1.3, 0.2), -10.0)
	create_tween().tween_property(_doors[side], ^"rotation:y", turn, 0.5).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	var saved: Array = state if state is Array else []
	for side: int in mini(saved.size(), 2):
		_swing(side, bool(saved[side]), true)
