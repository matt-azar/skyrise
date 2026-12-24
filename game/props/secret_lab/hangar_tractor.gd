class_name LabHangarTractor
extends Prop
## The tow tractor. It sits in its place with a flat battery and a new one on order,
## but the engine, the lamps and the horn all work.

var is_running := false
var lamps_on := false

var _engine: AudioStreamPlayer3D
var _wheel: Node3D
var _shell: Node3D
var _needles: Array[Node3D] = []
var _lights: Array[MeshInstance3D] = []
var _rev := 0.0
var _starter: Interactable
var _switch: Interactable
var _puffs: Array[MeshInstance3D] = []
var _clock := 0.0


func _ready() -> void:
	remember()
	_shell = pivot(Vector3.ZERO)
	LabHangarKit.faces(_shell, [["dash", Vector2(0.36, 0.16), Vector3(0, 1.002, 0.192), Vector3(-25, 180, 0)]])
	var dash := pivot(Vector3(0, 1.002, 0.192), _shell)
	dash.rotation_degrees = Vector3(-25, 180, 0)
	_needles = [LabHangarKit.needle(dash, Vector2(-0.11, 0), 0.06), LabHangarKit.needle(dash, Vector2(0.02, 0), 0.06)]
	_starter = handle("Start the engine", Vector3(0.07, 0.07, 0.07), Vector3(0.13, -0.045, 0.02), func(_player: Player) -> void: _start(not is_running), dash)
	_switch = handle("Turn on the headlamps", Vector3(0.07, 0.07, 0.07), Vector3(0.13, 0.035, 0.02), func(_player: Player) -> void:
		sound("switch", Vector3(0, 1, 0.3), -8.0)
		_shine(not lamps_on), dash)
	for y: float in [-0.045, 0.035]:
		cylinder(0.012, 0.03, Vector3(0.13, y - 0.005, 0.012), LabHangarKit.BAKELITE, dash).rotation.x = PI / 2.0
	_wheel = pivot(Vector3(0, 1.06, 0.03))
	_wheel.rotation_degrees.x = -128.0
	var rim := BowlingAssembly.new()
	var ring: Array[Vector3] = []
	for i: int in 25:
		ring.append(Vector3(cos(TAU * i / 24.0) * 0.19, sin(TAU * i / 24.0) * 0.19, 0))
	rim.tube(ring, 0.013, LabHangarKit.BAKELITE, 8)
	for i: int in 3:
		rim.box(Vector3(0.022, 0.19, 0.008), Vector3(sin(TAU * i / 3.0) * 0.095, cos(TAU * i / 3.0) * 0.095, -0.01), LabHangarKit.STEEL, Vector3(0, 0, -120.0 * i))
	rim.cylinder(0.035, 0.03, Vector3(0, 0, 0), LabHangarKit.BAKELITE, Vector3(90, 0, 0), 16)
	part(rim.build(), Vector3.ZERO, _wheel)
	handle("Sound the horn", Vector3(0.12, 0.12, 0.08), Vector3(0, 0, 0.02), func(_player: Player) -> void: sound("lab_hangar_honk", Vector3(0, 0.8, 0.9)), _wheel)
	for x: float in [-0.3, 0.3]:
		_lights.append(cylinder(0.075, 0.012, Vector3(x, 0.8, 1.03), "#d8d2bd r0.2"))
		_lights[-1].rotation.x = PI / 2.0
	for i: int in 3:
		_puffs.append(part(Shapes.sphere(Vector3.ONE * 0.1, Blocks.material("#8a8780 r1 a0.35"), 10), Vector3(0.36, 1.25, 0.7)))
		_puffs[-1].hide()
	_engine = loop("loop_lab_hangar_engine", Vector3(0, 0.7, 0.7), -10.0, 22.0)
	_label()


func capture() -> Variant:
	return {"lamps": lamps_on}


func restore(state: Variant) -> void:
	_shine(bool(state.get("lamps", false)))


func _label() -> void:
	_starter.prompt = "Stop the engine" if is_running else "Start the engine"
	_switch.prompt = "Turn %s the headlamps" % ("off" if lamps_on else "on")


func _shine(now: bool) -> void:
	lamps_on = now
	for one: MeshInstance3D in _lights:
		one.material_override = Blocks.material("#fff0c8 g3") if now else null
	_label()


func _start(now: bool) -> void:
	is_running = now
	if now:
		sound("lab_hangar_starter", Vector3(0, 0.7, 0.6), -4.0)
		get_tree().create_timer(0.85, false).timeout.connect(func() -> void:
			if is_running:
				_engine.play())
	else:
		_engine.stop()
		sound("lab_hangar_thump", Vector3(0, 0.7, 0.6), -12.0)
	_label()


func _process(delta: float) -> void:
	_rev = move_toward(_rev, 1.0 if is_running else 0.0, delta * 1.2)
	if _rev <= 0.0:
		if _puffs[0].visible:
			for puff: MeshInstance3D in _puffs:
				puff.hide()
		return
	if not LabHangarKit.is_near(self, 22.0): # It runs dry when nobody is about.
		_start(false)
	_clock += delta
	_shell.position.y = sin(_clock * 71.0) * 0.0012 * _rev
	_wheel.rotation.z = sin(_clock * 53.0) * 0.006 * _rev
	LabHangarKit.point(_needles[0], 0.55 * _rev + sin(_clock * 9.0) * 0.02)
	LabHangarKit.point(_needles[1], 0.6 * _rev + sin(_clock * 13.0) * 0.015)
	for i: int in 3:
		var age := fposmod(_clock * 0.8 + i / 3.0, 1.0)
		_puffs[i].visible = is_running
		_puffs[i].position = Vector3(0.36 + sin(i + _clock) * 0.05, 1.27 + age * 0.8, 0.7 - age * 0.15)
		_puffs[i].scale = Vector3.ONE * (0.5 + age * 2.0) * (1.0 - age * age)
