class_name Projector
extends Prop
## The projector in the booth. Hang a reel on the arm, thread the film, start
## the motor and strike the lamp, in any order the player likes.
##
## It faces +Z, toward the screen. The operator works at its +X side.

const TOP := Vector3(0.2, 1.86, -0.14)
const BOTTOM := Vector3(0.2, 0.62, -0.14)
const LENS := Vector3(0, 1.5, 0.42)
## Where the film goes, as [z, y] on the machine's side.
const PATH: Array[Vector2] = [
	Vector2(0.09, 1.72), Vector2(0.2, 1.67), Vector2(0.27, 1.55), Vector2(0.27, 1.42), Vector2(0.16, 1.3), Vector2(0.24, 1.17), Vector2(0.06, 1.0),
]
const SIDE := 0.205

var _theater: Theater
var _spindle: Interactable
var _body: Interactable
var _carried := ""
var _gate: ThreadStation
var _lamp_lever: Interactable
var _motor_lever: Interactable
var _lamp_arm: Node3D
var _motor_arm: Node3D
var _top: Node3D
var _bottom: Node3D
var _strip: MeshInstance3D
var _window: StandardMaterial3D
var _hum: AudioStreamPlayer3D
var _beam: ShaderMaterial
var _beam_mesh: MeshInstance3D
var _work: OmniLight3D


func _ready() -> void:
	_build()
	_hum = loop("loop_projector", Vector3(0, 1.3, 0), -6.0, 11.0)
	Blocks.light_from_probes(self)
	FloorManager.when_complete(_setup)


func _setup() -> void:
	_theater = Theater.of(self)
	if _theater == null:
		return
	_theater.changed.connect(_update)
	_build_beam()
	_update()


func _build() -> void:
	_spindle = handle("", Vector3(0.12, 0.4, 0.4), TOP, _use_spindle)
	# With a can in hand and no film on the machine, any part of it will do.
	_body = handle("", Vector3(0.56, 2.05, 1.05), Vector3(0, 1.04, -0.12), _use_spindle)
	_gate = ThreadStation.new()
	_gate.name = "Gate"
	_gate.position = Vector3(SIDE, 1.38, 0.17)
	_gate.rotation.y = PI / 2.0
	_gate.points = PATH.map(func(at: Vector2) -> Vector3: return Vector3(-(at.x - 0.17), at.y - 1.38, 0.03))
	add_child(_gate)
	_gate.threaded.connect(func() -> void:
		_theater.thread()
		if not _theater.motor_on:
			Captions.say(self, "Threaded. Start the motor, then strike the lamp."))
	_strip = MeshInstance3D.new()
	add_child(_strip)
	_top = Reels.spool(1.0)
	_bottom = Reels.spool(0.0)
	for spool: Node3D in [_top, _bottom]:
		spool.rotation.y = PI / 2.0
		add_child(spool)
	_top.position = TOP
	_bottom.position = BOTTOM
	for at: Vector2 in PATH: # Sprockets and rollers.
		var roller := cylinder(0.028, 0.05, Vector3(SIDE + 0.02, at.y, at.x), "chrome")
		roller.rotation.z = PI / 2.0
	_window = StandardMaterial3D.new()
	_window.albedo_color = Color(0.2, 0.06, 0.02)
	_window.emission_enabled = true
	_window.emission = Color(1.0, 0.55, 0.2)
	_window.emission_energy_multiplier = 0.0
	var pane := box(Vector3(0.005, 0.07, 0.1), Vector3(0.252, 1.55, -0.32), "metal")
	(pane.mesh as BoxMesh).material = _window
	_lamp_arm = _lever(Vector3(0.25, 1.32, -0.36))
	_lamp_lever = handle("", Vector3(0.14, 0.2, 0.14), Vector3(0.28, 1.32, -0.36), func(_by: Player) -> void: _use_lamp())
	_label("LAMP", Vector3(0.253, 1.215, -0.36))
	_motor_arm = _lever(Vector3(0.205, 0.9, 0.2))
	_motor_lever = handle("", Vector3(0.14, 0.2, 0.14), Vector3(0.24, 0.9, 0.2), func(_by: Player) -> void: _use_motor())
	_label("MOTOR", Vector3(0.208, 0.795, 0.2))
	_work = lamp(Vector3(0.7, 1.9, 0.0), Color(1.0, 0.8, 0.55), 0.9, 2.6)


func _lever(at: Vector3) -> Node3D:
	var arm := pivot(at)
	var boss := cylinder(0.028, 0.03, Vector3(0.01, 0, 0), "metal_dark", arm)
	boss.rotation.z = PI / 2.0
	box(Vector3(0.012, 0.11, 0.014), Vector3(0.02, 0.055, 0), "chrome", arm)
	ball(0.017, Vector3(0.02, 0.115, 0), "#8d1414 r0.3", arm)
	return arm


func _label(text: String, at: Vector3) -> void:
	words(text, 0.022, at, Color(0.85, 0.78, 0.6), "sign").rotation.y = PI / 2.0


## A pyramid of light from the lens to the edges of the screen.
func _build_beam() -> void:
	var tip := LENS + Vector3(0, 0, 0.12)
	var corners: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(to_local(_theater.to_global(
				Vector3(corner.x * Theater.WIDE / 2.0, Theater.MIDDLE + corner.y * Theater.TALL / 2.0, 0.1))))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer: float in [1.0, 0.72, 0.44, 0.2]: # Nested, so the middle is brightest.
		var middle := (corners[0] + corners[2]) / 2.0
		for i: int in 4:
			for corner: Array in [[tip, 0.0], [middle.lerp(corners[i], layer), 1.0], [middle.lerp(corners[(i + 1) % 4], layer), 1.0]]:
				tool.set_uv(Vector2(corner[1], 0))
				tool.add_vertex(corner[0])
	_beam = ShaderMaterial.new()
	_beam.shader = load("res://game/theater/beam.gdshader")
	tool.set_material(_beam)
	_beam.set_shader_parameter(&"along", (_theater.to_global(Vector3.UP * Theater.MIDDLE) - to_global(tip)).normalized())
	_beam_mesh = part(tool.commit(), Vector3.ZERO)
	_beam_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	if _theater == null:
		return
	if Reels.carried(self) != _carried:
		_label_reels()
	var glow := _theater.beam()
	_window.emission_energy_multiplier = 5.0 if _theater.lamp_on else 0.0
	_beam_mesh.visible = glow > 0.004
	_beam.set_shader_parameter(&"strength", glow)
	if _beam_mesh.visible:
		_theater.shade(to_global(LENS))
	_lamp_arm.rotation.x = lerp_angle(_lamp_arm.rotation.x, 0.6 if _theater.lamp_on else -0.6, 1.0 - exp(-14.0 * delta))
	_motor_arm.rotation.x = lerp_angle(_motor_arm.rotation.x, 0.6 if _theater.motor_on else -0.6, 1.0 - exp(-14.0 * delta))
	if not _theater.motor_on:
		return
	var along := clampf(_theater.film.at / maxf(_theater.film.length(), 1.0), 0.0, 1.0) if _theater.film.live == null else 0.5
	if _theater.threaded:
		_top.rotate_object_local(Vector3.BACK, -delta * lerpf(1.4, 5.0, along))
		Reels.fill(_top, 1.0 - along)
		Reels.fill(_bottom, along)
	_bottom.rotate_object_local(Vector3.BACK, -delta * (lerpf(5.0, 1.4, along) if not _theater.finished else 9.0))


func _use_spindle(player: Player) -> void:
	var carried := Reels.carried(self)
	if not _theater.reel.is_empty():
		if _theater.motor_on:
			Captions.say(self, "Stop the motor first.")
			return
		var was := _theater.unmount()
		if not carried.is_empty():
			Hands.of(player).discard()
			_theater.mount(carried)
		Hands.of(player).take(Reels.held(was))
	elif not carried.is_empty():
		Hands.of(player).discard()
		_theater.mount(carried)
		Captions.say(self, "The reel is on. Now thread the film past the rollers.")
	else:
		Captions.say(self, "The arm is empty. The film cans are on the rack.")
		return
	sound("film_can", TOP, -8.0)
	fact("projector_reel")


func _use_lamp() -> void:
	_theater.set_lamp(not _theater.lamp_on)
	sound("lamp_strike" if _theater.lamp_on else "switch", Vector3(0.2, 1.4, -0.3), -8.0)
	if _theater.lamp_on and not _theater.curtains_open:
		Captions.say(self, "The curtain is still closed. Its switch is on the wall.")


func _use_motor() -> void:
	sound("switch", Vector3(0.2, 0.9, 0.2), -6.0)
	if _theater.motor_on:
		_theater.stop()
		return
	if not _theater.start():
		Captions.say(self, "There is no film in the gate." if _theater.reel.is_empty() else "The film still has to be threaded.")
	elif not _theater.lamp_on:
		Captions.say(self, "The film is running dark. Strike the lamp.")
	else:
		fact("projector_run:" + _theater.reel)


func _update() -> void:
	var has_reel := not _theater.reel.is_empty()
	_top.visible = has_reel
	_label_reels()
	_gate.enabled = has_reel and not _theater.threaded
	_gate.collision_layer = Interactable.LAYER if _gate.enabled else 0 # Or it hides what is behind it.
	_strip.visible = has_reel and _theater.threaded
	_lamp_lever.prompt = "Put out the lamp" if _theater.lamp_on else "Strike the lamp"
	_motor_lever.prompt = "Stop the motor" if _theater.motor_on else "Start the motor"
	if _strip.visible:
		var path: Array[Vector3] = [Vector3(SIDE + 0.03, 1.74, -0.06)]
		for at: Vector2 in PATH:
			path.append(Vector3(SIDE + 0.03, at.y, at.x + 0.02))
		path.append(Vector3(SIDE + 0.03, 0.74, -0.08))
		_strip.mesh = ribbon(path)
	else:
		Reels.fill(_top, 1.0)
		Reels.fill(_bottom, 0.0)
	if _theater.motor_on != _hum.playing:
		if _theater.motor_on:
			_hum.play()
		else:
			_hum.stop()


func _label_reels() -> void:
	_carried = Reels.carried(self)
	var on := _theater.reel
	var title := Theater.reel_title(_carried) if not _carried.is_empty() else ""
	if on.is_empty():
		_spindle.prompt = "Hang a reel" if title.is_empty() else "Put on " + title
	else:
		_spindle.prompt = "Take off " + Theater.reel_title(on) if title.is_empty() else "Change to " + title
	_body.prompt = _spindle.prompt
	_body.enabled = on.is_empty() and not title.is_empty()
	_body.collision_layer = Interactable.LAYER if _body.enabled else 0


## A strip of film along points on the machine's side, seen edge on.
static func ribbon(path: Array[Vector3]) -> Mesh:
	return Shapes.tube(PackedVector3Array(path), 0.006, Blocks.material("#1d130c r0.25"), 6)
