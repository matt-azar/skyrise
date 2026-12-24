class_name GulperEel
extends DeepAnimal
## A pink light at the end of a long tail. The other end is a mouth.

const SIZE := 1.45

var _flesh: ShaderMaterial
var _tail: MeshInstance3D
var _body: Node3D
var _heading := Vector3(1, 0, -0.2).normalized()
var _open := 0.0
var _gulp := 0.0
var _wave := 0.0
var _turning := 0.0
var _yawn_at := 9.0
var _goal := Vector3.ZERO


func _init(new_tank: Tank) -> void:
	super(new_tank)
	name = "GulperEel"
	species = "gulper_eel"


func positions() -> PackedVector3Array:
	return PackedVector3Array([at])


func _build() -> void:
	_body = Node3D.new()
	add_child(_body)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	sheet(tool, 40, 18, 0.0)
	sheet(tool, 8, 44, 1.0)
	_flesh = skin(preload("res://game/props/aquarium/soft_gulper.gdshader"), {"skin_color": Color(0.07, 0.055, 0.07), "edge_color": Color(0.16, 0.34, 0.5), "fill": 0.35})
	piece(tool.commit(), _flesh, _body).custom_aabb = AABB(Vector3(-0.5, -0.4, -1.0), Vector3(1.0, 0.8, 1.4))
	for side: float in [-1.0, 1.0]:
		var eye := piece(Shapes.sphere(Vector3.ONE * 0.012, null, 10), skin(preload("res://game/props/aquarium/soft_eye.gdshader"),
				{"is_round": 1.0, "iris_color": Color(0.3, 0.5, 0.6), "eye_shine": Color(0.1, 0.24, 0.3)}), _body)
		eye.position = Vector3(side * 0.02, 0.012, 0.152)
		eye.basis = Basis.looking_at(Vector3(side, 0.2, 0.5))
	_tail = spark(Color(1.0, 0.3, 0.5), 0.22, _body)
	at = front(1.2) + Vector3(0.1, 0.1, 0)
	_goal = at
	_live(0.001)


func _live(delta: float) -> void:
	var hungry := tank.nearest_morsel(at, ["squid"])
	if at.distance_to(_goal) < 0.2 or fright > 5.5:
		# To and fro across the window, nearer when nobody moves.
		var side := -signf(_heading.x) if absf(at.x - front(0.0).x) > 0.2 else signf(randf() - 0.5)
		var deep := randf_range(0.55, 0.95) if still_for > 5.0 else randf_range(1.1, 1.9)
		_goal = front(deep) + Vector3(side * randf_range(0.35, 0.6), randf_range(-0.35, 0.35), 0)
	var goal := hungry.at if hungry != null else _goal
	var way := (goal - at).normalized()
	var before := _heading
	var quick := 2.2 if hungry != null else 0.55
	_heading = _heading.slerp(way, 1.0 - exp(-quick * delta)).normalized() if _heading.dot(way) > -0.98 else (_heading + Vector3(0.05, 0, 0.1)).normalized()
	_heading.y = clampf(_heading.y, -0.45, 0.45)
	_heading = _heading.normalized()
	var speed := 0.05 + 0.03 * sin(clock * 0.3)
	if hungry != null:
		speed = 0.2
	if _open > 0.5:
		speed *= 0.3
	at = tank.keep_in(at + _heading * speed * delta, 0.2)
	# The tail needs room too.
	var end := at - _heading * 0.86 * SIZE
	at += tank.keep_in(end, 0.12) - end
	_turning = lerpf(_turning, clampf(before.cross(_heading).y / maxf(delta, 0.001) * 2.5, -1.0, 1.0), 1.0 - exp(-1.5 * delta))
	_wave += delta * (1.1 + speed * 14.0)
	# Opens for food, for fright, and once in a while for no reason.
	if still_for > _yawn_at:
		_gulp = 2.6
		_yawn_at = still_for + randf_range(16.0, 26.0)
	elif still_for == 0.0:
		_yawn_at = 9.0
	if hungry != null:
		var mouth := at + _heading * 0.16 * SIZE
		if mouth.distance_to(hungry.at) < 0.45:
			_gulp = maxf(_gulp, 1.2)
		if mouth.distance_to(hungry.at) < 0.2 and _open > 0.8:
			for i: int in Morsel.BITES:
				hungry.eat()
			_gulp = 0.7
			tank.sound("aquarium_suckers", at, -20.0, 0.45)
	_gulp = maxf(_gulp - delta, 0.0)
	_open = lerpf(_open, 1.0 if _gulp > 0.0 else 0.0, 1.0 - exp(-(4.2 if _gulp > 0.0 else 0.75) * delta))
	_body.transform = Transform3D(Basis.looking_at(_heading, Vector3.UP, true).scaled(Vector3.ONE * SIZE), at)
	var beat := 0.7 + 0.3 * sin(clock * 1.7)
	_flesh.set_shader_parameter(&"open", _open + 0.04 * sin(clock * 2.0) * _open)
	_flesh.set_shader_parameter(&"wave", _wave)
	_flesh.set_shader_parameter(&"turning", _turning)
	_flesh.set_shader_parameter(&"tail_power", beat)
	_flesh.set_shader_parameter(&"seen", 0.55 + 0.45 * smoothstep(2.0, 8.0, still_for) + _open * 0.4)
	# Where the shader puts the end of the tail.
	_tail.position = Vector3(sin(_wave - 7.5) * 0.105 + _turning * 0.3, sin(_wave * 0.6 - 5.0) * 0.105 * 0.35, -0.815)
	(_tail.material_override as ShaderMaterial).set_shader_parameter(&"power", beat * 0.7)


func _on_startled() -> void:
	super()
	_gulp = 2.4
