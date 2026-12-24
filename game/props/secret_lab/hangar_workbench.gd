class_name LabHangarWorkbench
extends Prop
## The crew's bench: a drill press that turns, a vise that closes, and a pot of coffee
## that has been hot since 1947.

const TOP := 0.92

var _spindle: Node3D
var _levers: Node3D
var _down := 0.0
var _until := 0.0
var _motor: AudioStreamPlayer3D
var _jaw: Node3D
var _bar: Node3D
var _shut := false
var _pour: Interactable
var _brew: MeshInstance3D
var _clock := 0.0


func _ready() -> void:
	remember()
	_spindle = pivot(Vector3(0.62, TOP + 0.44, 0.0))
	var made := BowlingAssembly.new()
	made.cylinder(0.022, 0.16, Vector3(0, 0, 0), LabHangarKit.ALUMINUM, Vector3.ZERO, 16)
	made.lathe([Vector2(0.008, -0.05), Vector2(0.02, -0.03), Vector2(0.026, 0.0), Vector2(0, 0.0)], Vector3(0, -0.08, 0), LabHangarKit.STEEL, Vector3.ZERO, 14)
	made.box(Vector3(0.008, 0.1, 0.003), Vector3(0, -0.17, 0), LabHangarKit.STEEL)
	made.box(Vector3(0.003, 0.1, 0.008), Vector3(0, -0.17, 0), LabHangarKit.STEEL)
	part(made.build(), Vector3.ZERO, _spindle)
	_levers = pivot(Vector3(0.76, TOP + 0.55, 0.02))
	made = BowlingAssembly.new()
	made.cylinder(0.026, 0.05, Vector3.ZERO, LabHangarKit.STEEL, Vector3(0, 0, 90), 16)
	for i: int in 3:
		var way := TAU * i / 3.0
		made.cylinder(0.007, 0.17, Vector3(0.015, cos(way) * 0.085, sin(way) * 0.085), LabHangarKit.STEEL, Vector3(rad_to_deg(way), 0, 0), 8)
		made.ball(Vector3.ONE * 0.034, Vector3(0.015, cos(way) * 0.17, sin(way) * 0.17), LabHangarKit.BAKELITE, Vector3.ZERO, 10)
	part(made.build(), Vector3.ZERO, _levers)
	_motor = loop("loop_plant_drill", Vector3(0.62, TOP + 0.4, 0), -12.0, 12.0)
	handle("Pull the drill down", Vector3(0.34, 0.62, 0.36), Vector3(0.68, TOP + 0.5, 0.05), func(_player: Player) -> void:
		_until = 1.6
		_motor.play())
	_jaw = pivot(Vector3(0.12, TOP + 0.14, 0.27))
	made = BowlingAssembly.new()
	made.rounded(Vector3(0.14, 0.09, 0.045), 0.008, Vector3.ZERO, "#4f5a4e r0.45 m0.3")
	made.cylinder(0.014, 0.13, Vector3(0, -0.02, 0.07), LabHangarKit.STEEL, Vector3(90, 0, 0), 12)
	part(made.build(), Vector3.ZERO, _jaw)
	_bar = pivot(Vector3(0, -0.02, 0.135), _jaw)
	made = BowlingAssembly.new()
	made.cylinder(0.006, 0.2, Vector3.ZERO, LabHangarKit.STEEL, Vector3(0, 0, 90), 8)
	made.ball(Vector3.ONE * 0.02, Vector3(0.1, 0, 0), LabHangarKit.STEEL, Vector3.ZERO, 8)
	made.ball(Vector3.ONE * 0.02, Vector3(-0.1, 0, 0), LabHangarKit.STEEL, Vector3.ZERO, 8)
	part(made.build(), Vector3.ZERO, _bar)
	handle("Turn the vise", Vector3(0.24, 0.22, 0.3), Vector3(0.12, TOP + 0.12, 0.26), func(_player: Player) -> void: _squeeze(not _shut))
	_brew = part(Shapes.sphere(Vector3.ONE * 0.036, Blocks.material("#4a2f1c r0.1"), 10), Vector3(-0.52, TOP + 0.355, 0.02))
	_pour = handle("Pour a cup of coffee", Vector3(0.24, 0.36, 0.24), Vector3(-0.52, TOP + 0.2, 0.02), pour)


func pour(player: Player) -> void:
	var console := LabHangarConsole.on(self)
	if console != null and console.power > 0.12:
		Captions.say(self, "It will not pour. It stays right where it is.", 3.0)
		sound("lab_hangar_splash", Vector3(-0.52, TOP + 0.2, 0), -10.0)
		return
	sound("office80_pour", Vector3(-0.5, TOP + 0.1, 0.1), -6.0)
	var mug := Held.new(&"lab_mug", "Mug of coffee", Vector3(0.1, 0.1, 0.09))
	mug.verb = "Drink"
	mug.data["sips"] = 4
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.03, 0), Vector2(0.038, 0.004), Vector2(0.04, 0.09), Vector2(0.036, 0.09), Vector2(0.035, 0.01), Vector2(0, 0.01)], Vector3.ZERO, "#e9e4d2 r0.25", Vector3.ZERO, 20)
	made.tube([Vector3(0.038, 0.075, 0), Vector3(0.062, 0.07, 0), Vector3(0.064, 0.03, 0), Vector3(0.038, 0.022, 0)], 0.006, "#e9e4d2 r0.25", 6)
	made.text("ANNEX", 0.018, Vector3(0, 0.05, 0.0405), LabHangarKit.MAGENTA, "bold")
	var cup := MeshInstance3D.new()
	cup.mesh = made.build()
	mug.add_child(cup)
	var coffee := cylinder(0.0345, 0.002, Vector3(0, 0.08, 0), "#2a160b r0.12", mug)
	mug.on_use = func(_player: Player) -> void:
		var left := int(mug.data.sips) - 1
		mug.data.sips = left
		Sounds.play(mug, "office80_glug", Vector3.ZERO, -10.0)
		coffee.position.y -= 0.016
		if left <= 0:
			coffee.hide()
			mug.title = "Empty mug"
			mug.verb = ""
		Hands.of(player).describe()
	Hands.of(player).take(mug)


func _squeeze(now: bool) -> void:
	_shut = now
	sound("plant_vise", Vector3(0.12, TOP + 0.1, 0.3), -8.0)
	var turn := create_tween().set_parallel()
	turn.tween_property(_jaw, "position:z", 0.225 if now else 0.27, 0.7)
	turn.tween_property(_bar, "rotation:z", TAU * 2.0 if now else 0.0, 0.7)


func _process(delta: float) -> void:
	if _until <= 0.0 and _down <= 0.0:
		if LabHangarKit.is_near(self, 4.0): # The coffee goes on perking.
			_clock += delta
			_brew.position.y = TOP + 0.35 + maxf(sin(_clock * 5.0), 0.0) * 0.018
		return
	_until -= delta
	_down = move_toward(_down, 1.0 if _until > 0.4 else 0.0, delta * 2.0)
	_spindle.position.y = TOP + 0.44 - _down * 0.1
	_spindle.rotate_y(delta * 40.0)
	_levers.rotation.x = _down * 1.9
	_motor.pitch_scale = 1.0 - _down * 0.12
	if _until <= 0.0 and _down <= 0.0:
		_motor.stop()


func capture() -> Variant:
	return _shut


func restore(state: Variant) -> void:
	_shut = bool(state)
	_jaw.position.z = 0.225 if _shut else 0.27
