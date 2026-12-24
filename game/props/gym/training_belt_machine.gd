extends Prop
## A belt that shakes whoever leans back in it. In 1974 this counted.

const LEVELS: Array[String] = ["Off", "Gentle", "Brisk", "Unwise"]

var level := 0

var _station: PropStation
var _belt: MeshInstance3D
var _dial: Node3D
var _noise: AudioStreamPlayer3D
var _time := 0.0
var _said := false


func _ready() -> void:
	_belt = part(_belt_mesh(), Vector3(0, 0.98, 0.0))
	_dial = pivot(Vector3(0, 1.2, -0.385))
	var knob := BowlingAssembly.new()
	knob.cylinder(0.035, 0.03, Vector3(0, 0, 0.015), "#1c2b4a r0.35", Vector3(90, 0, 0))
	knob.box(Vector3(0.006, 0.03, 0.003), Vector3(0, 0.017, 0.031), "#f2b632 r0.5")
	part(knob.build(), Vector3.ZERO, _dial)
	_noise = loop("loop_gym_training_shaker", Vector3(0, 1.0, -0.3), -6.0, 18.0)
	_station = station("Lean back in the belt", "[W] [S]  Faster, slower      [Esc]  Step out", Vector3(0.6, 1.0, 0.7), Vector3(0, 1.0, 0.1), Vector3(0, 1.62, 0.16), Vector3(0, 1.5, -5))
	_station.began.connect(func() -> void:
		_set_level(maxi(level, 1))
		fact("gym_belt"))
	_station.finished.connect(func() -> void: _set_level(0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"forward"):
			_set_level(mini(level + 1, 3))
		elif event.is_action_pressed(&"back"):
			_set_level(maxi(level - 1, 1)))
	set_process(false)


func _set_level(now: int) -> void:
	if not is_inside_tree():
		return
	if now != level:
		sound("gym_training_lever", Vector3(0, 1.2, -0.38), -8.0)
	level = now
	_dial.rotation.z = -0.8 * level
	set_process(level > 0)
	if level > 0:
		_noise.pitch_scale = [1.0, 0.8, 1.05, 1.4][level]
		if not _noise.playing:
			_noise.play()
		if level == 3 and not _said:
			_said = true
			Captions.say(self, "Everything you own is now slightly to the left.")
	else:
		_noise.stop()
		_belt.position = Vector3(0, 0.98, 0)


func _process(delta: float) -> void:
	_time += delta * [0.0, 52.0, 74.0, 104.0][level]
	var big := level * 0.006
	_belt.position = Vector3(sin(_time) * big * 1.6, 0.98 + sin(_time * 1.3) * big * 0.4, 0)
	var shake := Settings.head_bob
	var eye := Vector3(sin(_time) * big * 0.55, 1.62 + sin(_time * 1.9) * big * 0.4, 0.16) if shake else Vector3(0, 1.62, 0.16)
	_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(-0.02, 0, sin(_time) * big * 0.5 if shake else 0.0)), eye))


## A wide canvas belt from the motor, round the back of whoever stands there.
func _belt_mesh() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skin := Blocks.paint("#e4572e r0.75").duplicate() as StandardMaterial3D
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(skin)
	var path: Array[Vector2] = [Vector2(-0.13, -0.3), Vector2(-0.24, 0.0)]
	for i: int in 13:
		var turn := PI + PI * i / 12.0
		path.append(Vector2(cos(turn) * 0.26, 0.14 - sin(turn) * 0.24))
	path.append_array([Vector2(0.24, 0.0), Vector2(0.13, -0.3)] as Array[Vector2])
	for i: int in path.size() - 1:
		var along := (path[i + 1] - path[i]).normalized()
		var normal := Vector3(along.y, 0, -along.x)
		for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var spot := path[i + step.x]
			tool.set_normal(normal)
			tool.add_vertex(Vector3(spot.x, 0.055 if step.y == 1 else -0.055, spot.y))
	return tool.commit()
