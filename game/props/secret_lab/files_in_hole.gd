extends LabFilesInside
## A hole, portable, right way up. There is no bottom to it that anyone has heard.

var dropped := 0
var _shaft: ShaderMaterial
var _fall := -1.0
var _wait := -1.0


func fill() -> void:
	var mouth := PlaneMesh.new()
	mouth.size = Vector2(0.6, 0.5)
	_shaft = ShaderMaterial.new()
	_shaft.shader = load("res://game/props/secret_lab/files_deep.gdshader") as Shader
	_shaft.set_shader_parameter("across", mouth.size)
	mouth.material = _shaft
	crate.part(mouth, Vector3(0, 0.33, 0), self)
	var rim := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		rim.rounded(Vector3(0.78, 0.05, 0.1), 0.012, Vector3(0, 0.325, side * 0.3), "#8d8b80 r0.6")
		rim.rounded(Vector3(0.1, 0.05, 0.52), 0.012, Vector3(side * 0.34, 0.325, 0), "#8d8b80 r0.6")
	for i: int in 12: # Warning stripes round the edge of it
		rim.box(Vector3(0.03, 0.002, 0.02), Vector3(-0.33 + i * 0.06, 0.3505, 0.262), "#e0b01c r0.5" if i % 2 else "#a81f6b r0.5")
	crate.part(rim.build(), Vector3.ZERO, self)
	paper("hole_tag", Vector3(0.0, 0.352, 0.315)).scale = Vector3.ONE * 0.72
	use("Drop a penny", Vector3(0.58, 0.06, 0.44), Vector3(0, 0.34, -0.03), func(_player: Player) -> void:
		if _fall >= 0.0 or _wait >= 0.0:
			return
		dropped += 1
		_fall = 0.0
		hear("lab_files_penny", -8.0)).name = "Mouth"


func _process(delta: float) -> void:
	if _fall >= 0.0:
		_fall += delta * (0.4 + _fall * 1.6)
		_shaft.set_shader_parameter("penny", _fall)
		if _fall > 60.0:
			_fall = -1.0
			_shaft.set_shader_parameter("penny", -1.0)
			_wait = 6.0
			if is_seen():
				tell("You listen.")
	elif _wait >= 0.0:
		_wait -= delta
		if _wait < 0.0 and is_seen():
			if dropped % 4 == 3: # It comes back up
				hear("lab_files_penny_down", -4.0, 1.25)
				tell("Your penny comes back up, and lands beside you. It is warm.")
			else:
				tell("Nothing yet.")


func capture() -> Variant:
	return dropped


func restore(state: Variant) -> void:
	dropped = int(state)
