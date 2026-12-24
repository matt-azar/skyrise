extends Prop
## The electricians' cart: a drawer that slides, and tools worth carrying.

const DRAWER := Vector3(0, 0.715, 0.02)

var is_open := false

var _drawer: Node3D
var _pull: Interactable


func _ready() -> void:
	remember()
	_drawer = pivot(DRAWER)
	var paint := "#14213d r0.25"
	box(Vector3(0.58, 0.004, 0.36), Vector3(0, -0.05, 0), "#5b5e63 r0.5", _drawer)
	rounded(Vector3(0.60, 0.115, 0.012), 0.004, Vector3(0, 0, 0.19), paint, _drawer)
	box(Vector3(0.58, 0.08, 0.006), Vector3(0, -0.012, -0.18), "#5b5e63 r0.5", _drawer)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.006, 0.08, 0.36), Vector3(side * 0.29, -0.012, 0), "#5b5e63 r0.5", _drawer)
	rounded(Vector3(0.16, 0.014, 0.018), 0.005, Vector3(0, 0.02, 0.206), "#b08a45 r0.3 m1", _drawer)
	# Fuses in a row, and a tin of them.
	for i: int in 7:
		cylinder(0.008, 0.05, Vector3(-0.22 + i * 0.03, -0.04, -0.06), "#d9cfb8 r0.3", _drawer).rotation.x = PI / 2.0
	rounded(Vector3(0.10, 0.03, 0.07), 0.006, Vector3(0.18, -0.032, -0.05), "#c79a3a r0.5", _drawer)
	words("FUSES", 0.02, Vector3(0.18, -0.0165, -0.05), Color("#14213d"), "bold", _drawer).rotation.x = -PI / 2.0
	var note := words("Ivy, the one over\nthe desk is on\nits own circuit.\nDon't ask me whose.", 0.0125, Vector3(0.0, -0.0425, 0.08), Color("#14213d"), "hand", _drawer)
	note.rotation = Vector3(-PI / 2.0, 0.1, 0)
	box(Vector3(0.13, 0.001, 0.09), Vector3(0.0, -0.0445, 0.08), "#e2d8c2 r0.9", _drawer).rotation.y = 0.1
	_pull = handle("", Vector3(0.60, 0.13, 0.08), Vector3(0, 0, 0.21), func(_player: Player) -> void:
		_slide(not is_open)
		sound("tv_drawer", DRAWER, -14.0, 1.0 if is_open else 1.15), _drawer)
	_slide(false, true)
	_tool("wrench", "Wrench on a string", Vector3(-0.02, 0.812, 0.10), Vector3(0.24, 0.02, 0.06), func(parent: Node3D) -> void:
		rounded(Vector3(0.17, 0.008, 0.022), 0.003, Vector3(0, 0.008, 0), "#b5bac0 r0.3 m1", parent)
		cylinder(0.021, 0.010, Vector3(0.095, 0.008, 0), "#b5bac0 r0.3 m1", parent)
		box(Vector3(0.022, 0.012, 0.014), Vector3(0.108, 0.008, 0), "#17181a r0.9", parent)
		cylinder(0.014, 0.009, Vector3(-0.088, 0.008, 0), "#c9652a r0.6", parent)
		tube([Vector3(-0.095, 0.008, 0), Vector3(-0.12, 0.004, 0.02), Vector3(-0.10, 0.003, 0.045), Vector3(-0.05, 0.003, 0.04), Vector3(-0.02, 0.003, 0.05)], 0.002, "#c9652a r0.6", parent))
	_tool("flashlight", "Flashlight", Vector3(-0.20, 0.812, 0.11), Vector3(0.2, 0.045, 0.05), func(parent: Node3D) -> void:
		var body := pivot(Vector3(0, 0.022, 0), parent)
		body.rotation.z = -PI / 2.0
		cylinder(0.015, 0.12, Vector3(0, -0.02, 0), "#14213d r0.25", body)
		lathe([Vector2(0.015, 0), Vector2(0.023, 0.02), Vector2(0.023, 0.05), Vector2(0.02, 0.05), Vector2(0.012, 0.03), Vector2(0, 0.03)], Vector3(0, 0.04, 0), "#c9652a r0.4", body)
		cylinder(0.018, 0.002, Vector3(0, 0.083, 0), "#fff2d0 g0.4", body))


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_slide(bool(state), true)


func _slide(now: bool, instant := false) -> void:
	is_open = now
	_pull.prompt = "Close the drawer" if now else "Open the drawer"
	var goal := DRAWER.z + (0.27 if now else 0.0)
	if instant:
		_drawer.position.z = goal
	else:
		create_tween().tween_property(_drawer, "position:z", goal, 0.4).set_trans(Tween.TRANS_SINE)


## A tool lying on top. It can be taken, and put back where it was.
func _tool(id: String, title: String, at: Vector3, size: Vector3, dress: Callable) -> void:
	var lying := pivot(at)
	dress.call(lying)
	var use := handle("Take the " + title.to_lower(), size + Vector3(0.02, 0.05, 0.03), at, func(_player: Player) -> void: pass)
	use.name = id.capitalize()
	use.used.connect(func(player: Player) -> void:
		var hands := Hands.of(player)
		if lying.visible:
			var held := Held.new(StringName(id), title, size)
			dress.call(held)
			held.pose = Transform3D(Basis.from_euler(Vector3(0.25, PI / 2.0 + 0.1, 0.0)), Vector3(0.2, -0.22, -0.42))
			if id == "flashlight":
				_wire(held)
			lying.hide()
			use.prompt = "Put the " + title.to_lower() + " back"
			hands.take(held)
			sound("click", at, -18.0, 0.8)
		elif hands.item != null and hands.item.id == StringName(id):
			hands.discard()
			lying.show()
			use.prompt = "Take the " + title.to_lower())


func _wire(held: Held) -> void:
	var beam := SpotLight3D.new()
	beam.position = Vector3(0.12, 0.022, 0)
	beam.rotation.y = -PI / 2.0
	beam.spot_range = 11.0
	beam.spot_angle = 24.0
	beam.light_energy = 5.0
	beam.light_color = Color("#ffe2b0")
	beam.light_specular = 0.2
	beam.light_cull_mask = 0xFFFFF & ~TvNet.OUTDOORS
	beam.visible = false
	held.add_child(beam)
	held.verb = "Switch on"
	held.on_use = func(player: Player) -> void:
		beam.visible = not beam.visible
		held.verb = "Switch off" if beam.visible else "Switch on"
		Sounds.play(held, "click", Vector3.ZERO, -14.0, 0.9)
		Hands.of(player).describe()
