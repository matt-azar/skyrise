extends Prop
## Pegs with lab coats and safety goggles. Both can be worn.

var goggles := false
var coat := false

var _tint: CanvasLayer
var _goggles: Node3D
var _coat: Node3D
var _take: Array[Interactable] = []


func _ready() -> void:
	remember()
	_goggles = pivot(Vector3(0.62, 1.5, 0.07))
	for side: float in [-0.045, 0.045]:
		rounded(Vector3(0.085, 0.065, 0.045), 0.018, Vector3(side, 0, 0), "#c9d8b0 r0.1 a0.55", _goggles)
	tube([Vector3(-0.085, 0, 0), Vector3(-0.06, 0.1, -0.03), Vector3(0, 0.16, -0.04), Vector3(0.06, 0.1, -0.03), Vector3(0.085, 0, 0)], 0.006, "#22221f r0.8", _goggles)
	_coat = pivot(Vector3(0.25, 0, 0))
	part(_make_coat(3.0), Vector3(0, 1.66, 0.08), _coat)
	var spare := part(_make_coat(0.0), Vector3(-0.4, 1.66, 0.08))
	spare.rotation.y = 0.15
	_take.append(handle("", Vector3(0.2, 0.3, 0.14), Vector3(0.62, 1.54, 0.08), func(_player: Player) -> void:
		goggles = not goggles
		sound("click", Vector3(0.62, 1.5, 0.1), -16.0, 0.8)
		_show()
		if goggles:
			Captions.say(self, "Everything is a little more yellow, and a little more scientific.")))
	_take.append(handle("", Vector3(0.44, 1.1, 0.16), Vector3(0.25, 1.15, 0.1), func(_player: Player) -> void:
		coat = not coat
		sound("page", Vector3(0.25, 1.2, 0.1), -8.0, 0.6)
		_show()
		if coat:
			Captions.say(self, "It fits. The name tag says PELL.")))
	handle("Check the pockets", Vector3(0.44, 1.1, 0.16), Vector3(-0.4, 1.15, 0.1), func(_player: Player) -> void:
		sound("page", Vector3(-0.4, 1.2, 0.1), -12.0, 0.9)
		Captions.say(self, ["A dental pick, a pencil stub and half a peppermint.", "A bus transfer, good until midnight.", "Chalk dust. More chalk dust."].pick_random()))
	_show()


func capture() -> Dictionary:
	return {"coat": coat}


func restore(state: Dictionary) -> void:
	coat = state.get("coat", false)
	_show()


func _show() -> void:
	_goggles.visible = not goggles
	_coat.visible = not coat
	_take[0].prompt = "Hang up the goggles" if goggles else "Put on safety goggles"
	_take[1].prompt = "Hang up the lab coat" if coat else "Put on a lab coat"
	if goggles and _tint == null:
		_tint = CanvasLayer.new()
		_tint.layer = -1 # Under the words.
		add_child(_tint)
		var view := ColorRect.new()
		view.set_anchors_preset(Control.PRESET_FULL_RECT)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var look := ShaderMaterial.new()
		look.shader = load("res://game/props/museum/lab/goggles.gdshader") as Shader
		view.material = look
		_tint.add_child(view)
	elif not goggles and _tint != null:
		_tint.queue_free()
		_tint = null


func _make_coat(phase: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 14
	const TURNS := 30
	for i: int in ROWS + 1:
		var fall := float(i) / ROWS
		var wide := lerpf(0.15, 0.21, smoothstep(0.0, 0.1, fall)) + fall * 0.03
		for j: int in TURNS + 1:
			var turn := TAU * j / TURNS
			var fold := 1.0 + 0.16 * fall * sin(turn * 7.0 + phase) + 0.06 * fall * sin(turn * 11.0)
			tool.add_vertex(Vector3(cos(turn) * wide * fold, -fall * 1.02, sin(turn) * (0.035 + 0.03 * fall) * fold))
	for i: int in ROWS:
		for j: int in TURNS:
			var a := i * (TURNS + 1) + j
			var b := a + TURNS + 1
			for index: int in [a, a + 1, b, b, a + 1, b + 1]:
				tool.add_index(index)
	tool.generate_normals()
	var cloth := (Blocks.material("#e9e6dc r0.95") as StandardMaterial3D).duplicate() as StandardMaterial3D
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(cloth)
	return tool.commit()
