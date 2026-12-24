class_name VampireSquid
extends DeepAnimal
## Hangs in the dark under its own cloak. Turns it inside out when bothered.

const SIZE := 1.65

var _body: Node3D
var _flesh: ShaderMaterial
var _cloak: ShaderMaterial
var _tips: Array[ShaderMaterial] = []
var _turned := 0.0
var _hide := 0.0
var _speed := Vector3.ZERO
var _face := Basis.IDENTITY
var _glow := 0.0
var _bite := 0.0


func _init(new_tank: Tank) -> void:
	super(new_tank)
	name = "VampireSquid"
	species = "vampire_squid"


func _build() -> void:
	_body = Node3D.new()
	add_child(_body)
	_flesh = skin(preload("res://game/props/aquarium/soft_deep.gdshader"),
			{"skin_color": Color(0.30, 0.05, 0.06), "edge_color": Color(0.6, 0.12, 0.2), "fill": 0.42, "flap": 1.0})
	piece(preload("res://game/props/aquarium/soft_vampire.obj"), _flesh, _body)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	sheet(tool, 64, 14, 0.0)
	for arm: int in 8:
		for i: int in 8:
			for row: float in [-1.0, 1.0]:
				_spine(tool, Vector2(arm / 8.0 + row * 0.011, 0.24 + i * 0.09))
	_cloak = skin(preload("res://game/props/aquarium/soft_cloak.gdshader"),
			{"skin_color": Color(0.26, 0.045, 0.055), "edge_color": Color(0.6, 0.13, 0.24), "fill": 0.38})
	piece(tool.commit(), _cloak, _body).custom_aabb = AABB(Vector3(-0.35, -0.35, -0.35), Vector3(0.7, 0.7, 0.75))
	for side: float in [-1.0, 1.0]:
		var eye := piece(Shapes.sphere(Vector3.ONE * 0.044, null, 16), skin(preload("res://game/props/aquarium/soft_eye.gdshader"),
				{"is_round": 1.0, "iris_color": Color(0.25, 0.55, 0.95), "eye_shine": Color(0.16, 0.42, 0.85)}), _body)
		eye.position = Vector3(side * 0.074, 0.014, 0.012)
		eye.basis = Basis.looking_at(Vector3(side, 0.1, 0.35))
	at = front(1.3)
	_live(0.001)


func _live(delta: float) -> void:
	var hungry := tank.nearest_morsel(at, ["shrimp"])
	var wander := Vector3(sin(clock * 0.13) * 0.45, sin(clock * 0.21) * 0.22, sin(clock * 0.09) * 0.2)
	var toward := smoothstep(3.0, 14.0, still_for)
	var goal := front(1.45).lerp(front(0.8), toward) + wander * lerpf(1.0, 0.45, toward)
	if fright > 0.0:
		goal = front(1.0) + wander * 0.3
	elif hungry != null:
		goal = hungry.at - Vector3(0, 0.12, 0)
	_speed = _speed.lerp((goal - at).limit_length(0.6) * 0.32, 1.0 - exp(-0.8 * delta))
	at = tank.keep_in(at + _speed * delta, 0.36)
	# Three quarters on, slowly turning. Arms up for food, down otherwise.
	var way := Vector3(sin(clock * 0.16) * 0.9, -0.42 + 0.2 * sin(clock * 0.27), -0.62)
	if hungry != null:
		way = hungry.at - at + Vector3(0, 0.05, 0.02)
		_bite -= delta
		if way.length() < 0.42 and _bite <= 0.0:
			_bite = 0.6
			hungry.eat()
			hungry.eat()
	elif fright > 0.0:
		way = Vector3(sin(clock * 0.2) * 0.5, 0.35, -0.55)
	_face = _face.slerp(Basis.looking_at(way.normalized(), Vector3.UP, true), 1.0 - exp(-0.7 * delta)).orthonormalized()
	_body.transform = Transform3D(_face.scaled(Vector3.ONE * SIZE), at)
	_hide = maxf(_hide - delta, 0.0)
	_turned = lerpf(_turned, 1.0 if _hide > 0.0 else 0.0, 1.0 - exp(-(2.6 if _hide > 0.0 else 0.7) * delta))
	_glow = lerpf(_glow, 1.0 if _hide > 0.0 else 0.18 + 0.3 * toward, 1.0 - exp(-1.5 * delta))
	var seen := 0.55 + 0.45 * toward + 0.5 * _turned
	_flesh.set_shader_parameter(&"seen", seen)
	_cloak.set_shader_parameter(&"seen", seen)
	_cloak.set_shader_parameter(&"turned", _turned)
	_cloak.set_shader_parameter(&"tips", _glow)
	_cloak.set_shader_parameter(&"pulse", 0.5 + 0.5 * sin(clock * 0.9))


func _on_startled() -> void:
	super()
	_hide = 5.5


func _spine(tool: SurfaceTool, uv: Vector2) -> void:
	for side: int in 3:
		for corner: int in 3:
			var turn := TAU * (side + corner) / 3.0
			tool.set_uv(uv)
			tool.set_uv2(Vector2(1, 1 if corner == 2 else 0))
			tool.add_vertex(Vector3.ZERO if corner == 2 else Vector3(cos(turn), sin(turn), 0) * 0.0028)
