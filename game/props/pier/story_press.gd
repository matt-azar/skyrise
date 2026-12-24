extends Prop
## A penny press. Choose one of four pictures, turn the handle, keep the penny.

const NAMES: Array[String] = ["The horse", "The wheel", "The Nor'easter", "A gull"]
const TURNS := 3.0
const TRAY := Vector3(0, 0.722, 0.27)
const PENNY := Vector2(0.052, 0.0325)

var picked := 0
var waiting := -1

var _station: PropStation
var _crank := MutoscopeCrank.new()
var _arm: Node3D
var _rolls: Array[Node3D] = []
var _frame: Node3D
var _samples: Array[Vector3] = []
var _dropped: MeshInstance3D
var _take: Interactable
var _done := 0.0
var _tooth := 0

static var _copper: StandardMaterial3D


func _ready() -> void:
	remember()
	var art := BowlingAssembly.new()
	art.text("A PENNY TO KEEP", 0.055, Vector3(0, 1.81, -0.118), "#e2d2aa r0.7", "sign")
	art.text("THE PENNY IS ON US", 0.024, Vector3(0, 0.8, 0.2215), "#e2d2aa r0.7", "sign")
	art.text("TURN", 0.08, Vector3(0, 0.5, 0.2215), "#e2d2aa r0.7", "sign")
	art.box(Vector3(0.58, 0.29, 0.004), Vector3(0, 1.615, -0.119), "#2a1c12 r0.8")
	part(art.build(), Vector3.ZERO)
	for i: int in 4:
		var at := Vector3(-0.14 + 0.28 * (i % 2), 1.683 - 0.137 * (i / 2), -0.113)
		_samples.append(at)
		part(penny_mesh(i, Vector2(0.19, 0.119)), at).rotation.x = PI / 2.0
	_frame = pivot(Vector3.ZERO)
	var ring: Array[Vector3] = []
	for i: int in 33:
		ring.append(Vector3(cos(TAU * i / 32.0) * 0.1, sin(TAU * i / 32.0) * 0.064, 0.004))
	tube(ring, 0.004, "#ffcf86 r0.3 g1.6", _frame)
	for y: float in [1.1, 1.2]:
		var roll := pivot(Vector3(0, y, 0.0))
		var drum := BowlingAssembly.new()
		drum.cylinder(0.049, 0.24, Vector3.ZERO, "#8c8d88 r0.25 m0.9", Vector3(0, 0, 90), 28)
		for i: int in 14: # Teeth of its gear
			drum.box(Vector3(0.02, 0.014, 0.012), Basis(Vector3.RIGHT, TAU * i / 14.0) * Vector3(0.235, 0.05, 0), "#6d6f6c r0.4 m0.7", Vector3(360.0 * i / 14.0, 0, 0))
		drum.cylinder(0.046, 0.018, Vector3(0.235, 0, 0), "#6d6f6c r0.4 m0.7", Vector3(0, 0, 90), 20)
		part(drum.build(), Vector3.ZERO, roll)
		_rolls.append(roll)
	_arm = pivot(Vector3(0.3, 1.1, 0))
	var handle_ := BowlingAssembly.new()
	handle_.cylinder(0.014, 0.12, Vector3(0.0, 0, 0), "#6d6f6c r0.4 m0.7", Vector3(0, 0, 90))
	handle_.rounded(Vector3(0.018, 0.2, 0.03), 0.007, Vector3(0.06, 0.08, 0), "#7a4a33 r0.6 m0.4")
	handle_.cylinder(0.018, 0.1, Vector3(0.115, 0.165, 0), "#5f4429 r0.6", Vector3(0, 0, 90))
	part(handle_.build(), Vector3.ZERO, _arm)
	_dropped = part(penny_mesh(0, PENNY), TRAY)
	_take = handle("Take the penny", Vector3(0.22, 0.12, 0.14), TRAY, func(player: Player) -> void:
		if waiting >= 0:
			Hands.of(player).take(_penny(waiting))
			sound("pier_story_coin", TRAY, -10.0, 1.3)
			waiting = -1
			_show())
	_station = station("Press a penny", "[A] [D]  Picture      [W]  Turn the handle      [Esc]  Leave", Vector3(0.66, 0.9, 0.36), Vector3(0, 1.4, 0.02), Vector3(0.05, 1.6, 0.98), Vector3(0.03, 1.4, 0))
	_station.field_of_view = 58.0
	_station.began.connect(func() -> void: set_process(true))
	_station.finished.connect(func() -> void:
		_crank.let_go()
		set_process(false))
	_station.pressed.connect(func(event: InputEvent) -> void:
		_crank.feel(event)
		if event.is_action_pressed(&"left"):
			pick(picked - 1)
		elif event.is_action_pressed(&"right"):
			pick(picked + 1))
	set_process(false)
	_show()
	PierStoryModels.fade(self, 12.0)


func capture() -> Variant:
	return {"picked": picked, "waiting": waiting}


func restore(state: Variant) -> void:
	picked = int(state["picked"])
	waiting = int(state["waiting"])
	_show()


## An oval of copper with one of the four pictures on both sides, lying flat.
static func penny_mesh(design: int, size: Vector2) -> Mesh:
	if _copper == null:
		_copper = StandardMaterial3D.new()
		_copper.albedo_texture = load("res://art/textures/pier_story/pennies.webp")
		_copper.metallic = 0.55
		_copper.roughness = 0.38
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	@warning_ignore("integer_division")
	var middle := Vector2(256 + design % 2 * 512, 160 + design / 2 * 320)
	var thick := size.x * 0.018
	const SIDES := 32
	for i: int in SIDES:
		var a := Vector2.from_angle(TAU * i / SIDES)
		var c := Vector2.from_angle(TAU * (i + 1) / SIDES)
		for up: float in [1.0, -1.0]:
			for spoke: Vector2 in ([Vector2.ZERO, a, c] if up > 0.0 else [Vector2.ZERO, c, a]) as Array[Vector2]:
				tool.set_normal(Vector3.UP * up)
				tool.set_uv((middle + Vector2(spoke.x * up, spoke.y) * Vector2(222, 132)) / Vector2(1024, 640))
				tool.add_vertex(Vector3(spoke.x * size.x / 2.0, thick * up, spoke.y * size.y / 2.0))
		for corner: Array in [[a, 1.0], [a, -1.0], [c, -1.0], [a, 1.0], [c, -1.0], [c, 1.0]]:
			var spoke: Vector2 = corner[0]
			tool.set_normal(Vector3(spoke.x, 0, spoke.y))
			tool.set_uv((middle + spoke * Vector2(222, 132)) / Vector2(1024, 640))
			tool.add_vertex(Vector3(spoke.x * size.x / 2.0, thick * float(corner[1]), spoke.y * size.y / 2.0))
	var made := tool.commit()
	made.surface_set_material(0, _copper)
	return made


func _penny(design: int) -> Held:
	var held := Held.new(&"pier_penny", "Pressed penny: " + NAMES[design].to_lower(), Vector3(0.055, 0.005, 0.035))
	held.data["design"] = design
	var body := MeshInstance3D.new()
	body.mesh = penny_mesh(design, PENNY)
	held.add_child(body)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.05, -0.06, -0.17))
	held.verb = "Turn it over"
	held.on_use = func(_by: Player) -> void:
		var tween := held.create_tween()
		tween.tween_property(body, "rotation:z", body.rotation.z + PI, 0.35).set_trans(Tween.TRANS_SINE)
	return held


func pick(to: int) -> void:
	if _done > 0.1: # The penny is already between the rolls.
		return
	picked = posmod(to, 4)
	sound("click", _samples[picked], -12.0)
	_show()
	_tell()


func _show() -> void:
	_frame.position = _samples[picked]
	_dropped.visible = waiting >= 0
	if waiting >= 0:
		_dropped.mesh = penny_mesh(waiting, PENNY)
	PierStoryModels.allow(_take, waiting >= 0)


func _tell() -> void:
	_station.say_hint(NAMES[picked] + "      [A] [D]  Picture      [W]  Turn the handle      [Esc]  Leave")


func _process(delta: float) -> void:
	_crank.turn(delta)
	_arm.rotation.x = _crank.angle
	_rolls[0].rotation.x = _crank.angle
	_rolls[1].rotation.x = -_crank.angle + TAU / 28.0
	if waiting >= 0:
		return
	_done = maxf(_done + _crank.speed * delta / TAU, 0.0)
	if int(_done * 6.0) != _tooth:
		_tooth = int(_done * 6.0)
		sound("pier_story_ratchet", Vector3(0.2, 1.1, 0), -12.0, 0.8)
	if _done >= TURNS:
		_done = 0.0
		waiting = picked
		sound("pier_story_press", Vector3(0, 1.1, 0), -4.0)
		_show()
		_dropped.position = Vector3(0, 1.06, 0.06)
		var fall := create_tween()
		fall.tween_property(_dropped, "position", TRAY, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_callback(sound.bind("pier_story_coin", TRAY, -6.0))
		_station.say_hint("Your penny is in the tray      [Esc]  Leave")
		fact("pier_penny")
