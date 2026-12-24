class_name WaitingFolder
extends Held
## The player's folder. Everything goes in the folder. F opens it, and the forms
## inside are filled out by hand.

const SIZE_OF := Vector3(0.23, 0.012, 0.31)

var bureau: WaitingBureau
var typing := ""
var _reader: WaitingReader
var _asked := -1


static func make(for_bureau: WaitingBureau) -> WaitingFolder:
	var folder := WaitingFolder.new(&"waiting_folder", "Your folder", SIZE_OF)
	folder.bureau = for_bureau
	folder.verb = "Open"
	folder.on_use = folder.open
	folder.mass = 0.1
	var card := "#c9a468 r0.85"
	var stack := [[Blocks.box_mesh(Vector3(0.23, 0.003, 0.31), card), WaitingKit.at(0, 0.0015, 0)],
		[Blocks.box_mesh(Vector3(0.21, 0.004, 0.297), WaitingKit.PAPER), WaitingKit.at(-0.003, 0.005, 0.002, Vector3(0, 0.02, 0))],
		[Blocks.box_mesh(Vector3(0.23, 0.002, 0.3), card), WaitingKit.at(0, 0.0085, 0.004)],
		[Blocks.box_mesh(Vector3(0.07, 0.002, 0.02), card), WaitingKit.at(-0.06, 0.003, -0.162)]]
	Blocks.add_mesh(folder, "Folder", WaitingKit.join(stack), Vector3.ZERO)
	folder.pose = Transform3D(Basis.from_euler(Vector3(1.05, 0.12, 0.0)), Vector3(0.2, -0.27, -0.5))
	return folder


## What is inside, in order: [kind, form, first question].
func inside() -> Array[Array]:
	var pages: Array[Array] = [["form", "1", 0]]
	if bureau.memory.get("photo", false):
		pages.append(["card"])
	if bureau.has_reached("stamps"):
		pages.append(["stamps"])
	if bureau.memory.get("form2", false):
		pages.append(["form", "2", 0])
		pages.append(["form", "2", WaitingSheet.PER_PAGE])
	return pages


func open(player: Player) -> void:
	var start := inside().size() - 1
	if not bureau.is_filled("1"):
		start = 0
	elif bureau.memory.get("form2", false) and _next_question("2", 0, WaitingSheet.PER_PAGE) >= 0:
		start = inside().size() - 2
	_reader = WaitingReader.open(player, start, func() -> int: return inside().size(), _draw, _key, func() -> void:
		_reader = null)
	_hint()


func _questions(form: String) -> Array:
	return WaitingKit.data().forms[form].questions


## The first question without an answer on a page, or -1.
func _next_question(form: String, from: int, count: int) -> int:
	var answers: Dictionary = (bureau.memory.get("answers", {}) as Dictionary).get(form, {})
	for i: int in range(from, mini(from + count, _questions(form).size())):
		if not answers.has(str(i)):
			return i
	return -1


func _draw(page: int) -> Control:
	var look := inside()[page]
	var sheet := WaitingSheet.of(look[0], bureau.memory)
	if look[0] == "form":
		sheet.form = look[1]
		sheet.first = look[2]
		sheet.current = _next_question(look[1], look[2], WaitingSheet.PER_PAGE)
		if sheet.current != _asked:
			_asked = sheet.current
			typing = _suggested(look[1], sheet.current)
		sheet.typing = typing
	elif look[0] == "card":
		sheet.picture = WaitingCamera.picture(bureau)
	return sheet


## The front desk's visitor book may already know the name.
func _suggested(form: String, question: int) -> String:
	if question < 0 or not _questions(form)[question].get("name", false):
		return ""
	return String(Facts.value("lobby.signed_as", "")).left(26)


func _hint() -> void:
	if _reader == null or _reader.player == null:
		return
	var look := inside()[_reader.page]
	var words := "[A] [D]  Turn pages      [Esc]  Close"
	if look[0] == "form":
		var question := _next_question(look[1], look[2], WaitingSheet.PER_PAGE)
		if question >= 0 and _questions(look[1])[question].has("type"):
			words = "Type your answer      [Enter]  Write it      [Esc]  Close"
		elif question >= 0:
			words = "[1]-[%d]  Choose      [0]  Leave it blank      [Esc]  Close" % (_questions(look[1])[question].pick as Array).size()
	_reader.say_hint(words)


func _key(event: InputEvent) -> bool:
	var look := inside()[_reader.page]
	if look[0] != "form":
		FloorManager.when_complete(_after_key)
		return false
	var form: String = look[1]
	var question := _next_question(form, look[2], WaitingSheet.PER_PAGE)
	if question < 0:
		FloorManager.when_complete(_after_key)
		return false
	var facts: Dictionary = _questions(form)[question]
	if facts.has("type"):
		if WaitingKit.is_enter(event):
			_write(form, question, typing.strip_edges() if not typing.strip_edges().is_empty() else "-")
			return true
		var after := WaitingKit.typed(typing, event, int(facts.type))
		if after != typing:
			typing = after
			(_reader._panel.drawing as WaitingSheet).typing = typing
			_reader._panel.redraw()
		return event is InputEventKey
	var picked := Captions.picked(event)
	if picked >= 0 and picked < (facts.pick as Array).size():
		_write(form, question, facts.pick[picked])
		return true
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode in [KEY_0, KEY_KP_0]:
		_write(form, question, "-")
		return true
	FloorManager.when_complete(_after_key)
	return false


func _after_key() -> void:
	if _reader != null and is_instance_valid(_reader):
		_hint()


func _write(form: String, question: int, text: String) -> void:
	bureau.answer(form, question, text)
	Sounds.play(self, "pen_scratch", Vector3.ZERO, -9.0, randf_range(0.94, 1.08))
	_reader.refresh()
	if _next_question(form, inside()[_reader.page][2], WaitingSheet.PER_PAGE) < 0 and not bureau.is_filled(form):
		_reader.turn(1)
	_hint()
