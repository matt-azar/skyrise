extends Prop
## The laboratory's icebox. Everything in it is labeled, and nearly all of it is
## somebody's supper. The still parts are in the prop's data.

const PETS := &"hospital_lab_pets"
const DOOR := Vector3(0.7, 1.16, 0.07)

var is_open := false
var sandwich := true

var _hinge: Node3D
var _handle: Interactable
var _inside: Array[Interactable] = []
var _bag: Node3D
var _hum: AudioStreamPlayer3D
var _made := false


func _ready() -> void:
	remember()
	_hinge = pivot(Vector3(0.35, 0.9, 0.3))
	var parts: Array[Array] = [
		[Blocks.rounded_mesh(DOOR, 0.03, HospitalLab.ENAMEL), Vector3(-0.35, 0, 0.035)],
		[Blocks.rounded_mesh(Vector3(0.62, 1.08, 0.012), 0.005, "#f4f1e8 r0.4"), Vector3(-0.35, 0, -0.004)],
		[Blocks.rounded_mesh(Vector3(0.035, 0.2, 0.03), 0.012, HospitalLab.STEEL), Vector3(-0.64, 0.05, 0.085)],
		[Blocks.rounded_mesh(Vector3(0.2, 0.05, 0.008), 0.003, HospitalLab.COBALT), Vector3(-0.35, 0.44, 0.0715)],
	]
	for y: float in [-0.46, 0.46]:
		parts.append([Blocks.cylinder_mesh(Vector3(0.026, 0.09, 0.026), HospitalLab.STEEL), Vector3(0, y, 0.045)])
	part(HospitalLab.joined(parts), Vector3.ZERO, _hinge)
	words("POLAR CHIEF", 0.026, Vector3(-0.35, 0.44, 0.0765), Color("ece9de"), "sign", _hinge)
	box(Vector3(0.24, 0.13, 0.001), Vector3(-0.33, 0.24, 0.0712), HospitalLab.PAPER, _hinge)
	words("If it has a name on it,\nit is supper.\nIf it has a number on it,\nit is not.   O. Vale", 0.023, Vector3(-0.33, 0.24, 0.0724), HospitalLab.BLUE_INK, "hand", _hinge).line_spacing = -20.0
	_handle = handle("Open the icebox", DOOR + Vector3(0, 0, 0.05), Vector3(-0.35, 0, 0.045), func(_player: Player) -> void: swing(not is_open), _hinge)
	_hum = loop("loop_fridge", Vector3(0, 0.4, 0), -26.0, 5.0)
	_hum.play()
	Hospital.listen_to(_handle, "loop_fridge", "Somebody's supper, dreaming.")


func capture() -> Dictionary:
	return {"open": is_open, "sandwich": sandwich}


func restore(state: Dictionary) -> void:
	sandwich = true # She makes another.
	swing(bool(state.get("open", false)), true)


func swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the icebox" if now else "Open the icebox"
	if now and not _made:
		_fill()
	for thing: Interactable in _inside:
		thing.collision_layer = Interactable.LAYER if now else 0
	var to := 1.95 if now else 0.0
	if instant:
		_hinge.rotation.y = to
		return
	sound("fridge_open" if now else "fridge_close", _hinge.position, -8.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_hinge, "rotation:y", to, 0.45)
	if now: # Somebody across the room knows that sound.
		get_tree().call_group(PETS, &"hear_the_icebox")


func _fill() -> void:
	_made = true
	var parts: Array[Array] = [
		[HospitalLab.glass([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.042, 0.005), Vector2(0.042, 0.12), Vector2(0.03, 0.15), Vector2(0.018, 0.165), Vector2(0.018, 0.2)] as Array[Vector2], 1.0, "#f6f3ea r0.15"), Vector3(-0.22, 1.13, 0.02)],
		[Blocks.cylinder_mesh(Vector3(0.042, 0.012, 0.042), HospitalLab.COBALT), Vector3(-0.22, 1.334, 0.02)],
		[HospitalLab.glass(HospitalLab.CONE, 1.5, "#c8742c r0.12"), Vector3(-0.06, 1.13, 0.0)],
		[Blocks.box_mesh(Vector3(0.085, 0.045, 0.001), HospitalLab.PAPER), HospitalLab.turned(Vector3(-0.06, 1.178, 0.067), Vector3(-24, 0, 0))],
		[HospitalLab.glass(HospitalLab.BEAKER, 1.2, "#8c2038 r0.12"), Vector3(0.12, 1.13, 0.0)],
		[Blocks.box_mesh(Vector3(0.08, 0.04, 0.001), HospitalLab.PAPER), Vector3(0.12, 1.18, 0.0465)],
		[Blocks.rounded_mesh(Vector3(0.24, 0.07, 0.17), 0.012, "#9aa6b8 r0.35 m0.6"), Vector3(-0.15, 0.857, 0.0)],
		[Blocks.box_mesh(Vector3(0.17, 0.05, 0.001), HospitalLab.PAPER), Vector3(-0.15, 0.857, 0.0862)],
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.09, 0.05), Vector2(0.1, 0.075), Vector2(0.094, 0.075), Vector2(0.05, 0.01), Vector2(0, 0.008)]), Blocks.material(HospitalLab.COBALT)), Vector3(0.15, 0.522, 0.0)],
		[Blocks.rounded_mesh(Vector3(0.2, 0.05, 0.15), 0.008, "#d8d0b8 r0.95"), Vector3(-0.16, 0.547, 0)],
	]
	for i: int in 6:
		parts.append([Shapes.sphere(Vector3(0.042, 0.052, 0.042), Blocks.material("#ead8c0 r0.6" if i != 4 else "#dfe6f4 r0.6"), 10), Vector3(-0.225 + 0.063 * (i % 3), 0.577, -0.03 + 0.062 * (i / 3))])
	for i: int in 9:
		var way := TAU * i / 9.0
		parts.append([Shapes.sphere(Vector3(0.1, 0.012, 0.075), Blocks.material("#6fa038 r0.7" if i % 2 == 0 else "#8cb850 r0.7"), 10), HospitalLab.turned(Vector3(0.15 + cos(way) * 0.045, 0.6 + 0.006 * (i % 3), sin(way) * 0.045), Vector3(38.0 * sin(way), -rad_to_deg(way), 34.0))])
	part(HospitalLab.joined(parts), Vector3.ZERO)
	_label("SOUP.\nKNOWN SOUP.", 0.013, Vector3(-0.06, 1.178, 0.069), -0.42)
	_label("BEETS (C.)", 0.0125, Vector3(0.12, 1.18, 0.0475))
	_label("CASS. I COUNTED THESE.", 0.0125, Vector3(-0.15, 0.857, 0.088))
	_label("No. 4 is\nnot an egg.", 0.017, Vector3(-0.16, 0.548, 0.0765), 0.0, "hand")
	_bag = pivot(Vector3(0.15, 0.822, 0.0))
	part(HospitalLab.joined([
		[Blocks.rounded_mesh(Vector3(0.15, 0.2, 0.09), 0.008, "#b08a58 r0.95"), Vector3(0, 0.1, 0)],
		[Blocks.rounded_mesh(Vector3(0.152, 0.028, 0.014), 0.004, "#a07a48 r0.95"), Vector3(0, 0.207, 0.0)],
		[Blocks.box_mesh(Vector3(0.12, 0.08, 0.001), HospitalLab.PAPER), Vector3(0, 0.105, 0.0458)],
	]), Vector3.ZERO, _bag)
	_label("MISS VALE.\nNOT A SAMPLE.", 0.0135, Vector3(0, 0.105, 0.0468), 0.0, "typed", _bag)
	_inside.append(handle("Take Miss Vale's sandwich. She left a note that you may", Vector3(0.16, 0.22, 0.12), Vector3(0.15, 0.93, 0.02), _take_sandwich))
	_inside.append(handle("Take a lettuce leaf", Vector3(0.2, 0.14, 0.18), Vector3(0.15, 0.58, 0.0), func(player: Player) -> void:
		Hands.of(player).take(_lettuce())
		sound("greenhouse_rustle", Vector3(0.15, 0.6, 0), -12.0)))
	_inside.append(handle("Consider the soup", Vector3(0.12, 0.2, 0.12), Vector3(-0.06, 1.22, 0.02), func(_player: Player) -> void:
		Captions.say(self, "Tomato. Tested twice.", 3.0)))
	_inside.append(handle("Look at egg no. 4", Vector3(0.2, 0.1, 0.16), Vector3(-0.16, 0.58, 0.0), func(_player: Player) -> void:
		sound("hospital_lab_please", Vector3(-0.16, 0.6, 0), -14.0, 1.6)
		Captions.say(self, "It is a little warm, for something in an icebox.", 3.5)))


func _label(text: String, height: float, at: Vector3, lean := 0.0, font := "typed", parent: Node3D = self) -> void:
	var label := words(text, height, at, HospitalLab.INK, font, parent)
	label.rotation.x = lean
	label.line_spacing = -10.0


func _take_sandwich(player: Player) -> void:
	if not sandwich:
		Captions.say(self, "Only the napkin is left. It says: you are welcome.", 3.5)
		return
	sandwich = false
	sound("moby_hold_paper", Vector3(0.15, 0.95, 0), -8.0)
	var held := Held.new(&"hospital_lab_sandwich", "Egg salad sandwich", Vector3(0.12, 0.05, 0.1))
	held.data["bites"] = 3
	held.verb = "Eat"
	var slices := MeshInstance3D.new()
	slices.mesh = HospitalLab.joined([
		[Blocks.rounded_mesh(Vector3(0.115, 0.015, 0.095), 0.006, "#c89a5c r0.95"), Vector3(0, 0.008, 0)],
		[Blocks.rounded_mesh(Vector3(0.11, 0.014, 0.09), 0.006, "#f0d868 r0.8"), Vector3(0, 0.022, 0)],
		[Blocks.rounded_mesh(Vector3(0.12, 0.004, 0.1), 0.002, "#7aa840 r0.7"), Vector3(0, 0.0305, 0)],
		[Blocks.rounded_mesh(Vector3(0.115, 0.015, 0.095), 0.006, "#c89a5c r0.95"), Vector3(0, 0.039, 0)],
	])
	held.add_child(slices)
	held.on_use = func(by: Player) -> void:
		held.data["bites"] = int(held.data["bites"]) - 1
		Sounds.play(by, "bite", Vector3(0, 1.5, 0), -8.0)
		slices.scale.x = float(held.data["bites"]) / 3.0 + 0.02
		if int(held.data["bites"]) <= 0:
			Hands.of(by).discard()
			Captions.say(by, "Very good. A little dill.", 3.0)
	Hands.of(player).take(held)


func _lettuce() -> Held:
	var held := Held.new(&"hospital_lab_lettuce", "Lettuce leaf", Vector3(0.1, 0.03, 0.08))
	held.verb = "Nibble"
	var leaf := MeshInstance3D.new()
	leaf.mesh = HospitalLab.joined([
		[Shapes.sphere(Vector3(0.13, 0.012, 0.1), Blocks.material("#8cb850 r0.7"), 14), Vector3(0, 0.01, 0)],
		[Shapes.tube(PackedVector3Array([Vector3(-0.07, 0.016, 0), Vector3(0, 0.017, 0), Vector3(0.05, 0.013, 0.004)]), 0.003, Blocks.material("#d4e0a8 r0.7"), 6), Vector3.ZERO],
	])
	held.add_child(leaf)
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "crunch", Vector3(0, 1.5, 0), -14.0, 1.3)
		Captions.say(by, "Crisp. Somebody small would appreciate it more.", 3.0)
	return held
