extends Prop
## A line printer. Four buttons start its jobs, the terminals can send it more,
## and the paper climbs out of the top a line at a time until somebody tears it off.

const LINE := 0.0102 # Meters of paper to a line.
const LINES_A_SECOND := 8.0
const PAPER := 0.37
const JOBS := "res://data/documents/office80_computer.json"
## Where the paper goes, as [y, z], from under the print line and over the back.
const ROUTE: Array[Vector2] = [
	Vector2(0.80, -0.03), Vector2(0.90, -0.03), Vector2(1.06, -0.045), Vector2(1.18, -0.075), Vector2(1.28, -0.115),
	Vector2(1.325, -0.16), Vector2(1.33, -0.21), Vector2(1.30, -0.265), Vector2(1.22, -0.315), Vector2(1.08, -0.352), Vector2(0.90, -0.375), Vector2(0.64, -0.392),
]
const PRINT_LINE := 0.90
const TEAR_AT := 0.16 # Paper between the print line and the slot.
const BUTTONS := [["BANNER", "banner", "Print a banner"], ["CALENDAR", "calendar", "Print the calendar"], ["PAYROLL", "payroll", "Run the payroll"], ["PORTRAIT", "portrait", "Print a portrait"]]

var busy := false

var _paper: ShaderMaterial
var _sheet: Dictionary = {}
var _drawing: SubViewport
var _length := 0.0
var _printed := 0.0
var _shown := 0.0
var _next := 0.0
var _noise: AudioStreamPlayer3D
var _tear: Interactable
var _ready_lamp: MeshInstance3D
var _strip: MeshInstance3D


func _ready() -> void:
	add_to_group(&"office80_line_printers")
	_paper = ShaderMaterial.new()
	_paper.shader = load("res://game/props/office80/fanfold.gdshader")
	_strip = part(_ribbon(), Vector3.ZERO)
	var pane := pivot(Vector3(0, 0.972, 0.178))
	pane.rotation.x = -atan2(0.24, 0.20)
	box(Vector3(0.60, 0.31, 0.005), Vector3.ZERO, "#4a3c30 r0.06 a0.28", pane)
	var inside := lamp(Vector3(0, 1.0, 0.10), Color("ffe2b0"), 0.12, 0.5)
	inside.distance_fade_begin = 6.0
	inside.light_specular = 0.0
	words("TESSERA", 0.03, Vector3(-0.23, 0.56, 0.3035), Color("3a2c22"), "sign")
	var panel := pivot(Vector3(0, 0.852, 0.314))
	panel.rotation.x = -0.75
	rounded(Vector3(0.61, 0.062, 0.02), 0.006, Vector3(0, 0, -0.006), "#3a2c22 r0.5", panel)
	var x := -0.235
	for button: Array in BUTTONS:
		var at := Vector3(x, -0.004, 0.008)
		var cap := rounded(Vector3(0.082, 0.03, 0.016), 0.004, at, "#c79a34 r0.5" if x < -0.2 else "#e0d6bc r0.5", panel)
		words(button[0], 0.0155, at + Vector3(0, 0, 0.0088), Color("26201a"), "sign", panel)
		var job := String(button[1])
		handle(button[2], Vector3(0.1, 0.07, 0.05), at, func(_player: Player) -> void:
			sound("office80_panel_button", panel.position, -9.0)
			var push := create_tween()
			push.tween_property(cap, "position:z", 0.002, 0.05)
			push.tween_property(cap, "position:z", 0.008, 0.12)
			if not print_job(job):
				sound("office80_term_beep", panel.position, -14.0, 0.7), panel)
		x += 0.105
	_ready_lamp = cylinder(0.008, 0.008, Vector3(0.235, -0.010, 0.006), "#62f08a g1.1", panel)
	_ready_lamp.rotation.x = PI / 2.0
	words("READY", 0.013, Vector3(0.235, 0.010, 0.0045), Color("e6dcc0"), "sign", panel)
	_tear = handle("Tear off the printout", Vector3(0.40, 0.30, 0.16), Vector3(0, 1.22, -0.10), _tear_off)
	_tear.enabled = false
	_noise = loop("loop_office80_printer", Vector3(0, 0.95, 0), -9.0, 18.0)
	_feed()


static func jobs() -> Dictionary:
	return Building.read_json(JOBS)


func print_job(id: String) -> bool:
	return jobs().has(id) and print_sheet(jobs()[id])


## Prints a sheet, dictionary as for OfficePaper. False if it is busy.
func print_sheet(sheet: Dictionary) -> bool:
	if busy or not is_inside_tree():
		return false
	busy = true
	_sheet = sheet
	_tear.enabled = false
	var pages := (sheet.pages as Array).size()
	var page := DocumentPage.pixels(sheet)
	if _drawing != null:
		_drawing.queue_free()
	_drawing = SubViewport.new()
	_drawing.disable_3d = true
	_drawing.size = Vector2i(page.x, page.y * pages)
	_drawing.render_target_update_mode = SubViewport.UPDATE_ONCE
	for i: int in pages:
		var drawn := DocumentPage.new(sheet, i)
		drawn.position.y = page.y * i
		_drawing.add_child(drawn)
	add_child(_drawing)
	_length = OfficePaper.size_of(sheet).y * pages * PAPER / OfficePaper.size_of(sheet).x
	_printed = 0.0
	_shown = 0.0
	_next = 0.35
	_paper.set_shader_parameter(&"page", _drawing.get_texture())
	_paper.set_shader_parameter(&"length_of_job", _length)
	(_ready_lamp.mesh as CylinderMesh).material = Blocks.material("#ff5a30 g1.1")
	fact("office80_line_printer")
	_feed()
	return true


func _process(delta: float) -> void:
	if not busy:
		return
	_next -= delta
	if _next <= 0.0 and _printed < _length:
		if not _noise.playing:
			_noise.play()
		_next += 1.0 / LINES_A_SECOND
		_printed += LINE
		if _printed >= _length: # Form feed, to bring the end out of the slot.
			_noise.stop()
			sound("office80_form_feed", Vector3(0, 0.95, 0), -7.0)
			_printed = _length + TEAR_AT
	_shown = move_toward(_shown, _printed, delta * (0.3 if _printed <= _length else 0.36))
	_feed()
	if _printed > _length and _shown >= _printed:
		busy = false
		_tear.enabled = true
		(_ready_lamp.mesh as CylinderMesh).material = Blocks.material("#62f08a g1.1")


func _feed() -> void:
	_paper.set_shader_parameter(&"printed", _shown)


func _tear_off(player: Player) -> void:
	_tear.enabled = false
	sound("office80_tear", Vector3(0, 1.1, -0.05), -7.0)
	_length = 0.0
	_paper.set_shader_parameter(&"length_of_job", 0.0)
	Hands.of(player).take(Office80Sheets.hold(_sheet))
	if _drawing != null:
		_drawing.queue_free()
		_drawing = null


## The strip of paper, with UV.y as meters past the print line.
func _ribbon() -> ArrayMesh:
	var points := PackedVector2Array()
	var bend := Curve2D.new()
	for i: int in ROUTE.size():
		var along := (ROUTE[mini(i + 1, ROUTE.size() - 1)] - ROUTE[maxi(i - 1, 0)]) / 6.0
		bend.add_point(ROUTE[i], -along, along)
	points = bend.tessellate(4, 2.0)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_paper)
	var far := -(PRINT_LINE - ROUTE[0].x)
	for i: int in points.size():
		if i > 0:
			far += points[i].distance_to(points[i - 1])
		var along := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var out := Vector3(0, -along.y, along.x).normalized()
		for side: int in 2:
			tool.set_uv(Vector2(side, far))
			tool.set_normal(out)
			tool.add_vertex(Vector3((side - 0.5) * PAPER, points[i].x, points[i].y))
	for i: int in points.size() - 1:
		for corner: int in [0, 2, 1, 1, 2, 3]:
			tool.add_index(i * 2 + corner)
	return tool.commit()
