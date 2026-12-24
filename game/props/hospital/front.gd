class_name HospitalFront
## Words, papers and small helpers for the hospital's front desk.

const WORDS := "res://data/hospital/front.json"
const COBALT := "#17307f r0.22"
const ENAMEL := "#ece9de r0.22"
const STEEL := "#b9bcbc r0.28 m0.85"
const BRASS := "#b58a3e r0.32 m0.85"
const BIRCH := "hospital_birch"
const LEATHER := "#4c1712 r0.5"
const RUBBER := "#1c1a19 r0.8"
const BLACK := "#1d1a18 r0.4"
const PAPER := "#ece4cc r0.9"
const INK := Color("25356b")
const LINE := 35 ## Letters of a result that fit on a line of the chart.

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(WORDS)
	return _data


## What the areas keep, or a scrap that is thrown away.
static func memory(node: Node) -> Dictionary:
	var hospital := Hospital.of(node)
	return hospital.memory if hospital != null else {}


static func player_of(node: Node) -> Player:
	return node.get_tree().get_first_node_in_group(&"player") as Player if node.is_inside_tree() else null


static func distance(node: Node3D) -> float:
	var player := player_of(node)
	return player.global_position.distance_to(node.global_position) if player != null else INF


## What was answered to a question on the form, or "".
static func answer(kept: Dictionary, id: String) -> String:
	var form: Dictionary = kept.get("front_form", {})
	if not form.has(id):
		return ""
	for question: Dictionary in data().form:
		if question.id == id:
			return question.answers[clampi(int(form[id]), 0, 3)]
	return ""


static func form_doc(answers: Dictionary) -> Dictionary:
	var blocks: Array = [{"small": "HALE MEMORIAL HOSPITAL     FORM 39", "center": true}, {"title": "Admission", "center": true, "points": 62}, {"line": true}]
	for question: Dictionary in data().form:
		blocks.append({"small": question.asks})
		var said := String(question.answers[int(answers[question.id])]) if answers.has(question.id) else " "
		blocks.append({"hand": said, "points": 50})
	blocks.append({"line": true})
	if answers.size() >= (data().form as Array).size():
		blocks.append({"stamp": "BED 7", "points": 60, "color": "17307f"})
	else:
		blocks.append({"small": "Please print. If you would rather not say, say so."})
	return {"name": "admission form", "style": "typed", "paper": "ece4cc", "accent": "17307f", "size": [0.22, 0.32], "pages": [blocks]}


## The visitor's chart as it stands: the tests, and whatever else was noted.
static func chart_doc(node: Node) -> Dictionary:
	var hospital := Hospital.of(node)
	var kept := memory(node)
	var name := answer(kept, "name")
	var top: Array = [{"small": "HALE MEMORIAL HOSPITAL     BED 7", "center": true}, {"title": "Your chart", "center": true, "points": 58}, {"line": true}]
	top.append({"hand": (name if not name.is_empty() else "Not admitted. Looked after anyway") + (". " + answer(kept, "reason") + "." if not name.is_empty() else "."), "points": 40})
	var rows: Array = []
	for test: Array in Hospital.data().tests:
		var found := hospital.result(test[0]) if hospital != null else ""
		var lines := fold(found if not found.is_empty() else ".  .  .", LINE)
		for i: int in lines.size():
			rows.append([String(test[1]) if i == 0 else "", lines[i]])
	for row: Array in rows:
		row[0] = String(row[0]).rpad(17)
	top.append({"columns": rows, "points": 20})
	top.append({"line": true})
	var done := hospital.tests_done() if hospital != null else 0
	top.append({"small": "%d of 10 done, in any order. The front desk will discharge you whenever you like." % done})
	var pages: Array = [top]
	var remarks: Array = hospital.remarks() if hospital != null else []
	if remarks.is_empty():
		pages.append(_remarks_page() + [{"hand": "Nothing to remark on. Remarkable.", "points": 40}])
	var left := 0.0
	for remark: Array in remarks.slice(-30):
		var line := "%s   %s" % [remark[0], remark[1]]
		var tall := Lettering.font("hand").get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, DocumentPage.WIDTH - 2 * DocumentPage.MARGIN, 36).y + 18
		if tall > left:
			pages.append(_remarks_page())
			left = 880.0
		left -= tall
		(pages[-1] as Array).append({"hand": line, "points": 36})
	return {"name": "your chart", "style": "typed", "paper": "f0ead6", "accent": "17307f", "size": [0.23, 0.33], "pages": pages}


static func _remarks_page() -> Array:
	return [{"title": "Remarks", "center": true, "points": 52}, {"line": true}]


static func fold(text: String, most: int) -> PackedStringArray:
	var lines := PackedStringArray([""])
	for word: String in text.split(" "):
		if lines[-1].length() + word.length() + 1 > most and not lines[-1].is_empty():
			lines.append(word)
		else:
			lines[-1] += (" " if not lines[-1].is_empty() else "") + word
	return lines


## The discharge letter, made from what is really on the chart. `turn` varies the words.
static func letter_doc(node: Node, turn: int) -> Dictionary:
	var hospital := Hospital.of(node)
	var kept := memory(node)
	var chart: Dictionary = hospital.chart() if hospital != null else {}
	var done := chart.size()
	var whole := done >= 10
	var from: Dictionary = data().ten if whole else data().letter
	var name := answer(kept, "name")
	var parts: Array = []
	if whole:
		parts = (from.text as Array).duplicate()
	else:
		var form: Dictionary = kept.get("front_form", {})
		parts.append(from.reason[clampi(int(form.reason), 0, 3)] if form.has("reason") else from.no_form)
		parts.append(String(from.few if done <= 3 else from.half if done <= 6 else from.most).format({"done": done, "left": 10 - done}))
		var tests := chart.keys()
		for i: int in mini(2, tests.size()):
			var test: String = tests[(turn * 3 + i * (1 + tests.size() / 2)) % tests.size()]
			parts.append(String(from.finding[(turn + i) % 3]).format({"test": title(test), "result": String(chart[test].result).trim_suffix(".")}))
		parts.append(from.advice[turn % 4])
		parts.append(from.close[turn % 3])
	if done == 1:
		parts[1] = String(parts[1]).replace("1 of our ten tests", "one of our ten tests")
	var blocks: Array = [{"small": "HALE MEMORIAL HOSPITAL", "center": true}, {"small": "Thirty-ninth floor. Always open", "center": true}, {"line": true}, {"small": hospital.clock_time() + " in the morning" if hospital != null else "4:00 in the morning"}]
	var who := name if not name.is_empty() else "Visitor"
	blocks.append({"text": String(from.greeting).format({"name": who.left(1).to_lower() + who.substr(1) if who.begins_with("The ") or who.begins_with("A ") else who}), "points": 25})
	for part: String in parts:
		blocks.append({"text": part, "points": 25})
	blocks.append({"hand": from.sign, "points": 58, "color": "17307f"})
	blocks.append({"small": "Night Supervisor"})
	var found: Array = [{"small": "FINDINGS", "center": true}, {"line": true}]
	for test: String in chart:
		found.append({"small": title(test).to_upper()})
		found.append({"text": chart[test].result, "points": 25})
	return {"name": "discharge letter", "style": "typed", "paper": "f3eedd", "accent": "17307f", "size": [0.216, 0.33], "pages": [blocks, found]}


static func title(test: String) -> String:
	for known: Array in Hospital.data().tests:
		if known[0] == test:
			return known[1]
	return test


## A paper the player can carry and read. `about` names what it is, for others.
static func paper(id: String, sheet: Dictionary) -> Held:
	var held := OfficePaper.make(sheet)
	held.id = StringName(id)
	return held


## Any still parts under a node, joined so that they draw as one.
static func still(parent: Node3D, made: BowlingAssembly, at := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = made.build()
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


static func ring(radius: float, count := 28) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in count + 1:
		path.append(Vector3(cos(TAU * i / count), sin(TAU * i / count), 0) * radius)
	return path
