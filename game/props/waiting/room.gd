class_name WaitingRoom
extends Node3D
## One of the rooms behind the numbered doors. Its origin is the middle of its
## doorway and it goes back toward -z. It lights itself, since it moves about.

const WIDE := 3.4
const HIGH := 2.55

var kind := ""
var is_awake := false

var _prop: Prop
var _lamp: OmniLight3D
var _stars: Node3D
var _phone: Node3D
var _ring: AudioStreamPlayer3D
var _was_answered := false
var _paints: Dictionary[String, StandardMaterial3D] = {}
var _model_board: Label3D
var _model_seat: Node3D
var _is_dark := false


static func make(new_kind: String) -> WaitingRoom:
	var room := WaitingRoom.new()
	room.kind = new_kind
	room.name = new_kind.to_pascal_case() + "Room"
	return room


func _ready() -> void:
	_prop = Prop.new()
	add_child(_prop)
	call("_build_" + kind)
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake(false)


## Rooms that nobody can see into are switched off.
func wake(now: bool) -> void:
	is_awake = now
	visible = now
	for node: Node in _prop.find_children("*", "CollisionShape3D", true, false):
		(node as CollisionShape3D).set_deferred(&"disabled", not now)
	if _ring != null:
		_ring.playing = now and not _was_answered
	if now and _model_board != null:
		_refresh_model()


## Paint that takes light from this room's lamp alone, not from the sky.
func _paint(id: String) -> StandardMaterial3D:
	if not _paints.has(id):
		var made := Blocks.material(id).duplicate() as StandardMaterial3D
		made.disable_ambient_light = true
		made.metallic_specular = 0.1
		if not made.emission_enabled:
			made.emission_enabled = true
			made.emission = made.albedo_color
			made.emission_texture = made.albedo_texture
			made.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			made.emission_energy_multiplier = 0.13
		_paints[id] = made
	return _paints[id]


func _box(size: Vector3, at: Vector3, paint: String, parent: Node3D = null) -> MeshInstance3D:
	var node := _prop.box(size, at, "#ffffff", parent if parent != null else _prop)
	node.material_override = _paint(paint)
	node.visibility_range_end = 0.0
	return node


## Walls, floor and ceiling for a room this deep. `window` leaves a hole in the end.
func _shell(deep: float, wall: String, ground: String, window := false) -> void:
	_box(Vector3(WIDE, 0.01, deep), Vector3(0, 0.0, -deep / 2.0), ground)
	_box(Vector3(WIDE, 0.02, deep), Vector3(0, HIGH, -deep / 2.0), "#d8d0bc r0.95")
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.04, HIGH, deep), Vector3(side * WIDE / 2.0, HIGH / 2.0, -deep / 2.0), wall)
		_box(Vector3(0.05, 0.09, deep), Vector3(side * WIDE / 2.0, 0.045, -deep / 2.0), "#3b3026 r0.6")
		_box(Vector3(WIDE / 2.0 - 0.48, HIGH, 0.03), Vector3(side * (WIDE / 4.0 + 0.24), HIGH / 2.0, -0.02), wall)
	_box(Vector3(0.96, HIGH - 2.1, 0.03), Vector3(0, 2.1 + (HIGH - 2.1) / 2.0, -0.02), wall)
	if window:
		for piece: Array in [[Vector3(WIDE, 0.6, 0.04), Vector3(0, 0.3, -deep)], [Vector3(WIDE, HIGH - 2.2, 0.04), Vector3(0, 2.2 + (HIGH - 2.2) / 2.0, -deep)],
				[Vector3(WIDE / 2.0 - 0.85, 1.6, 0.04), Vector3(-(WIDE / 4.0 + 0.425), 1.4, -deep)], [Vector3(WIDE / 2.0 - 0.85, 1.6, 0.04), Vector3(WIDE / 4.0 + 0.425, 1.4, -deep)]]:
			_box(piece[0], piece[1], wall)
	else:
		_box(Vector3(WIDE, HIGH, 0.04), Vector3(0, HIGH / 2.0, -deep), wall)
		Blocks.add_shape(_prop, "Back", Vector3(WIDE, HIGH, 0.1), Vector3(0, HIGH / 2.0, -deep))


func _light(at: Vector3, color: Color, energy: float, reach: float) -> void:
	_lamp = _prop.lamp(at, color, energy, reach)


func _seat(at: Vector3, yaw: float, size: Vector3) -> Seat:
	var seat := Seat.new()
	seat.position = at
	seat.rotation.y = yaw
	seat.size = size
	_prop.add_child(seat)
	return seat


# --- One chair, and the city


func _build_chair() -> void:
	_shell(7.2, "#aeb6a4 r0.95", "waiting_carpet", true)
	_light(Vector3(0, 2.2, -2.2), Color("ffe0b0"), 0.35, 5.0)
	var shell := MeshInstance3D.new()
	shell.mesh = (load("res://game/props/waiting/chairs.gd") as GDScript).call(&"shell")
	var orange := _paint("#c9743a r0.45").duplicate() as StandardMaterial3D
	orange.cull_mode = BaseMaterial3D.CULL_DISABLED
	orange.emission_energy_multiplier = 0.25
	shell.material_override = orange
	shell.position = Vector3(0, 0, -5.5)
	shell.rotation.y = PI
	_prop.add_child(shell)
	for x: float in [-0.18, 0.18]:
		for z: float in [-0.16, 0.16]:
			_box(Vector3(0.022, 0.42, 0.022), Vector3(x, 0.21, -5.5 + z), "#5b574f r0.45")
	Blocks.add_shape(_prop, "Chair", Vector3(0.5, 0.45, 0.46), Vector3(0, 0.22, -5.5))
	var seat := _seat(Vector3(0, 0.45, -5.52), PI, Vector3(0.56, 0.95, 0.58))
	seat.used.connect(func(_player: Player) -> void:
		Captions.say(self, "(It's your turn to look out of the window.)"))


# --- The waiting room, on a table


const SCALE := 1.0 / 25.0
const TABLE := 0.82


func _on_table(x: float, z: float) -> Vector3:
	return Vector3(x * SCALE, TABLE + 0.012, (z - 2.7) * SCALE)


func _build_model() -> void:
	_shell(4.6, "#c4b48e r0.95", "waiting_tile")
	_light(Vector3(0, 2.1, -2.3), Color("fff0d0"), 0.85, 4.2)
	var stand := _prop.pivot(Vector3(0, 0, -2.5))
	_box(Vector3(1.8, 0.05, 0.86), Vector3(0, TABLE - 0.025, 0), "waiting_laminate", stand)
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.35, 0.35]:
			_box(Vector3(0.05, TABLE - 0.05, 0.05), Vector3(x, (TABLE - 0.05) / 2.0, z), "#5a3a22 r0.5", stand)
	Blocks.add_shape(_prop, "Table", Vector3(1.8, TABLE, 0.86), Vector3(0, TABLE / 2.0, -2.5))
	_box(Vector3(1.6, 0.012, 0.632), _on_table(0, 2.7) - Vector3(0, 0.006, 0), "#c9bb9c r0.5", stand)
	var high := 2.6 * SCALE
	for wall: Array in [[40.0, 0.25, 0.0, -5.2], [40.0, 0.25, 0.0, 10.6], [0.25, 15.8, -20.0, 2.7], [0.25, 15.8, 20.0, 2.7], [6.2, 3.6, 0.0, -0.45]]:
		_box(Vector3(wall[0] * SCALE, high, wall[1] * SCALE), _on_table(wall[2], wall[3]) + Vector3(0, high / 2.0, 0), "#cfc3a6 r0.9", stand)
	_box(Vector3(32 * SCALE, 1.04 * SCALE, 0.5 * SCALE), _on_table(0, 10.3) + Vector3(0, 0.52 * SCALE, 0), "waiting_laminate", stand)
	for i: int in 8:
		_box(Vector3(1.5 * SCALE, 1.15 * SCALE, 0.02), _on_table(14 - i * 4, 10.45) + Vector3(0, 1.62 * SCALE, 0), "#ffd9a0 r0.5 g0.7" if i == 3 else "#857d6c r0.5", stand)
	var chairs := MultiMesh.new()
	chairs.transform_format = MultiMesh.TRANSFORM_3D
	chairs.use_colors = true
	chairs.mesh = BoxMesh.new()
	(chairs.mesh as BoxMesh).size = Vector3(0.018, 0.012, 0.016)
	var plastic := _paint("#ffffff r0.5").duplicate() as StandardMaterial3D
	plastic.vertex_color_use_as_albedo = true
	plastic.emission_enabled = false
	(chairs.mesh as BoxMesh).material = plastic
	chairs.instance_count = 320
	var index := 0
	for z: float in [2.5, 3.85, 5.2, 6.55]:
		for x: float in [-13.4, -10.4, -5.9, -2.9, 2.9, 5.9, 10.4, 13.4]:
			var teal := posmod(hash(x * 3.0 + z), 3) == 0
			for k: int in 5:
				var at := _on_table(x + (k - 2) * 0.58, z)
				var tint := Color("3c8482").srgb_to_linear() if teal else Color("c9743a").srgb_to_linear()
				chairs.set_instance_transform(index, Transform3D(Basis.IDENTITY, at + Vector3(0, 0.012, 0)))
				chairs.set_instance_color(index, tint)
				chairs.set_instance_transform(index + 1, Transform3D(Basis.from_scale(Vector3(1, 1.4, 0.2)), at + Vector3(0, 0.026, -0.008)))
				chairs.set_instance_color(index + 1, tint)
				index += 2
	var node := MultiMeshInstance3D.new()
	node.multimesh = chairs
	stand.add_child(node)
	_box(Vector3(3.3 * SCALE, 0.022, 0.006), _on_table(0, 9.0) + Vector3(0, 0.092, 0), "#2a2520 r0.5", stand)
	_model_board = _prop.words("", 0.017, _on_table(0, 9.0) + Vector3(0, 0.092, -0.0036), Color("ffb23e"), "terminal", stand)
	_model_board.rotation.y = PI
	_model_seat = _box(Vector3(0.018, 0.004, 0.016), Vector3.ZERO, "#ffd9a0 r0.5 g1.2", stand)
	_prop.handle("Look closer", Vector3(1.6, 0.3, 0.7), Vector3(0, TABLE + 0.12, -2.5), func(_player: Player) -> void:
		var bureau := WaitingBureau.of(self)
		Captions.say(self, "(It's the hall. The number is right. The last chair you sat in has been marked.)" if bureau != null and bureau.memory.has("seat") else "(It's the hall. The number is right. None of the chairs has been sat in yet.)"))


func _refresh_model() -> void:
	var bureau := WaitingBureau.of(self)
	if bureau == null:
		return
	_model_board.text = "%02d" % bureau.serving
	var seat: Array = bureau.memory.get("seat", [])
	_model_seat.visible = seat.size() == 2 and float(seat[1]) > 1.3
	if _model_seat.visible:
		_model_seat.position = _on_table(float(seat[0]), float(seat[1])) + Vector3(0, 0.021, 0)


func _process(_delta: float) -> void:
	if is_awake and _model_board != null:
		_refresh_model()


# --- A telephone


func _build_telephone() -> void:
	_shell(3.4, "#b9a98a r0.95", "waiting_carpet")
	_light(Vector3(0, 1.75, -2.2), Color("ffc88a"), 0.7, 3.4)
	_box(Vector3(0.55, 0.04, 0.45), Vector3(0, 0.6, -2.4), "waiting_laminate")
	for x: float in [-0.23, 0.23]:
		for z: float in [-0.18, 0.18]:
			_box(Vector3(0.03, 0.58, 0.03), Vector3(x, 0.29, -2.4 + z), "#5b574f r0.45")
	Blocks.add_shape(_prop, "Table", Vector3(0.55, 0.62, 0.45), Vector3(0, 0.31, -2.4))
	_box(Vector3(0.18, 0.07, 0.2), Vector3(0, 0.655, -2.4), "#c9743a r0.35")
	for i: int in 12:
		_box(Vector3(0.024, 0.01, 0.022), Vector3((i % 3 - 1) * 0.034, 0.694, -2.37 + (i / 3 - 1) * 0.03), "#efe7d0 r0.4")
	_phone = _prop.pivot(Vector3(0, 0.72, -2.48))
	_box(Vector3(0.22, 0.03, 0.035), Vector3(0, 0.02, 0), "#c9743a r0.35", _phone)
	for x: float in [-0.09, 0.09]:
		_box(Vector3(0.05, 0.035, 0.05), Vector3(x, 0.0, 0), "#c9743a r0.35", _phone)
	_ring = _prop.loop("loop_phone_ring", Vector3(0, 0.7, -2.4), -10.0, 16.0)
	var voice := Voice.add_to(_prop, Vector3(0, 0.8, -2.3), -2.0)
	voice.said.connect(func(_id: String) -> void:
		_prop.sound("phone_hang", Vector3(0, 0.7, -2.4), -10.0)
		create_tween().tween_property(_phone, "transform", Transform3D(Basis.IDENTITY, Vector3(0, 0.72, -2.48)), 0.4))
	_prop.handle("Pick it up", Vector3(0.3, 0.25, 0.3), Vector3(0, 0.72, -2.4), func(_player: Player) -> void:
		if voice.is_speaking():
			return
		_ring.stop()
		_prop.sound("phone_lift", Vector3(0, 0.7, -2.4), -8.0)
		create_tween().tween_property(_phone, "transform", Transform3D(Basis.from_euler(Vector3(0.4, 0.3, 0.9)), Vector3(-0.08, 1.05, -2.15)), 0.4).set_trans(Tween.TRANS_SINE)
		if _was_answered:
			Captions.say(self, "(Nobody. It sounds like a room, though.)")
			create_tween().tween_property(_phone, "transform", Transform3D(Basis.IDENTITY, Vector3(0, 0.72, -2.48)), 0.4).set_delay(2.0)
		else:
			_was_answered = true
			voice.speak("waiting/room_phone"))


# --- Somewhere to lie down


func _build_stars() -> void:
	_shell(3.6, "#5f7a86 r0.95", "waiting_carpet")
	_light(Vector3(-1.1, 1.3, -2.9), Color("ffc27a"), 0.75, 4.0)
	_box(Vector3(0.75, 0.3, 1.95), Vector3(1.2, 0.2, -2.45), "#7a5636 r0.6")
	_box(Vector3(0.72, 0.13, 1.9), Vector3(1.2, 0.41, -2.45), "#c9c0a4 r0.95")
	_box(Vector3(0.73, 0.03, 1.2), Vector3(1.2, 0.485, -2.1), "#b5562a r0.95")
	_box(Vector3(0.5, 0.1, 0.32), Vector3(1.2, 0.52, -3.2), "#efe9da r0.95")
	Blocks.add_shape(_prop, "Bed", Vector3(0.75, 0.5, 1.95), Vector3(1.2, 0.25, -2.45))
	_box(Vector3(0.4, 0.5, 0.35), Vector3(-1.2, 0.25, -3.2), "waiting_laminate")
	var shade := _box(Vector3(0.16, 0.18, 0.16), Vector3(-1.2, 0.78, -3.2), "#f0a45c r0.7 g1.2")
	_box(Vector3(0.02, 0.2, 0.02), Vector3(-1.2, 0.6, -3.2), "#5b574f r0.4")
	var seat := _seat(Vector3(1.05, 0.5, -2.3), -PI / 2.0, Vector3(0.75, 0.75, 1.9))
	seat.prompt = "Lie down"
	seat.used.connect(func(player: Player) -> void:
		player.pitch = deg_to_rad(62)
		if _is_dark:
			Captions.say(self, "(Somebody stood on the bed to put those up.)"))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var dot := CylinderMesh.new()
	dot.top_radius = 0.02
	dot.bottom_radius = 0.02
	dot.height = 0.002
	dot.radial_segments = 5
	dot.rings = 0
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("b8e89a") * 0.55
	dot.material = glow
	many.mesh = dot
	many.instance_count = 110
	var dice := RandomNumberGenerator.new()
	dice.seed = 13
	for i: int in many.instance_count:
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * dice.randf_range(0.3, 1.0)) * Basis(Vector3.UP, dice.randf() * TAU),
				Vector3(dice.randf_range(-1.6, 1.6), HIGH - 0.014, dice.randf_range(-3.5, -0.2))))
	var stars := MultiMeshInstance3D.new()
	stars.multimesh = many
	_stars = stars
	_prop.add_child(stars)
	_stars.hide()
	_prop.handle("Turn off the lamp", Vector3(0.34, 0.5, 0.34), Vector3(-1.2, 0.75, -3.2), func(_player: Player) -> void:
		_is_dark = not _is_dark
		_prop.sound("click", Vector3(-1.2, 0.7, -3.2), -10.0)
		_lamp.visible = not _is_dark
		_stars.visible = _is_dark
		for id: String in _paints:
			if _paints[id].emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY:
				_paints[id].emission_energy_multiplier = 0.012 if _is_dark else 0.13
		shade.material_override = _paint("#b87a48 r0.7") if _is_dark else _paint("#f0a45c r0.7 g1.2"))
