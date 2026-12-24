class_name RomeHeavensHoist
extends Prop
## The gods' chair: a gilt seat in a canvas cloud, let down over the stage when a play needed
## saving. This one still goes up, as far as the stars. The body waits by the windlass.

const HIGH := 1.75
const SECONDS := 6.0

var rides := 0

var _car: Node3D
var _ropes: Array[MeshInstance3D] = []
var _seat: PierSeat
var _sound: AudioStreamPlayer3D
var _weight: Node3D
var _up := 0.0
var _goal := 0.0


func _ready() -> void:
	process_priority = -2
	_car = pivot(Vector3.ZERO)
	_build_car()
	_weight = pivot(Vector3(-0.95, 3.0, -0.3))
	part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.26), Vector2(0.12, -0.25), Vector2(0.15, -0.06), Vector2(0.11, 0.1), Vector2(0.03, 0.16), Vector2(0.05, 0.2), Vector2(0, 0.2)]), Blocks.material("rome_canvas")), Vector3.ZERO, _weight)
	cylinder(0.009, 2.6, Vector3(0, 1.45, 0), "#9a835c r0.95", _weight)
	var mount := pivot(Vector3.ZERO, _car)
	mount.rotation.y = PI
	_seat = PierSeat.add(self, "Sit where the gods sit", "Space goes up and down     Mouse looks round     Esc gets off", Vector3(0.95, 1.1, 0.8), Vector3(0, 0.8, 0.35), mount, Vector3(0, 1.32, -0.05))
	_seat.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			_send(_goal < 0.5))
	_seat.began.connect(func() -> void: _send(true))
	_seat.finished.connect(func() -> void: _send(false))
	_sound = loop("loop_rome_heavens_winch", Vector3(0, 1.5, 0), -9.0)
	remember()
	_place()
	set_process(false)


func height() -> float:
	return _up


func _send(up: bool) -> void:
	_goal = 1.0 if up else 0.0
	set_process(true)
	if not _sound.playing:
		_sound.play()


func _process(delta: float) -> void:
	_up = move_toward(_up, _goal, delta / SECONDS)
	_place()
	if _up == _goal:
		_sound.stop()
		sound("rome_heavens_thunk", Vector3(0, 0.4 + _up * HIGH, 0), -8.0)
		set_process(false)
		if _goal > 0.5:
			rides += 1
			if rides == 1:
				Captions.say(self, "From up here everybody looks constant.", 4.0)


func _place() -> void:
	var y := smoothstep(0.0, 1.0, _up) * HIGH
	_car.position.y = y
	_weight.position.y = 3.0 - y
	for rope: MeshInstance3D in _ropes:
		var long := 5.1 - y - 1.0
		rope.scale.y = long
		rope.position.y = y + 1.0 + long / 2.0


func capture() -> Dictionary:
	return {"rides": rides}


func restore(state: Dictionary) -> void:
	rides = int(state.get("rides", rides))


func _build_car() -> void:
	var cloud := ShaderMaterial.new()
	cloud.shader = load("res://game/props/rome/heavens_cloud.gdshader") as Shader
	cloud.set_shader_parameter(&"low", Color("a8a9b5"))
	cloud.set_shader_parameter(&"high", Color("f2ead8"))
	box(Vector3(0.95, 0.07, 0.8), Vector3(0, 0.1, 0), "rome_timber_moving", _car)
	for side: int in 3: # Cut-out clouds round the front and both ends.
		for layer: int in 2:
			var wide := (1.15 if side == 0 else 0.95) + 0.2 * layer
			var outline := PackedVector2Array()
			for i: int in 25:
				var u := i / 24.0
				outline.append(Vector2((u - 0.5) * wide, 0.13 + sqrt(maxf(sin(PI * u), 0.0)) * (0.13 + 0.09 * absf(sin(PI * u * 4 + layer + side))) - layer * 0.09))
			outline.append(Vector2(wide * 0.46, -0.06))
			outline.append(Vector2(-wide * 0.46, -0.06))
			var out := 0.43 + 0.05 * layer
			var at: Vector3 = [Vector3(0, 0.09, out), Vector3(out + 0.08, 0.09, 0), Vector3(-out - 0.08, 0.09, 0)][side]
			part(Shapes.prism(outline, 0.018, cloud), at, _car).rotation.y = [0.0, PI / 2.0, -PI / 2.0][side]
	const GILT := "#b8923f r0.35 m0.9"
	rounded(Vector3(0.6, 0.07, 0.5), 0.03, Vector3(0, 0.52, -0.06), "rome_crimson", _car)
	box(Vector3(0.62, 0.05, 0.52), Vector3(0, 0.46, -0.06), GILT, _car)
	rounded(Vector3(0.5, 0.55, 0.05), 0.02, Vector3(0, 0.9, -0.31), "rome_crimson", _car)
	for x: float in [-0.29, 0.29]:
		box(Vector3(0.05, 0.36, 0.05), Vector3(x, 0.28, 0.16), GILT, _car)
		box(Vector3(0.05, 1.1, 0.05), Vector3(x, 0.66, -0.32), GILT, _car)
		box(Vector3(0.05, 0.04, 0.46), Vector3(x, 0.76, -0.1), GILT, _car)
		ball(0.045, Vector3(x, 1.24, -0.32), GILT, _car)
	for i: int in 9: # A sunburst over the head.
		var angle := deg_to_rad(-80.0 + 20.0 * i)
		var ray := box(Vector3(0.022, 0.2 + 0.07 * (i % 2), 0.012), Vector3(sin(angle) * 0.2, 1.2 + cos(angle) * 0.2, -0.32), GILT, _car)
		ray.rotation.z = -angle
	RomeHeavensKit.merge(_car)
	for x: float in [-0.44, 0.44]:
		for z: float in [-0.34, 0.34]:
			_ropes.append(cylinder(0.009, 1.0, Vector3(x, 2, z), "#9a835c r0.95"))
			RomeHeavensKit.bar(self, Vector3(x, 0.13, z), Vector3(x, 1.02, z), Vector2(0.014, 0.014), "#34322f r0.6 m0.6", _car)
