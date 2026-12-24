class_name HospitalNightDesk
extends Prop
## Miss Greer's desk: the drawer with the good scissors, and the incident book, which
## also gains a line when something is done elsewhere in the hospital.

const BOOK := "res://data/hospital/night_book.json"
const ON_PAGE := 4
const MOST := 32

var is_open := false
var stars := 0
## [time, line] for what the visitor did.
var entries: Array = []

var _drawer: Node3D
var _drawer_handle: Interactable
var _book: Document
var _known: Dictionary = {}


func _ready() -> void:
	remember()
	_known = Building.read_json(BOOK)
	_make_drawer()
	Document.find("hospital_night/report") # Reads the file, so that the book can be put beside it.
	(Document._files["hospital_night"] as Dictionary)["book"] = _pages()
	_book = Document.new()
	_book.name = "IncidentBook"
	_book.text = "hospital_night/book"
	_book.position = Vector3(0.112, 0.789, 0.06)
	add_child(_book)
	FloorManager.when_complete(func() -> void:
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.news.connect(_hear))


func capture() -> Variant:
	return {"open": is_open, "stars": stars, "entries": entries}


func restore(saved: Variant) -> void:
	var from: Dictionary = saved if saved is Dictionary else {}
	stars = int(from.get("stars", 0))
	entries = (from.get("entries", []) as Array).duplicate(true)
	_slide(bool(from.get("open", false)), true)
	_rewrite()


func _hear(what: StringName, about: Dictionary) -> void:
	var line := String((_known.news as Dictionary).get(String(what), ""))
	if line.is_empty():
		return
	if line.contains("{name}"):
		var id := String(about.get("film", "")) if about.has("film") else Hospital.in_bed(int(about.get("bed", 0)))
		if id == "hand":
			id = "visitor"
		var who := String(Hospital.patient(id).get("name", ""))
		if who.is_empty():
			who = "Somebody"
		line = line.replace("{name}", who)
	if line.contains("{what}"):
		line = line.replace("{what}", String(Hospital.medicine(String(about.get("medicine", ""))).get("name", "Something")))
	for entry: Array in entries:
		if entry[1] == line:
			return
	entries.append([Hospital.of(self).clock_time(), line])
	if entries.size() > MOST:
		entries.pop_front()
	_rewrite()


func _rewrite() -> void:
	_book.data = _pages()
	if _book.player == null: # Left open at the newest line.
		_book.page = (_book.data.pages as Array).size() - 1 if not entries.is_empty() else 0
	_book._draw_page()


func _pages() -> Dictionary:
	var pages: Array = []
	for part_of: Array in [["Incidents", _known.lines], ["Tonight", entries]]:
		var lines: Array = part_of[1]
		for from: int in range(0, lines.size(), ON_PAGE):
			var page: Array = [{"title": part_of[0], "points": 44}, {"line": true}]
			for entry: Array in lines.slice(from, from + ON_PAGE):
				page.append({"small": entry[0]})
				page.append({"hand": entry[1], "points": 42})
			pages.append(page)
	return {"name": "the incident book", "style": "letter", "size": [0.2, 0.28], "pages": pages}


func _make_drawer() -> void:
	_drawer = pivot(Vector3(-0.32, 0.655, 0.0))
	rounded(Vector3(0.44, 0.1, 0.02), 0.005, Vector3(0, 0, 0.365), "hospital_birch", _drawer)
	tube([Vector3(-0.05, 0.005, 0.375), Vector3(-0.045, 0.005, 0.395), Vector3(0.045, 0.005, 0.395), Vector3(0.05, 0.005, 0.375)], 0.005, "chrome", _drawer)
	box(Vector3(0.41, 0.006, 0.38), Vector3(0, -0.044, 0.165), "hospital_birch", _drawer)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, 0.07, 0.38), Vector3(side * 0.205, -0.012, 0.165), "hospital_birch", _drawer)
	box(Vector3(0.41, 0.07, 0.01), Vector3(0, -0.012, -0.02), "hospital_birch", _drawer)
	# The good scissors.
	for side: float in [-1.0, 1.0]:
		var blade := pivot(Vector3(0.12, -0.036, 0.25), _drawer)
		blade.rotation.y = side * 0.12
		box(Vector3(0.012, 0.003, 0.11), Vector3(0, 0, -0.05), "chrome", blade)
		var ring: Array[Vector3] = []
		for i: int in 13:
			ring.append(Vector3(side * 0.016 + cos(TAU * i / 12.0) * 0.015, 0, 0.034 + sin(TAU * i / 12.0) * 0.02))
		tube(ring, 0.0035, "#23211f r0.4", blade)
	for note: Array in [["scissors", Vector3(0.12, -0.039, 0.08), 0.05], ["letter", Vector3(-0.09, -0.039, 0.12), -0.06]]:
		var sheet := Document.new()
		sheet.text = "hospital_night/" + String(note[0])
		sheet.position = note[1]
		sheet.rotation.y = note[2]
		_drawer.add_child(sheet)
	# A tin of gold stars.
	cylinder(0.03, 0.02, Vector3(-0.15, -0.031, 0.3), "#17307f r0.3 m0.4", _drawer)
	for i: int in 4:
		var star: Array[Vector2] = []
		for point: int in 10:
			var far := 0.011 if point % 2 == 0 else 0.0048
			star.append(Vector2(sin(point * PI / 5.0), cos(point * PI / 5.0)) * far)
		var made := part(Shapes.prism(PackedVector2Array(star), 0.0012, Blocks.material("#e0b040 r0.3 m0.7")), Vector3(-0.15 + sin(i * 1.8) * 0.012, -0.0195 + i * 0.0012, 0.3 + cos(i * 1.8) * 0.012), _drawer)
		made.rotation = Vector3(-PI / 2.0, i * 0.7, 0)
	handle("Take a gold star", Vector3(0.09, 0.05, 0.09), Vector3(-0.15, -0.02, 0.3), func(_player: Player) -> void:
		stars += 1
		sound("hospital_night_bell", _drawer.position, -20.0, 1.6)
		Captions.say(self, "A gold star, for staying up." if stars == 1 else "Another. Miss Greer will have counted them.", 2.6)
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.remark("Awarded one gold star, for staying up."), _drawer)
	_drawer_handle = handle("", Vector3(0.44, 0.11, 0.06), Vector3(0, 0, 0.385), func(_player: Player) -> void: _slide(not is_open), _drawer)
	_slide(false, true)


func _slide(now: bool, instant := false) -> void:
	is_open = now
	_drawer_handle.prompt = "Close the drawer" if now else "Open the drawer"
	var to := 0.34 if now else 0.0
	if instant:
		_drawer.position.z = to
		return
	sound("drawer_open" if now else "drawer_close", _drawer.position, -10.0)
	create_tween().tween_property(_drawer, "position:z", to, 0.4).set_trans(Tween.TRANS_SINE)
