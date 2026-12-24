extends Prop
## Dot's counter: a foot gauge that finds your shoes, a bell, a register, and
## the things people left behind.

const SMALLEST := 5
const LARGEST := 13
const GAUGE := Vector3(0.86, 1.062, 0.1)

var _station: PropStation
var _slide: Node3D
var _size := 9
var _drawer: Node3D
var _drawer_out := false
var _drawer_shut_at: Vector3
var _plunger: Node3D
var _rings := 0
var _can: Node3D
var _mist: CPUParticles3D
var _busy := false


func _ready() -> void:
	_add_gauge()
	await FloorManager.breathe(self)
	_add_register()
	await FloorManager.breathe(self)
	var sign := BowlingAssembly.new()
	sign.text("Shoes", 0.34, Vector3(-0.32, 0.55, 0.3425), "#d4622a r0.4", "script")
	sign.text("ASK FOR DOT", 0.082, Vector3(0.42, 0.595, 0.3425), "#1d6b6e r0.4", "bold")
	sign.text("or help yourself", 0.082, Vector3(0.42, 0.495, 0.3425), "#1d6b6e r0.4", "script")
	part(sign.build(), Vector3.ZERO)
	await FloorManager.breathe(self)
	_plunger = pivot(Vector3(-0.78, 1.068, 0.14))
	lathe([Vector2(0.036, 0), Vector2(0.0355, 0.008), Vector2(0.03, 0.02), Vector2(0.017, 0.03), Vector2(0.0, 0.032)], Vector3(-0.78, 1.068, 0.14), "chrome")
	cylinder(0.0045, 0.014, Vector3(0, 0.038, 0), "#141416 r0.4", _plunger)
	handle("Ring for service", Vector3(0.12, 0.09, 0.12), Vector3(-0.78, 1.1, 0.14), func(_player: Player) -> void: _ring())
	_can = pivot(Vector3(0.56, 1.05, 0.02))
	var can := BowlingAssembly.new()
	can.lathe([Vector2(0, 0), Vector2(0.029, 0), Vector2(0.03, 0.004), Vector2(0.03, 0.15), Vector2(0.026, 0.16), Vector2(0.012, 0.166), Vector2(0.012, 0.172), Vector2(0, 0.172)], Vector3.ZERO, "#1d6b6e r0.35")
	can.cylinder(0.0303, 0.05, Vector3(0, 0.09, 0), "#efe2c6 r0.5")
	can.cylinder(0.0304, 0.007, Vector3(0, 0.122, 0), "#d4622a r0.4")
	can.lathe([Vector2(0.011, 0.172), Vector2(0.011, 0.186), Vector2(0.007, 0.19), Vector2(0, 0.19)], Vector3.ZERO, "#f2ede2 r0.5")
	can.text("FRESH", 0.018, Vector3(0, 0.098, 0.0312), "#1d6b6e r0.5", "bold")
	can.text("FEET", 0.018, Vector3(0, 0.08, 0.0312), "#d4622a r0.5", "bold")
	part(can.build(), Vector3.ZERO, _can)
	await FloorManager.breathe(self)
	_mist = CPUParticles3D.new()
	_mist.position = Vector3(0, 0.182, 0.012)
	_mist.emitting = false
	_mist.one_shot = true
	_mist.amount = 28
	_mist.lifetime = 0.7
	_mist.explosiveness = 0.7
	_mist.direction = Vector3(0, 0.15, 1)
	_mist.spread = 14.0
	_mist.initial_velocity_min = 0.8
	_mist.initial_velocity_max = 1.5
	_mist.damping_min = 1.5
	_mist.damping_max = 2.0
	_mist.gravity = Vector3(0, -0.15, 0)
	_mist.scale_amount_min = 0.6
	_mist.scale_amount_max = 2.2
	_mist.mesh = Shapes.sphere(Vector3.ONE * 0.012, Blocks.material("#ffffff r1 a0.16"), 6)
	_can.add_child(_mist)
	handle("Spray the shoes", Vector3(0.1, 0.22, 0.1), Vector3(0.56, 1.15, 0.02), func(_player: Player) -> void: _spray())
	handle("Take a score sheet", Vector3(0.22, 0.09, 0.32), Vector3(-1.25, 1.09, 0.04), _take_sheet)
	var lost := Document.new()
	lost.text = "bowling/lost"
	add_child(lost)
	lost.position = Vector3(1.32, 0.565, 0.0)
	lost.rotation.y = PI
	var scores := Document.new()
	scores.text = "bowling/ivy_scores"
	add_child(scores)
	scores.position = Vector3(0.0, 1.0545, 0.12)
	scores.rotation.y = 0.06


## A shoe shop's foot measure. Slide it to a size and ask.
func _add_gauge() -> void:
	_slide = pivot(GAUGE)
	var marks := BowlingAssembly.new()
	for size: int in range(SMALLEST, LARGEST + 1):
		var z := _mark(size)
		marks.box(Vector3(0.05 if size % 2 else 0.03, 0.001, 0.0016), Vector3(0.075 if size % 2 else 0.085, 0.0006, z), "#23211f r0.6")
		if size % 2 == 1:
			marks.text(str(size), 0.02, Vector3(0.038, 0.001, z), "#23211f r0.6", "bold", Vector3(-90, 0, 0))
	marks.text("YOUR SIZE", 0.017, Vector3(-0.092, 0.001, -0.075), "#d4622a r0.5", "bold", Vector3(-90, 90, 0))
	part(marks.build(), GAUGE)
	rounded(Vector3(0.2, 0.022, 0.012), 0.004, Vector3(0, 0.012, 0), "#d4622a r0.35", _slide)
	rounded(Vector3(0.03, 0.03, 0.02), 0.006, Vector3(0.108, 0.013, 0), "#141416 r0.5", _slide)
	_slide.position.z = GAUGE.z + _mark(_size)
	_station = station("Find your shoe size", "", Vector3(0.28, 0.08, 0.38), GAUGE + Vector3(0, 0.02, 0), GAUGE + Vector3(0, 0.4, 0.2), GAUGE)
	_station.began.connect(_describe)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
		if step != 0 and _size + step >= SMALLEST and _size + step <= LARGEST:
			_size += step
			sound("bowling_dial_click", GAUGE, -8.0)
			create_tween().tween_property(_slide, "position:z", GAUGE.z + _mark(_size), 0.12)
			_describe()
		elif event.is_action_pressed(&"fire") and _station.is_held():
			var player := _station.player
			_station.leave()
			if get_tree().get_nodes_in_group(&"bowling_shoes").is_empty():
				Captions.say(self, "No size %d today." % _size)
			get_tree().call_group(&"bowling_shoes", &"lend", _size, player))


func _mark(size: int) -> float:
	return remap(size, SMALLEST, LARGEST, 0.12, -0.13)


func _describe() -> void:
	_station.say_hint("[A] [D]  Size %d      [Space]  Ask for a pair      [Esc]  Step back" % _size)


func _add_register() -> void:
	var scene := (load("res://art/models/CashRegister_01/CashRegister_01.gltf") as PackedScene).instantiate()
	var body := find_child("CashRegister*", false, false) as Node3D
	_drawer = scene.find_child("*drawer", true, false) as Node3D
	_drawer.get_parent().remove_child(_drawer)
	_drawer.owner = null
	scene.free()
	body.add_child(_drawer)
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_drawer_shut_at = _drawer.position + Vector3(0, 0, -0.17)
	_drawer.position = _drawer_shut_at
	var coins := BowlingAssembly.new()
	coins.cylinder(0.0121, 0.0018, Vector3(0.13, 0.034, 0.2), "#c4c7ca r0.3 m1", Vector3.ZERO, 16)
	coins.cylinder(0.009, 0.0014, Vector3(0.155, 0.034, 0.215), "#c4c7ca r0.3 m1", Vector3.ZERO, 16)
	part(coins.build(), Vector3.ZERO, _drawer)
	var ring := handle("Ring up no sale", Vector3(0.6, 0.6, 0.46), Vector3(-1.72, 1.36, 0.0), func(_player: Player) -> void: pass)
	ring.used.connect(func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		_drawer_out = not _drawer_out
		sound("bowling_register" if _drawer_out else "bowling_drawer", Vector3(-1.66, 1.2, -0.2), -6.0)
		var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_interval(0.28 if _drawer_out else 0.0)
		tween.tween_property(_drawer, "position", _drawer_shut_at + Vector3(0, 0, 0.17 if _drawer_out else 0.0), 0.3)
		tween.tween_callback(func() -> void:
			_busy = false
			ring.prompt = "Shut the drawer" if _drawer_out else "Ring up no sale")
		if _drawer_out:
			Captions.say(self, "A quarter and a dime."))


func _ring() -> void:
	_rings += 1
	sound("bowling_bell", _plunger.position, -4.0)
	var tween := create_tween()
	tween.tween_property(_plunger, "position:y", 1.062, 0.05)
	tween.tween_property(_plunger, "position:y", 1.068, 0.12)
	if _rings == 3: # Somebody heard.
		await get_tree().create_timer(2.6, false).timeout
		sound("bowling_chair", Vector3(1.5, 0.4, -7.0), -6.0)


func _spray() -> void:
	if _mist.emitting:
		return
	_mist.restart()
	sound("bowling_spray", _can.position + Vector3.UP * 0.18, -10.0, randf_range(0.95, 1.05))
	var tween := create_tween()
	tween.tween_property(_can, "rotation:x", 0.22, 0.09)
	tween.tween_interval(0.35)
	tween.tween_property(_can, "rotation:x", 0.0, 0.16)


func _take_sheet(player: Player) -> void:
	var sheet := Held.new(&"scoresheet", "Score sheet", Vector3(0.16, 0.004, 0.26))
	sheet.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0, 0)), Vector3(0.1, -0.17, -0.42))
	var page := BowlingAssembly.new()
	page.box(Vector3(0.26, 0.0008, 0.15), Vector3(0, 0.0005, 0), "#efe8d6 r0.9")
	page.text("THE ELEVENTH FRAME", 0.014, Vector3(0, 0.0015, -0.062), "#1d6b6e r0.7", "bold", Vector3(-90, 0, 0))
	for row: int in 5:
		page.box(Vector3(0.24, 0.0002, 0.0008), Vector3(0, 0.0011, -0.045 + row * 0.027), "#1d6b6e r0.7")
	for column: int in 12:
		page.box(Vector3(0.0008, 0.0002, 0.108), Vector3(-0.12 + (0.05 if column > 0 else 0.0) + maxi(column - 1, 0) * 0.019, 0.0011, 0.009), "#1d6b6e r0.7")
	part(page.build(), Vector3.ZERO, sheet)
	sound("bowling_paper", Vector3(-1.25, 1.1, 0.04), -12.0)
	Hands.of(player).take(sheet)
