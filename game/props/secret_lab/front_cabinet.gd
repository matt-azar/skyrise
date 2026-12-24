class_name LabFrontCabinet
extends Prop
## The filing cabinet in the front office that is a door. It stands a little open,
## rolls aside when used, and also when somebody only stands about and looks.

const PATIENCE := 40.0

var door: CabinetDoor

var _waited := 0.0


func _ready() -> void:
	door = CabinetDoor.new()
	door.name = "Cabinet"
	door.width = 1.1
	door.height = 2.2
	add_child(door)
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.timeout.connect(_wait)
	add_child(clock)


func _wait() -> void:
	if door.was_opened:
		return
	var player := LabFrontKit.player(self)
	if player == null or player.station != null or FloorManager.is_coming(self):
		return
	var at := to_local(player.global_position)
	if at.z < 0.2 or at.z > 9.5 or absf(at.x) > 4.5 or absf(at.y) > 1.0: # Not in the office.
		return
	_waited += 1.0
	if _waited >= PATIENCE:
		door.open()


## Rolls along the wall toward its own -X on a track. Tests and saves know it as a Door.
class CabinetDoor extends Door:
	const DEEP := 0.44
	const AJAR := 0.15
	const ASIDE := 1.06
	const ROLL := 1.5
	const FACE := "#8d8b74 r0.45 m0.2"
	const EDGE := "#77755f r0.5 m0.2"
	const TITLES: Array[String] = ["A – C", "D – F", "G – K", "L – N", "O – R", "S", "T – V", "OTHER"]

	var was_opened := false
	var _glow: MeshInstance3D

	func _ready() -> void:
		_hinge = AnimatableBody3D.new()
		_hinge.sync_to_physics = false
		add_child(_hinge)
		_build()
		Blocks.light_from_probes(self)
		add_to_group(FloorManager.PERSIST)
		_handle = Interactable.new()
		_hinge.add_child(_handle)
		Blocks.add_shape(_handle, "Shape", Vector3(width, height, DEEP + 0.06), Vector3(0, height / 2.0, DEEP / 2.0))
		_handle.used.connect(_on_used)
		_glow = MeshInstance3D.new()
		var strip := QuadMesh.new()
		strip.size = Vector2(AJAR + 0.02, height - 0.06)
		strip.material = Blocks.material("#fff3d2 r1 g0.9")
		_glow.mesh = strip
		_glow.position = Vector3(0.48, 1.07, -0.12)
		add_child(_glow)
		_hinge.position.x = -AJAR
		_show()

	func _build() -> void:
		var parts: Array = []
		var add := func(size: Vector3, at: Vector3, paint: String, round_by := 0.0) -> void:
			parts.append([Blocks.rounded_mesh(size, round_by, paint) if round_by > 0.0 else Blocks.box_mesh(size, paint), LabFrontKit.at(at.x, at.y, at.z)])
		for side: int in 2: # Two cabinets, with transfer cases on top.
			var x := -0.28 + side * 0.56
			add.call(Vector3(0.548, 1.36, DEEP - 0.02), Vector3(x, 0.72, DEEP / 2.0 - 0.01), EDGE, 0.008)
			for row: int in 4:
				var y := 1.225 - row * 0.325
				add.call(Vector3(0.5, 0.3, 0.02), Vector3(x, y, DEEP - 0.012), FACE, 0.007)
				add.call(Vector3(0.12, 0.018, 0.03), Vector3(x, y - 0.05, DEEP + 0.01), "#b9bcbd r0.3 m0.9", 0.006)
				add.call(Vector3(0.13, 0.05, 0.004), Vector3(x, y + 0.04, DEEP), "#b9bcbd r0.3 m0.9")
				add.call(Vector3(0.115, 0.036, 0.005), Vector3(x, y + 0.04, DEEP + 0.0005), "#e6dfc9 r0.9")
			for shelf: int in 2:
				add.call(Vector3(0.53, 0.36, DEEP - 0.05), Vector3(x + 0.006 * (shelf - side), 1.59 + shelf * 0.37, DEEP / 2.0 - 0.015), ["#9b8458 r0.95", "#a48d60 r0.95"][(shelf + side) % 2], 0.004)
				add.call(Vector3(0.16, 0.08, 0.004), Vector3(x, 1.62 + shelf * 0.37, DEEP - 0.036), "#e6dfc9 r0.9")
				add.call(Vector3(0.09, 0.026, 0.006), Vector3(x, 1.52 + shelf * 0.37, DEEP - 0.036), "#3a3126 r0.9")
		add.call(Vector3(width + 0.02, height, 0.02), Vector3(0, height / 2.0, 0.0), "#a58a5c r0.9") # Plywood, seen from behind.
		for i: int in 3:
			add.call(Vector3(width, 0.07, 0.025), Vector3(0, 0.25 + i * 0.85, -0.02), "#8f7448 r0.9")
		for i: int in 4: # It stands on casters.
			parts.append([Blocks.cylinder_mesh(Vector3(0.04, 0.03, 0.04), "#1a1a1b r0.8"), LabFrontKit.at(-0.48 + (i % 2) * 0.96, 0.02, 0.06 + (i / 2) * 0.3, Vector3(0, 0, PI / 2.0))])
		add.call(Vector3(0.2, 0.03, 0.03), Vector3(0.36, 1.02, -0.05), "#b9bcbd r0.3 m0.9", 0.01)
		var body := MeshInstance3D.new()
		body.mesh = LabFrontKit.join(parts)
		_hinge.add_child(body)
		var sign := MeshInstance3D.new()
		sign.mesh = LabFrontKit.picture("behind")
		sign.transform = LabFrontKit.at(0, 1.55, -0.012, Vector3(0, PI, 0))
		_hinge.add_child(sign)
		for i: int in 8:
			var label := Label3D.new()
			label.text = TITLES[i]
			label.font = Lettering.font("typed")
			label.font_size = 48
			label.pixel_size = 0.028 / 48.0
			label.outline_size = 0
			label.modulate = LabFrontKit.INK
			label.visibility_range_end = 7.0
			label.position = Vector3(-0.28 + (i / 4) * 0.56, 1.265 - (i % 4) * 0.325, DEEP + 0.0036)
			_hinge.add_child(label)
		Blocks.add_shape(_hinge, "LeafShape", Vector3(width, height, DEEP), Vector3(0, height / 2.0, DEEP / 2.0))

	func capture() -> Variant:
		return {"open": is_open, "was": was_opened}

	func restore(state: Variant) -> void:
		var saved: Dictionary = state if state is Dictionary else {}
		was_opened = bool(saved.get("was", false))
		_swing(bool(saved.get("open", false)), 0.0, true)

	func _swing(opening: bool, _angle: float, instant: bool) -> void:
		is_open = opening
		was_opened = was_opened or opening
		_show()
		if _tween != null:
			_tween.kill()
		_hinge.collision_layer = 0 # Passes through the player instead of trapping them.
		var goal := -ASIDE if opening else -AJAR
		if instant:
			_hinge.position.x = goal
			_settle()
			return
		Sounds.play(self, "lab_front_cabinet", Vector3(0, 0.6, 0.2), -7.0)
		_tween = create_tween()
		_tween.tween_property(_hinge, "position:x", goal, ROLL).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tween.tween_callback(_settle)

	func _blocked() -> bool:
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		if player == null:
			return false
		var at := _hinge.to_local(player.global_position)
		return absf(at.x) < width / 2.0 + 0.34 and at.z > -0.36 and at.z < DEEP + 0.34 and absf(at.y) < 2.4

	func _show() -> void:
		_handle.prompt = "Close the filing cabinet" if is_open else "Open the filing cabinet"
		_glow.visible = not is_open
