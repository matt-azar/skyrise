class_name LibBinderyFrame
extends LibBinderyBench
## The type frame. The title is set letter by letter in a composing stick, where it
## reads from left to right and upside down, then slid onto the galley and locked up.

const STICK := Vector3(-0.3, 1.2, 0.2)
const LEAN := 0.6 ## Of the stick toward the eyes, in radians.
const GALLEY := Vector3(0.54, 1.062, 0.045)
const LONG := 0.3 ## A line in the stick, in meters.
const TALL := 0.028

var _stick: Node3D
var _line: Label3D
var _sorts: MultiMeshInstance3D
var _slug: MeshInstance3D
var _view: SubViewport
var _proof: MeshInstance3D
var _type: MeshInstance3D
var _quoins: Array[MeshInstance3D] = []
var _mallet: Node3D
var _lines: PackedStringArray = []
var _flying: MeshInstance3D


func _ready() -> void:
	stage = "set"
	_view = LibBinderyPage.picture({"title": " "})
	add_child(_view)
	_stick = pivot(STICK)
	_stick.rotation.x = LEAN
	var steel := "#a3a8ab r0.28 m0.85"
	var pieces: Array[Array] = [
		[Ironwork.box(Vector3(LONG + 0.05, 0.003, 0.06), 0.001, steel), Vector3(0, -0.0015, 0)],
		[Ironwork.box(Vector3(LONG + 0.05, 0.016, 0.003), 0.001, steel), Vector3(0, 0.006, 0.03)],
		[Ironwork.box(Vector3(0.004, 0.016, 0.06), 0.001, steel), Vector3(-LONG / 2.0 - 0.005, 0.006, 0)],
		[Ironwork.box(Vector3(0.012, 0.014, 0.056), 0.002, "lib_brass_loose"), Vector3(LONG / 2.0 + 0.008, 0.006, 0)],
		[Ironwork.box(Vector3(0.02, 0.01, 0.02), 0.004, "lib_brass_loose"), Vector3(LONG / 2.0 + 0.008, 0.016, 0.0)],
	]
	part(Ironwork.join(pieces), Vector3.ZERO, _stick)
	_sorts = MultiMeshInstance3D.new()
	_sorts.multimesh = MultiMesh.new()
	_sorts.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_sorts.multimesh.mesh = Blocks.box_mesh(Vector3.ONE, "#8d9196 r0.4 m0.7")
	_sorts.multimesh.instance_count = 40
	_stick.add_child(_sorts)
	_line = words("", TALL, Vector3.ZERO, Color("15151a"), "serif", _stick)
	_line.font_size = 96
	_line.pixel_size = TALL / 96.0
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Lying on the faces of the type, and upside down: a mirror, not a turn.
	_line.transform = Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.UP), Vector3(-LONG / 2.0, 0.0195, 0.0))
	_flying = box(Vector3(0.008, 0.022, 0.012), Vector3.ZERO, "#8d9196 r0.4 m0.7", _stick)
	_flying.hide()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.2, 0.3)
	sheet.material = LibBinderyPage.on(_view)
	_proof = part(sheet, Vector3(0.52, 1.5, -0.2))
	_proof.rotation.x = -0.16
	var set_type := PlaneMesh.new()
	set_type.size = Vector2(0.2, 0.3)
	set_type.material = LibBinderyPage.on(_view, true)
	var galley := pivot(GALLEY)
	galley.rotation.x = deg_to_rad(16)
	_type = part(set_type, Vector3(0, 0.012, 0), galley)
	_slug = box(Vector3(0.2, 0.016, 0.3), Vector3(0, 0.002, 0), "#55585c r0.5 m0.5", galley)
	for i: int in 3:
		_quoins.append(box(Vector3(0.018, 0.016, 0.03), Vector3(0.125, 0.004, -0.09 + i * 0.09), "#7a5630 r0.75", galley))
	_mallet = pivot(Vector3(0.2, 0.02, 0.1), galley)
	rounded(Vector3(0.05, 0.05, 0.085), 0.008, Vector3(0, 0.03, 0), "#7a5630 r0.75", _mallet)
	cylinder(0.009, 0.16, Vector3(0.09, 0.03, 0), "lib_oak_loose", _mallet).rotation.z = PI / 2.0
	bench("Set the title", Vector3(1.6, 0.5, 0.5), Vector3(0, 1.15, 0.08), Vector3(0.1, 1.72, 0.66), Vector3(0.1, 1.2, -0.02), 62.0)
	steps = [
		{"say": "", "pick": _pick, "start": _refresh, "move": func(_t: float) -> void: pass},
		{"say": "Hold [E], or type the title: set the line", "seconds": 5.0, "move": _set_type, "start": _split},
		{"say": "Hold [E]: lock the type in place", "seconds": 1.6, "beats": 3, "sound": "knock", "move": _lock},
	]


func idle_name() -> String:
	return "the type cases"


func tell_step() -> void:
	if phase() == 0:
		var data := LibBinderyJob.data()
		_station.say_hint("[A] [D]  Type: %s     [W] [S]  Ornament: %s     [E]  Set it" % [data.faces[int(job().face) % (data.faces as Array).size()].name, data.ornaments[int(job().ornament) % (data.ornaments as Array).size()].name])
	else:
		super()


func _pick(x: int, y: int) -> void:
	job().face = posmod(int(job().face) + x, (LibBinderyJob.data().faces as Array).size())
	job().ornament = posmod(int(job().ornament) + y, (LibBinderyJob.data().ornaments as Array).size())
	_refresh()


func about() -> Dictionary:
	return {"title": LibBinderyJob.title_of(job()), "author": LibBinderyJob.author_of(job()), "face": job().face, "ornament": job().ornament}


func _refresh() -> void:
	LibBinderyPage.change(_view, about())
	_line.font = Lettering.font(LibBinderyPage.face(int(job().face)))
	_split()


## The title and the author, in lines short enough for the stick.
func _split() -> void:
	_lines.clear()
	var line := ""
	for word: String in (LibBinderyJob.title_of(job()) + " \n " + LibBinderyJob.author_of(job())).split(" ", false):
		if word == "\n" or (line + " " + word).length() > 16:
			if not line.is_empty():
				_lines.append(line)
			line = "" if word == "\n" else word.left(24)
		else:
			line = (line + " " + word).strip_edges()
	_lines.append(line)
	if steps.size() > 1:
		steps[1].seconds = clampf(_letters() * 0.11, 2.5, 6.5)
		steps[1].beats = _letters()


func _letters() -> int:
	return maxi("".join(_lines).length(), 1)


func _rest(standing: int) -> void:
	_refresh()
	_proof.visible = standing == 0 or _station.in_use()
	_type.get_parent_node_3d().visible = standing <= 0 or _station.in_use()
	(_type.mesh as PlaneMesh).material.set_shader_parameter(&"ink", 0.0)
	_type.visible = false
	_slug.visible = false
	_line.text = ""
	_sorts.multimesh.visible_instance_count = 0
	_stick.visible = true
	_flying.hide()
	_mallet.position = Vector3(0.2, 0.02, 0.1)
	for quoin: MeshInstance3D in _quoins:
		quoin.position.x = 0.135


func _set_type(t: float) -> void:
	var left := int(t * _letters() + 0.0001)
	var row := 0
	while row < _lines.size() - 1 and left >= _lines[row].length():
		left -= _lines[row].length()
		row += 1
	if _line.text.length() != left or row > 0:
		_line.text = _lines[row].left(left)
	_lay_sorts(_lines[row], left)
	_type.visible = t >= 1.0
	_slug.visible = t >= 1.0
	_flying.visible = t > 0.0 and t < 1.0 and _station.in_use()
	var part_way := fposmod(t * _letters(), 1.0)
	var home := Vector3(-0.1 + fposmod(left * 0.137, 0.36), -0.14, 0.02 - fposmod(left * 0.071, 0.2))
	_flying.position = home.lerp(Vector3(_width(_lines[row].left(left)) - LONG / 2.0, 0.02, 0), smoothstep(0.2, 1.0, part_way))
	if t >= 1.0:
		_line.text = ""
		_sorts.multimesh.visible_instance_count = 0


func _width(text: String) -> float:
	return _line.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _line.font_size).x * _line.pixel_size


func _lay_sorts(line: String, count: int) -> void:
	var whole := _width(line)
	_line.pixel_size = TALL / 96.0 * minf(1.0, (LONG - 0.006) / maxf(whole / (_line.pixel_size / (TALL / 96.0)), 0.001))
	var sorts := _sorts.multimesh
	sorts.visible_instance_count = mini(count, 40)
	for i: int in mini(count, 40):
		var from := _width(line.left(i))
		var wide := maxf(_width(line.left(i + 1)) - from, 0.002)
		var tall := 0.011 if line[i] == " " else 0.019
		sorts.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(wide * 0.94, tall, 0.034)), Vector3(from + wide / 2.0 - LONG / 2.0, tall / 2.0, 0)))


func _lock(t: float) -> void:
	var knock := absf(sin(t * PI * 3.0))
	var i := mini(int(t * 3.0), 2)
	for k: int in 3:
		_quoins[k].position.x = lerpf(0.135, 0.112, clampf(t * 3.0 - k, 0.0, 1.0))
	_mallet.position = Vector3(0.2, 0.02, 0.1) if t <= 0.0 or t >= 1.0 else Vector3(0.165 + knock * 0.05, 0.0, -0.09 + i * 0.09)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not _over and phase() == 1 and key != null and key.pressed and key.unicode > 32 and not key.is_action_pressed(&"fire"):
		var next := "".join(_lines).substr(int(float(job().along) * _letters() + 0.0001)).strip_edges(true, false)
		if next.to_lower().begins_with(char(key.unicode).to_lower()):
			work(1.0 / _letters())
		return
	super(event)
