extends Prop
## A lathe with a brass bar in it. The lever puts it on the belt.

var running := false

var _chuck: Node3D
var _tool: Node3D
var _speed := 0.0
var _noise: AudioStreamPlayer3D
var _handle: Interactable
var _lever: Node3D


func _ready() -> void:
	remember()
	_chuck = pivot(Vector3(-0.55, 1.12, 0))
	var made := BowlingAssembly.new()
	made.cylinder(0.15, 0.12, Vector3.ZERO, PlantKit.STEEL, Vector3(0, 0, 90))
	for i: int in 3:
		made.box(Vector3(0.08, 0.05, 0.05), Vector3(0.08, cos(i * TAU / 3.0) * 0.07, sin(i * TAU / 3.0) * 0.07), PlantKit.BLACK, Vector3(i * 120, 0, 0))
	made.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.3), Vector2(0.03, 0.34), Vector2(0.045, 0.4), Vector2(0.02, 0.5), Vector2(0.035, 0.62), Vector2(0.045, 0.66), Vector2(0.045, 1.0), Vector2(0, 1.0)], Vector3(0.1, 0, 0), PlantKit.BRASS, Vector3(0, 0, -90))
	part(made.build(), Vector3.ZERO, _chuck)
	_tool = pivot(Vector3(0.1, 1.11, 0.14))
	box(Vector3(0.03, 0.03, 0.2), Vector3.ZERO, PlantKit.STEEL, _tool)
	_lever = pivot(Vector3(-1.1, 1.36, 0.1))
	var stick := BowlingAssembly.new()
	stick.cylinder(0.012, 0.32, Vector3(0, 0.16, 0), PlantKit.STEEL)
	stick.ball(Vector3.ONE * 0.06, Vector3(0, 0.32, 0), "#8a2015 r0.3")
	part(stick.build(), Vector3.ZERO, _lever)
	_noise = loop("loop_plant_drill", Vector3(0, 1, 0), -15.0, 13.0)
	_handle = handle("", Vector3(0.8, 0.7, 0.5), Vector3(-1.0, 1.35, 0.1), func(_player: Player) -> void:
		running = not running
		sound("plant_detent", Vector3(-1.1, 1.3, 0.1), -4.0, 0.8)
		if running and PlantLineShaft.turning(self) < 0.1:
			Captions.say(self, "In gear, but the shaft is still.")
		_show())
	_show()


func capture() -> Variant:
	return running


func restore(state: Variant) -> void:
	running = bool(state)
	_show()


func _show() -> void:
	_handle.prompt = "Stop the lathe" if running else "Start the lathe"
	_lever.rotation.z = 0.45 if running else -0.45


func _process(delta: float) -> void:
	_speed = move_toward(_speed, PlantLineShaft.turning(self) if running else 0.0, delta * 0.8)
	var heard := _speed > 0.02 and PlantKit.is_near(self, 16.0)
	if heard != _noise.playing:
		_noise.playing = heard
	if heard:
		_noise.pitch_scale = 0.3 + 0.35 * _speed
		_chuck.rotate_x(delta * 14.0 * _speed)
		_tool.position.x = 0.1 + 0.22 * sin(Time.get_ticks_msec() * 0.00035)
