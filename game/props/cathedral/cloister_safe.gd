extends Prop
## An iron safe with the cathedral's silver. Its key hangs on the board under another name.

const CUPS := 12

var unlocked := false
var is_open := false
var polished := 0

var _hinge: Node3D
var _wheel: Node3D
var _door: Interactable
var _cups: Array[MeshInstance3D] = []
var _great: MeshInstance3D
var _polish: Interactable


func _ready() -> void:
	remember()
	const GREEN := "#23332c r0.5 m0.3"
	_hinge = pivot(Vector3(-0.36, 0.14, 0.29))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.71, 1.05, 0.06), 0.012, Vector3(0.355, 0.525, 0), GREEN)
	made.box(Vector3(0.6, 0.94, 0.03), Vector3(0.355, 0.525, -0.04), "#6d747a r0.35 m0.8")
	for y: float in [0.13, 0.92]:
		made.cylinder(0.018, 0.12, Vector3(-0.004, y, 0.022), CathedralCloister.BRASS)
	made.box(Vector3(0.5, 0.004, 0.003), Vector3(0.355, 0.9, 0.0315), "#b08a3c r0.4 m0.7")
	made.box(Vector3(0.5, 0.004, 0.003), Vector3(0.355, 0.15, 0.0315), "#b08a3c r0.4 m0.7")
	made.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.026, 0.008), Vector2(0, 0.008)], Vector3(0.22, 0.58, 0.03), CathedralCloister.BRASS, Vector3(90, 0, 0))
	made.box(Vector3(0.006, 0.02, 0.004), Vector3(0.22, 0.575, 0.0385), "#0b0908 r1")
	part(made.build(), Vector3.ZERO, _hinge)
	_wheel = pivot(Vector3(0.5, 0.58, 0.07), _hinge)
	var spokes := BowlingAssembly.new()
	for i: int in 3:
		var a := i * TAU / 3.0
		spokes.tube([Vector3.ZERO, Vector3(cos(a), sin(a), 0) * 0.085], 0.009, CathedralCloister.BRASS)
		spokes.ball(Vector3.ONE * 0.03, Vector3(cos(a), sin(a), 0) * 0.09, CathedralCloister.BRASS)
	spokes.cylinder(0.022, 0.06, Vector3(0, 0, -0.015), CathedralCloister.BRASS, Vector3(90, 0, 0))
	part(spokes.build(), Vector3.ZERO, _wheel)
	_door = handle("", Vector3(0.72, 1.05, 0.1), Vector3(0.355, 0.525, 0.02), _used, _hinge)
	for i: int in CUPS:
		var cup := part(_cup(i == CUPS - 1), Vector3(-0.27 + i % 6 * 0.108, 0.52, 0.1 if i < 6 else -0.07))
		_cups.append(cup)
	var great := BowlingAssembly.new()
	great.lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.07, 0.012), Vector2(0.02, 0.03), Vector2(0.014, 0.07), Vector2(0.028, 0.09), Vector2(0.014, 0.11), Vector2(0.02, 0.13), Vector2(0.06, 0.16), Vector2(0.078, 0.235), Vector2(0.074, 0.235), Vector2(0.055, 0.165), Vector2(0, 0.145)], Vector3.ZERO, "#ffffff r0.22 m0.95", Vector3.ZERO, 28)
	_great = part(great.build(), Vector3(-0.2, 0.16, 0.05))
	var plate := BowlingAssembly.new()
	plate.lathe([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.15, 0.012), Vector2(0.15, 0.016), Vector2(0.1, 0.005), Vector2(0, 0.005)], Vector3(0.1, 0.17, -0.12), "#b9bcc2 r0.25 m0.95", Vector3(74, 0, 0), 30)
	plate.box(Vector3(0.14, 0.012, 0.1), Vector3(0.24, 0.166, 0.1), "#c8b27a r1", Vector3(0, 14, 0))
	part(plate.build(), Vector3.ZERO)
	_polish = handle("Polish the silver", Vector3(0.68, 0.6, 0.3), Vector3(0, 0.45, 0.06), _rub)
	_show(true)


static func _cup(_last: bool) -> Mesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.024, 0.006), Vector2(0.008, 0.014), Vector2(0.008, 0.04), Vector2(0.03, 0.062), Vector2(0.036, 0.1), Vector2(0.033, 0.1), Vector2(0.026, 0.064), Vector2(0, 0.052)], Vector3.ZERO, "#ffffff r0.22 m0.95")
	return made.build()


func _used(_player: Player) -> void:
	if not unlocked:
		if Hands.has(self, "cathedral_key:dovecote"):
			unlocked = true
			sound("hotel_key", Vector3(0, 0.7, 0.3), -6.0, 0.7)
			Captions.say(self, "It turns. Some dovecote.")
			_ask()
		elif Hands.has(self, "cathedral_key"):
			sound("office80_safe_locked", Vector3(0, 0.7, 0.3), -8.0)
			Captions.say(self, "Not that key.")
		else:
			sound("office80_safe_locked", Vector3(0, 0.7, 0.3), -8.0)
			Captions.say(self, "Locked. The keys are on the board by the way in.")
		return
	is_open = not is_open
	sound("bowling_safe_open" if is_open else "hotel_safe_door", Vector3(0, 0.7, 0.3), -6.0)
	_show(false)


func _rub(_player: Player) -> void:
	if polished >= 3:
		Captions.say(self, "You could shave in the great cup, if you were quick.")
		return
	polished += 1
	sound("bowling_bar_cloth", Vector3(0, 0.5, 0.1), -6.0)
	Captions.say(self, ["Eleven cups are dull. The twelfth is already bright.", "They are coming up. Somebody’s thumbprint goes, from 1911.", "All twelve match now."][polished - 1])
	_shine()


func _shine() -> void:
	for i: int in CUPS + 1:
		var bright := 1.0 if i == CUPS - 1 else 0.35 + 0.65 * polished / 3.0
		var silver := StandardMaterial3D.new()
		silver.albedo_color = Color("5a5140").lerp(Color("c3c6cc"), bright)
		silver.metallic = 0.95
		silver.roughness = lerpf(0.55, 0.18, bright)
		(_great if i == CUPS else _cups[i]).material_override = silver


func _ask() -> void:
	_door.prompt = "Close the safe" if is_open else "Open the safe" if unlocked else "Try the safe"
	CathedralCloister.allow(_polish, is_open)


func _show(at_once: bool) -> void:
	_ask()
	_shine()
	var to := deg_to_rad(-112.0) if is_open else 0.0
	if at_once:
		_hinge.rotation.y = to
		return
	var way := create_tween()
	if is_open:
		way.tween_property(_wheel, ^"rotation:z", _wheel.rotation.z - TAU * 0.6, 0.5)
	way.tween_property(_hinge, ^"rotation:y", to, 1.0).set_trans(Tween.TRANS_SINE)
	if not is_open:
		way.tween_property(_wheel, ^"rotation:z", _wheel.rotation.z + TAU * 0.6, 0.5)


func capture() -> Dictionary:
	return {"unlocked": unlocked, "open": is_open, "polished": polished}


func restore(state: Dictionary) -> void:
	unlocked = bool(state.get("unlocked", false))
	is_open = bool(state.get("open", false))
	polished = int(state.get("polished", 0))
	_show(true)
