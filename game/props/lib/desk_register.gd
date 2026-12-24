class_name LibDeskRegister
extends LibDeskProp
## The register of loans. Its first page has what the player has out, and can call any of it
## back to its shelf. The older pages are in the staff's own hands.

const PAGE := Vector2(0.27, 0.3564)
const LEAN := 0.271 # The slope of the stand
const HINT := "[A] [D]  Turn the leaves      [Esc]  Leave it open"
const HINT_LOANS := "[W] [S]  Choose a loan      [E]  Call it back to its shelf      [A] [D]  Turn the leaves"
const MOST := 11

var spread := 0
var chosen := 0

var _station: PropStation
var _faces: Array[LibDeskLedgerPage] = []
var _sheets: Array[SubViewport] = []
var _leaf: Node3D


func _ready() -> void:
	var book := pivot(Vector3(0, 0.13, 0.0))
	book.rotation.x = LEAN
	part(Ironwork.join([[Ironwork.box(Vector3(0.6, 0.008, 0.39), 0.003, "#22355c r0.7"), Vector3(0, 0, 0)], [Ironwork.box(Vector3(0.545, 0.022, 0.362), 0.0, "#d6c9a6 r0.95"), Vector3(0, 0.014, 0)],
			[Ironwork.box(Vector3(0.05, 0.009, 0.05), 0.002, "#5a2a1f r0.7"), Vector3(-0.277, 0, -0.172)], [Ironwork.box(Vector3(0.05, 0.009, 0.05), 0.002, "#5a2a1f r0.7"), Vector3(0.277, 0, -0.172)],
			[Ironwork.box(Vector3(0.05, 0.009, 0.05), 0.002, "#5a2a1f r0.7"), Vector3(-0.277, 0, 0.172)], [Ironwork.box(Vector3(0.05, 0.009, 0.05), 0.002, "#5a2a1f r0.7"), Vector3(0.277, 0, 0.172)],
			[Ironwork.box(Vector3(0.012, 0.003, 0.24), 0.0, "#22355c r0.5"), Vector3(0.02, 0.0265, 0.13)]]), Vector3.ZERO, book)
	for side: int in 2:
		var face := LibDeskLedgerPage.new()
		face.is_left = side == 0
		_faces.append(face)
		_sheets.append(drawing(face, LibDeskLedgerPage.DOTS))
		sheet_of(_sheets[side], PAGE, Vector3((side - 0.5) * PAGE.x, 0.0258, 0), book).rotation.x = -PI / 2.0
	_leaf = pivot(Vector3(0, 0.028, 0), book)
	part(Ironwork.box(Vector3(PAGE.x, 0.0006, PAGE.y), 0.0, "#e0d4b2 r0.95"), Vector3(PAGE.x / 2.0, 0, 0), _leaf)
	_leaf.hide()
	handle("Read the register", Vector3(0.62, 0.16, 0.42), Vector3(0, 0.13, 0), func(player: Player) -> void: _station.use(player))
	_station = station("Register", HINT, Vector3.ONE * 0.02, Vector3(0, 0.05, 0), Vector3(0, 0.62, 0.17), Vector3(0, 0.14, -0.005))
	_station.collision_layer = 0
	_station.field_of_view = 48.0
	_station.began.connect(_begin)
	_station.pressed.connect(_key)
	FloorManager.when_complete(show_spread)


func _begin() -> void:
	show_spread()
	_station.say_hint(HINT_LOANS if spread == 0 and not loans().is_empty() else HINT)


func loans() -> Array:
	return LibDeskLoans.all(self).keys()


func pages() -> Array:
	return LibDeskWords.all().ledger


func show_spread() -> void:
	if not is_inside_tree():
		return
	if spread == 0:
		_faces[0].page = {"head": "The Register", "hand": "pym", "text": LibDeskWords.all().register_front}
		_faces[1].page = _now()
		chosen = clampi(chosen, 0, maxi(loans().size() - 1, 0))
	else:
		for side: int in 2:
			var at := (spread - 1) * 2 + side
			_faces[side].page = _with_overdue(pages()[at]) if at < pages().size() else {"head": "", "text": []}
	_faces[1].chosen = _row_of_choice() if spread == 0 and not loans().is_empty() else -1
	for side: int in 2:
		_faces[side].queue_redraw()
		_sheets[side].render_target_update_mode = SubViewport.UPDATE_ONCE


## The page being written now. The line above the next free one is always the same reader's.
func _now() -> Dictionary:
	var library := Lanthorn.of(self)
	var reader := String(library.memory.get("reader", "")) if library != null else ""
	var rows: Array = []
	var ids := loans()
	for id: String in ids.slice(maxi(0, ids.size() - MOST)):
		var entry := LibBooks.entry(id, self)
		var due: Variant = (LibDeskLoans.all(self)[id] as Dictionary).get("due", "") if LibDeskLoans.all(self)[id] is Dictionary else ""
		rows.append(["", entry.get("title", id), reader if not reader.is_empty() else "whoever is awake", "", "due %s" % String(due).capitalize(), "pym"])
	rows.append(["", LibDeskWords.all().ivy_book, "Ivy", "", "due tomorrow", "sorrel"])
	return {"head": "Out Now", "hand": "pym", "rows": rows}


func _row_of_choice() -> int:
	return chosen - maxi(0, loans().size() - MOST)


## The one row that waits since 1931 changes when its book comes back.
func _with_overdue(page: Dictionary) -> Dictionary:
	var library := Lanthorn.of(self)
	if library == null or not bool(library.memory.get("overdue_back", false)):
		return page
	var changed := page.duplicate(true)
	for row: Array in changed.get("rows", []):
		if String(row[1]) == "The Lanthorn Book":
			row[3] = ""
			row[4] = "%s days at 2 cents, %s. Canceled." % ["34,699", LibDeskLoans.FINE]
			while row.size() < 6:
				row.append("")
			row.append(true)
			changed["foot"] = LibDeskWords.all().overdue_foot
	return changed


func _key(event: InputEvent) -> void:
	if event.is_action_pressed(&"right", true):
		turn(1)
	elif event.is_action_pressed(&"left", true):
		turn(-1)
	elif spread == 0 and not loans().is_empty():
		if event.is_action_pressed(&"forward", true):
			chosen = maxi(chosen - 1, 0)
			show_spread()
		elif event.is_action_pressed(&"back", true):
			chosen = mini(chosen + 1, loans().size() - 1)
			show_spread()
		elif event.is_action_pressed(&"interact"):
			recall()


func turn(by: int) -> void:
	var to := clampi(spread + by, 0, ceili(pages().size() / 2.0))
	if to == spread:
		return
	spread = to
	sound("lib_desk_leaf", Vector3(0, 0.15, 0), -6.0, randf_range(0.94, 1.06))
	_leaf.show()
	_leaf.rotation.z = 0.02 if by > 0 else PI - 0.02
	var flip := create_tween().set_trans(Tween.TRANS_SINE)
	flip.tween_property(_leaf, "rotation:z", PI - 0.02 if by > 0 else 0.02, 0.34)
	flip.tween_callback(_leaf.hide)
	show_spread()
	_station.say_hint(HINT_LOANS if spread == 0 and not loans().is_empty() else HINT)


## Brings the chosen book back to its shelf from wherever it is.
func recall() -> void:
	var id := String(loans()[chosen])
	var title: String = LibBooks.entry(id, self).get("title", "It")
	LibDeskLoans.recall(self, id)
	sound("lib_desk_pen", Vector3(0, 0.15, 0), -6.0)
	Captions.say(self, "%s is back on its shelf. Nobody carried it." % title, 3.5)
	await get_tree().process_frame
	show_spread()
