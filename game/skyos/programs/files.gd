extends SkyProgram
## Folders and documents, from data/skyos/files.json. A document has a `name`
## and a `folder`, and then `text`, a `table` (rows of cells, headings first) or
## a `photo` that opens in Photos. `style` is plain, typed or hand.

const STYLES := {
	"plain": ["sign_light", 25],
	"typed": ["typed", 21],
	"hand": ["hand", 32],
}
const DRAWER := [["rect", 3, 7, 12, 6, "#a8691a", 2], ["rect", 3, 10, 26, 17, "#f3ac3f", 2]]
const SHEET := [["rect", 7, 3, 18, 26, "#f3ebda", 1], ["line", 10, 10, 22, 10, 1.5, "#93a1bd"],
	["line", 10, 15, 22, 15, 1.5, "#93a1bd"], ["line", 10, 20, 18, 20, 1.5, "#93a1bd"]]
const PICTURE := [["rect", 3, 6, 26, 20, "#f3ebda", 1], ["rect", 5, 8, 22, 16, "#33456b"], ["circle", 21, 13, 3, "#f3ac3f"]]

var _all: Array[Dictionary] = []
var _inside: Array[Dictionary] = []
var _folders: Array[String] = []
var _folder_list := SkyList.new()
var _file_list := SkyList.new()
var _paper: PanelContainer
var _scroll := ScrollContainer.new()


func _build() -> void:
	_all = SkyOS.shared_with("files", os.user)
	for file: Dictionary in _all:
		if not file.folder in _folders:
			_folders.append(file.folder)
	_folders.sort()
	var parts := HBoxContainer.new()
	parts.add_theme_constant_override("separation", 0)
	fill(parts)
	_folder_list.custom_minimum_size.x = 190
	_file_list.custom_minimum_size.x = 270
	_file_list.name = "Documents"
	parts.add_child(_folder_list)
	parts.add_child(VSeparator.new())
	parts.add_child(_file_list)
	_paper = SkyLook.panel(SkyLook.PAPER, 0, 34, 24)
	_paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parts.add_child(_paper)
	_paper.add_child(_scroll)
	var rows: Array[Dictionary] = []
	for folder: String in _folders:
		rows.append({"title": folder, "icon": DRAWER})
	_folder_list.set_rows(rows)
	_folder_list.chosen.connect(_open_folder)
	_folder_list.opened.connect(func(_index: int) -> void: _file_list.take_keys())
	_file_list.chosen.connect(_open_file)
	_file_list.opened.connect(func(index: int) -> void: _open_file(index, true))
	if not _folders.is_empty():
		_folder_list.choose(0)


func _take_keys() -> void:
	_file_list.take_keys()


func _open_folder(index: int) -> void:
	_inside.assign(_all.filter(func(file: Dictionary) -> bool: return file.folder == _folders[index]))
	var rows: Array[Dictionary] = []
	for file: Dictionary in _inside:
		rows.append({"title": file.name, "icon": PICTURE if file.has("photo") else SHEET})
	_file_list.set_rows(rows)
	_file_list.choose(0)


func _open_file(index: int, for_sure := false) -> void:
	for old: Node in _scroll.get_children():
		_scroll.remove_child(old)
		old.queue_free()
	_scroll.scroll_vertical = 0
	var file := _inside[index]
	var style: Array = STYLES[file.get("style", "plain")]
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(column)
	if file.has("photo"):
		column.add_child(SkyLook.button("Open in Photos", func() -> void: os.open("photos", {"photo": file.photo})))
		if for_sure:
			os.open("photos", {"photo": file.photo})
		return
	if file.has("heading"):
		column.add_child(_ink(file.heading, "sign", 34))
	if file.has("text"):
		column.add_child(_ink(file.text, style[0], style[1]))
	if file.has("table"):
		column.add_child(_table(file.table))
	if file.has("after"):
		column.add_child(_ink(file.after, style[0], style[1]))


func _ink(text: String, font: String, points: int) -> Label:
	var made := SkyLook.label(text, points, SkyLook.PAPER_INK, font)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.add_theme_constant_override("line_spacing", 5)
	return made


func _table(rows: Array) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = (rows[0] as Array).size()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	for i: int in rows.size():
		for cell: Variant in rows[i]:
			var color := Color(SkyLook.AMBER, 0.45) if i == 0 else Color(SkyLook.PAPER_INK, 0.05 if i % 2 == 0 else 0.0)
			var box := SkyLook.panel(color, 0, 10, 5)
			box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			box.add_child(SkyLook.label(str(cell), 21, SkyLook.PAPER_INK, "sign" if i == 0 else "sign_light"))
			grid.add_child(box)
	return grid
