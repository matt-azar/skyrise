extends Prop
## The wall that argues with you. `what` is spiral, lines, shade, triangle or
## paper_rabbit. All of them really work.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const SPIRAL := "shader_type spatial;
render_mode unshaded;
uniform float turn = 0.0;
void fragment() {
	vec2 at = UV * 2.0 - vec2(1.0);
	float r = length(at);
	if (r > 1.0) { discard; }
	float arm = fract((atan(at.y, at.x) + turn) / 6.2831853 * 3.0 + log(r + 0.02) * 1.55);
	float soft = fwidth(log(r + 0.02) * 1.55) * 1.5 + 0.01;
	float ink = smoothstep(0.0, soft, arm) - smoothstep(0.5, 0.5 + soft, arm);
	vec3 color = mix(vec3(0.05, 0.03, 0.07), vec3(0.85, 0.79, 0.68), ink);
	ALBEDO = mix(color, vec3(0.6, 0.05, 0.08), smoothstep(0.045, 0.035, r));
}"
const EYE := Vector3(0, Player.STAND_HEIGHT - Player.EYE_BELOW_TOP, 2.05) # Where the footprints are.

@export var what := "spiral"

## The spiral's speed, or how long the lower line is against the upper.
var amount := 0.0

var _material: ShaderMaterial
var _speed := 0.0
var _left := 0.0
var _handle: Interactable
var _station: PropStation
var _line: Node3D
var _ends: Array[Node3D] = []
var _truth: Label3D
var _strip: MeshInstance3D
var _slid := false
var _papers: Dictionary[Node3D, SurfaceTool] = {}


func _ready() -> void:
	set_process(false)
	match what:
		"spiral":
			_make_spiral()
		"lines":
			_make_lines()
		"shade":
			_make_shade()
		"triangle":
			_make_triangle()
		"paper_rabbit":
			_make_paper_rabbit()


func _make_spiral() -> void:
	_material = ShaderMaterial.new()
	_material.shader = Shader.new()
	_material.shader.code = SPIRAL
	var disc := QuadMesh.new()
	disc.size = Vector2.ONE * 0.94
	disc.material = _material
	part(disc, Vector3(0, 1.6, 0.045))
	_handle = handle("Start the spiral", Vector3(1.0, 1.1, 0.12), Vector3(0, 1.55, 0.05), func(_player: Player) -> void:
		var start := _handle.prompt == "Start the spiral"
		_handle.prompt = "Stop the spiral" if start else "Start the spiral"
		sound("switch", Vector3(0, 1.5, 0), -10.0)
		_left = 45.0 if start else 0.0
		if start:
			set_process(true)
			Captions.say(self, "Stare at the red dot for a while. Then look at anything else.", 4.0)
		else:
			Captions.say(self, "Now look at the wall. It breathes."))


func _process(delta: float) -> void:
	_left -= delta
	_speed = move_toward(_speed, 2.6 if _left > 0.0 else 0.0, delta * 2.0)
	amount += _speed * delta
	_material.set_shader_parameter(&"turn", fmod(amount, TAU))
	if _left <= 0.0:
		_handle.prompt = "Start the spiral"
		if _speed == 0.0:
			set_process(false)


## Two lines with arrowheads. Everyone sets the second one wrong.
func _make_lines() -> void:
	const TOP := 0.44
	var still := Kit.Join.new()
	var ink := "#1d1f24 r0.8"
	still.box(Vector3(TOP, 0.012, 0.004), Vector3(0, 1.78, 0.034), ink)
	for side: float in [-1.0, 1.0]:
		for up: float in [-1.0, 1.0]:
			still.box(Vector3(0.11, 0.011, 0.004), Vector3(side * (TOP / 2.0 - 0.041), 1.78 + up * 0.036, 0.0341), ink, Vector3(0, 0, -side * up * 0.72))
	part(still.done(), Vector3.ZERO)
	_line = pivot(Vector3(0, 1.5, 0.034))
	box(Vector3(1.0, 0.012, 0.004), Vector3.ZERO, "#a8282c r0.8", _line)
	for side: float in [-1.0, 1.0]:
		var end := pivot(Vector3(0, 1.5, 0.0341))
		for up: float in [-1.0, 1.0]:
			box(Vector3(0.11, 0.011, 0.004), Vector3(side * 0.041, up * 0.036, 0), "#a8282c r0.8", end).rotation.z = side * up * 0.72
		_ends.append(end)
	_truth = words("", 0.036, Vector3(0, 1.3, 0.036), Color("4a2246"), "sign")
	_station = station("Match the lines", "[A] [D]  Make the red line as long as the black one      [Space]  Done", Vector3(1.0, 0.9, 0.1), Vector3(0, 1.55, 0.05), Vector3(0, 1.55, 1.05), Vector3(0, 1.55, 0))
	_station.field_of_view = 55.0
	_station.began.connect(func() -> void:
		_truth.text = ""
		_set_line(randf_range(0.55, 0.7)))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _truth.text.is_empty():
			var off := roundi((amount - 1.0) * 100.0)
			_truth.text = "EXACTLY RIGHT.\nYOU MEASURED." if off == 0 else "OFF BY %d%%.\nYOU SAID THEY WERE THE SAME." % absi(off)
			sound("tile", Vector3(0, 1.5, 0), -8.0)
			_station.say_hint("[Space]  Again      [Esc]  Step away")
		elif event.is_action_pressed(&"fire"):
			_truth.text = ""
			_set_line(randf_range(0.55, 1.4))
			_station.say_hint("[A] [D]  Make the red line as long as the black one      [Space]  Done"))
	_set_line(0.82)


func _set_line(length: float) -> void:
	amount = clampf(length, 0.4, 1.6)
	var half := amount * 0.44 / 2.0
	_line.scale.x = amount * 0.44
	_ends[0].position.x = -half
	_ends[1].position.x = half


func _physics_process(delta: float) -> void:
	if _station != null and _station.in_use() and _truth.text.is_empty():
		_set_line(amount + _station.stick().x * delta * 0.35)


## One square is in the shadow and one is not. They are the same gray.
func _make_shade() -> void:
	var sheet := StandardMaterial3D.new()
	sheet.albedo_texture = load(Kit.SHEET % "shade") as Texture2D
	sheet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var board := QuadMesh.new()
	board.size = Vector2.ONE * 0.95
	board.material = sheet
	part(board, Vector3(0, 1.58, 0.035))
	var gray := StandardMaterial3D.new()
	gray.albedo_color = Color8(108, 108, 108)
	gray.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bar := QuadMesh.new()
	bar.size = Vector2(0.36, 0.05)
	bar.material = gray
	# From A at 77.6, 46.4 to B at 50, 52.5 in hundredths of the picture.
	_strip = part(bar, Vector3((0.638 - 0.5) * 0.95, 1.58 + (0.5 - 0.527) * 0.95, 0.037))
	_strip.rotation.z = atan2(6.1, 27.6)
	_strip.position += Vector3(0.42, 0.09, 0)
	_strip.visible = false
	_handle = handle("Slide the gray strip across", Vector3(1.0, 1.0, 0.1), Vector3(0, 1.58, 0.05), func(_player: Player) -> void:
		_slid = not _slid
		_handle.prompt = "Slide it back" if _slid else "Slide the gray strip across"
		sound("mall_magic_slide", Vector3(0, 1.6, 0), -10.0)
		_strip.visible = true
		var home := Vector3((0.638 - 0.5) * 0.95, 1.58 + (0.5 - 0.527) * 0.95, 0.037)
		var tween := create_tween()
		tween.tween_property(_strip, "position", home if _slid else home + Vector3(0.42, 0.09, 0), 0.7).set_trans(Tween.TRANS_SINE)
		if _slid:
			tween.tween_callback(func() -> void: Captions.say(self, "A and B are the same gray. They always were."))
		else:
			tween.tween_callback(_strip.hide))


## Three beams that meet all the way round, from one spot on the floor.
## Every corner lies on the line of sight it would have if it were possible.
func _make_triangle() -> void:
	const LONG := 5
	const UNIT := 0.115
	var tints: Array[Color] = [Color("f0b040"), Color("d86c9c"), Color("6a3a8a")] # Faces toward x, y and z.
	var cells: Array[Vector3] = []
	for i: int in LONG:
		cells.append(Vector3(i, 0, 0))
	for i: int in LONG:
		cells.append(Vector3(LONG, i, 0))
	for i: int in LONG + 1:
		cells.append(Vector3(LONG, LONG, i))
	var goal := Vector3(0, 1.62, 0)
	var way := (goal - EYE).normalized()
	var right := way.cross(Vector3.UP).normalized()
	var up := right.cross(way)
	var away := EYE.distance_to(goal)
	# The model's own view: along (-1, -1, -1), with y up.
	var look := -Vector3.ONE.normalized()
	var across := look.cross(Vector3.UP).normalized()
	var over := across.cross(look)
	var middle := Vector3(LONG, LONG / 2.0, LONG / 2.0) * 0.94
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell_number: int in cells.size():
		var cell := cells[cell_number]
		for face: int in 6:
			var axis := face % 3
			var side := 1.0 if face < 3 else -1.0
			var out := Vector3.ZERO
			out[axis] = side
			if cells.has(cell + out):
				continue
			if cell_number == cells.size() - 1 and out == Vector3.RIGHT or cell_number >= cells.size() - 2 and out == Vector3.DOWN:
				continue # The cut that lets the far end show through.
			var one := Vector3.ZERO
			one[(axis + 1) % 3] = 0.5
			var two := Vector3.ZERO
			two[(axis + 2) % 3] = 0.5
			var corners: Array[Vector3] = []
			for corner: Vector3 in [cell + out * 0.5 - one - two, cell + out * 0.5 + one - two, cell + out * 0.5 + one + two, cell + out * 0.5 - one + two]:
				var from := corner - middle
				var depth := from.dot(look) * UNIT
				var flat := (across * from.dot(across) + over * from.dot(over)) * UNIT
				corners.append(EYE + (way * away + right * flat.dot(across) + up * flat.dot(over)) * (1.0 + depth / away))
			tool.set_color(tints[axis] if side > 0.0 else tints[axis].darkened(0.35))
			for i: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(corners[i])
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paint)
	part(tool.commit(), Vector3.ZERO)
	var feet := Kit.Join.new()
	for side: float in [-1.0, 1.0]:
		feet.ball(Vector3(0.1, 0.004, 0.15), Vector3(EYE.x + side * 0.075, 0.003, EYE.z - 0.05), "#f0b040 r0.8")
		feet.ball(Vector3(0.075, 0.004, 0.08), Vector3(EYE.x + side * 0.07, 0.003, EYE.z + 0.075), "#f0b040 r0.8")
	part(feet.done(), Vector3.ZERO)
	var note := words("STAND HERE", 0.05, Vector3(EYE.x, 0.006, EYE.z + 0.2), Color("f0b040"), "sign")
	note.rotation.x = -PI / 2.0


## The head is folded inward, so it seems to turn and follow.
func _make_paper_rabbit() -> void:
	const BIG := 0.3
	const FOLD := deg_to_rad(45.0)
	var body := Kit.Join.new()
	body.box(Vector3(0.24, 0.26, 0.17), Vector3(0, 1.13, -0.02), "#f2ead8 r0.95")
	body.box(Vector3(0.15, 0.17, 0.002), Vector3(0, 1.11, 0.067), "#fffaf0 r0.95")
	for side: float in [-1.0, 1.0]:
		body.box(Vector3(0.09, 0.03, 0.1), Vector3(side * 0.07, 1.015, 0.09), "#f2ead8 r0.95")
	body.box(Vector3(0.05, 0.1, 0.02), Vector3(0, 1.28, -0.06), "#f2ead8 r0.95")
	part(body.done(), Vector3.ZERO)
	var head := pivot(Vector3(0, 1.31, -0.05 - BIG * 0.3))
	head.rotation.x = 0.12
	for side: float in [-1.0, 1.0]: # Two walls of a corner that points away.
		var wall := pivot(Vector3.ZERO, head)
		wall.rotation.y = -side * FOLD
		var tint := Color("fdf8ea") if side < 0.0 else Color("d9cdb6")
		var face := Vector2(side * BIG / 2.0, BIG / 2.0)
		_paper(wall, [face + Vector2(-BIG, -BIG) / 2.0, face + Vector2(BIG, -BIG) / 2.0, face + Vector2(BIG, BIG) / 2.0, face + Vector2(-BIG, BIG) / 2.0], 0.0, tint)
		var eye: Array[Vector2] = []
		var shine: Array[Vector2] = []
		for i: int in 14:
			var spoke := Vector2(sin(TAU * i / 14.0), cos(TAU * i / 14.0))
			eye.append(Vector2(side * 0.115, 0.185) + spoke * Vector2(0.026, 0.036))
			shine.append(Vector2(side * 0.115 + 0.007, 0.2) + spoke * 0.008)
		_paper(wall, eye, 0.002, Color("241a20"))
		_paper(wall, shine, 0.004, Color.WHITE)
		_paper(wall, [Vector2(0, 0.135), Vector2(side * 0.028, 0.135), Vector2(0, 0.1)], 0.002, Color("d86c9c"))
		_paper(wall, [Vector2(0, 0.1), Vector2(side * 0.006, 0.1), Vector2(side * 0.006, 0.062), Vector2(0, 0.062)], 0.002, Color("6a4a50"))
		_paper(wall, [Vector2(side * 0.006, 0.066), Vector2(side * 0.05, 0.082), Vector2(side * 0.05, 0.075), Vector2(side * 0.006, 0.058)], 0.002, Color("6a4a50"))
		for whisker: int in 3:
			var y := 0.118 - whisker * 0.016
			_paper(wall, [Vector2(side * 0.05, y), Vector2(side * 0.15, y + 0.02 - whisker * 0.016), Vector2(side * 0.15, y + 0.017 - whisker * 0.016)], 0.002, Color("a89a90"))
		_paper(wall, [Vector2(side * 0.05, BIG), Vector2(side * 0.12, BIG), Vector2(side * 0.135, BIG + 0.2), Vector2(side * 0.09, BIG + 0.29), Vector2(side * 0.05, BIG + 0.2)], 0.0, tint)
		_paper(wall, [Vector2(side * 0.068, BIG + 0.02), Vector2(side * 0.103, BIG + 0.02), Vector2(side * 0.112, BIG + 0.19), Vector2(side * 0.089, BIG + 0.24), Vector2(side * 0.067, BIG + 0.19)], 0.002, Color("e8a0b4"))
	var chin := pivot(Vector3.ZERO, head)
	chin.rotation.x = -PI / 2.0
	chin.rotation.z = 0.0
	var reach := BIG * cos(FOLD)
	_paper(chin, [Vector2(0, 0), Vector2(reach, -reach), Vector2(0, -2.0 * reach), Vector2(-reach, -reach)], 0.0, Color("c0b298"))
	for parent: Node3D in _papers:
		part(_papers[parent].commit(), Vector3.ZERO, parent)
	_papers.clear()


## A flat paper shape facing +Z, bright on its own so no shadow gives it away.
## The shapes on one parent are drawn together.
func _paper(parent: Node3D, outline: Array[Vector2], lift: float, tint: Color) -> void:
	if not _papers.has(parent):
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		var fresh := SurfaceTool.new()
		fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
		fresh.set_material(paint)
		_papers[parent] = fresh
	var tool := _papers[parent]
	var points := PackedVector2Array(outline)
	for i: int in Geometry2D.triangulate_polygon(points):
		tool.set_color(Color(tint.r * 0.8, tint.g * 0.8, tint.b * 0.8))
		tool.add_vertex(Vector3(points[i].x, points[i].y, lift))
