extends LabFilesInside
## A sash window, packed upright. It looks out on somewhere that is not here.

const PANE := Vector2(0.6, 0.62)

var is_up := false
var _sash: Node3D
var _air: AudioStreamPlayer3D
var _view: ShaderMaterial
var _lift: Interactable


func fill() -> void:
	straw(20, 0.03)
	var frame := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		frame.rounded(Vector3(0.06, 0.76, 0.1), 0.006, Vector3(side * (PANE.x / 2 + 0.02), 0.42, -0.05), "#e6e0cc r0.5")
		frame.rounded(Vector3(PANE.x + 0.1, 0.06, 0.1), 0.006, Vector3(0, 0.42 + side * 0.355, -0.05), "#e6e0cc r0.5")
	frame.rounded(Vector3(PANE.x + 0.16, 0.025, 0.16), 0.006, Vector3(0, 0.075, -0.02), "#e6e0cc r0.5")
	crate.part(frame.build(), Vector3.ZERO, self)
	_view = ShaderMaterial.new()
	_view.shader = load("res://game/props/secret_lab/files_elsewhere.gdshader") as Shader
	var quad := QuadMesh.new()
	quad.size = PANE + Vector2(0.02, 0.06)
	quad.material = _view
	crate.part(quad, Vector3(0, 0.42, -0.09), self)
	_sash = crate.pivot(Vector3(0, 0.1, -0.035), self)
	var bars := BowlingAssembly.new()
	for y: float in [0.0, 0.32]:
		bars.box(Vector3(PANE.x, 0.03, 0.022), Vector3(0, y, 0), "#efe9d6 r0.5")
	for x: float in [-0.285, 0.0, 0.285]:
		bars.box(Vector3(0.03 if x != 0.0 else 0.016, 0.32, 0.022), Vector3(x, 0.16, 0), "#efe9d6 r0.5")
	bars.tube([Vector3(-0.05, 0.004, 0.012), Vector3(-0.05, 0.004, 0.028), Vector3(0.05, 0.004, 0.028), Vector3(0.05, 0.004, 0.012)], 0.004, "#b08d4a r0.35 m0.85")
	crate.part(bars.build(), Vector3.ZERO, _sash)
	var top := BowlingAssembly.new()
	for y: float in [0.42, 0.72]:
		top.box(Vector3(PANE.x, 0.028, 0.02), Vector3(0, y, -0.065), "#efe9d6 r0.5")
	for x: float in [-0.285, 0.0, 0.285]:
		top.box(Vector3(0.03 if x != 0.0 else 0.016, 0.32, 0.02), Vector3(x, 0.57, -0.065), "#efe9d6 r0.5")
	crate.part(top.build(), Vector3.ZERO, self)
	_air = crate.loop("loop_lab_files_elsewhere", Vector3(0, 0.3, 0), -8.0, 7.0, self)
	_lift = use("Raise the window", Vector3(0.62, 0.36, 0.08), Vector3(0, 0.24, 0.0), func(_player: Player) -> void:
		is_up = not is_up
		hear("lab_files_sash", -7.0, 1.0 if is_up else 0.92)
		_show(false)
		if is_up:
			tell("Cool air, and grass, or something like it. A long way off, somebody has left a light on."))
	_lift.name = "Sash"
	_show()


func _show(instant := true) -> void:
	_lift.prompt = "Shut the window" if is_up else "Raise the window"
	_view.set_shader_parameter("raised", 1.0 if is_up else 0.0)
	var y := 0.36 if is_up else 0.1
	if instant:
		_sash.position.y = y
	else:
		create_tween().tween_property(_sash, "position:y", y, 0.7).set_trans(Tween.TRANS_SINE)


func _process(_delta: float) -> void:
	var on := is_up and is_seen(6.0)
	if on != _air.playing:
		_air.playing = on


func reach(on: bool) -> void:
	super(on)
	if not on and _air != null:
		_air.stop()


func capture() -> Variant:
	return is_up


func restore(state: Variant) -> void:
	is_up = bool(state)
	_show()
