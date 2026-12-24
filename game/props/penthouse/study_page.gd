extends Node3D
## A typed page: a sheet whose words are struck onto it one letter at a time.
## Its origin is the middle of its lower edge and it faces +Z.

const SIZE := Vector2(0.21, 0.28)
const PIXELS := Vector2i(800, 1067)
const MARGIN := Vector2(64, 74)
const COLUMNS := 44
const ROWS := 27
const STEP := Vector2(15.27, 35.0)

## Every strike so far, as [row, column, letter].
var strikes: Array = []

var _sheet: SubViewport
var _print: Print
var _paper: MeshInstance3D
var _skin: StandardMaterial3D


func _init() -> void:
	_sheet = SubViewport.new()
	_sheet.disable_3d = true
	_sheet.size = PIXELS
	add_child(_sheet)
	_print = Print.new()
	_print.page = self
	_print.size = PIXELS
	_sheet.add_child(_print)
	_skin = StandardMaterial3D.new()
	_skin.roughness = 0.8
	_skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	_skin.emission_enabled = true
	_skin.emission_energy_multiplier = 0.15
	_skin.albedo_texture = _sheet.get_texture()
	_skin.emission_texture = _skin.albedo_texture
	_skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.material = _skin
	_paper = MeshInstance3D.new()
	_paper.mesh = quad
	_paper.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_paper)
	show_rows(ROWS + 4)
	redraw()


func redraw() -> void:
	_print.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


## Shows only the top of the page down to a row, as when it is in the machine.
func show_rows(row: int) -> void:
	var part := clampf((MARGIN.y + (row + 1) * STEP.y) / PIXELS.y, 0.0, 1.0)
	(_paper.mesh as QuadMesh).size = Vector2(SIZE.x, SIZE.y * part)
	_paper.position.y = SIZE.y * part / 2.0
	_skin.uv1_scale = Vector3(1, part, 1)


func strike(row: int, column: int, letter: String) -> void:
	if strikes.size() < COLUMNS * ROWS * 2:
		strikes.append([row, column, letter])
		redraw()


func write(lines: Array) -> void:
	for row: int in lines.size():
		var line: String = lines[row]
		for column: int in mini(line.length(), COLUMNS):
			if line[column] != " ":
				strikes.append([row, column, line[column]])
	redraw()


## The words in a row, with later strikes over earlier ones.
func line_at(row: int) -> String:
	var line := " ".repeat(COLUMNS)
	for mark: Array in strikes:
		if int(mark[0]) == row:
			line[int(mark[1])] = mark[2]
	return line.strip_edges(false, true)


func last_line() -> String:
	var row := -1
	for mark: Array in strikes:
		row = maxi(row, int(mark[0]))
	return line_at(row) if row >= 0 else ""


class Print extends Control:
	var page: Node3D

	func _draw() -> void:
		var font := Lettering.font("typed")
		draw_rect(Rect2(Vector2.ZERO, PIXELS), Color("ece6d4"))
		var ink := Color("24221e")
		for mark: Array in page.strikes:
			var letter: String = mark[2]
			var wide := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			# No two letters land quite alike.
			var chance := hash([mark[0], mark[1]])
			var at := MARGIN + Vector2(int(mark[1]), int(mark[0])) * STEP + Vector2((STEP.x - wide) / 2.0, 18.0 + (chance % 5 - 2) * 0.5)
			draw_string(font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(ink, 0.78 + (chance % 7) * 0.035))
