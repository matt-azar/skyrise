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
		blocks.append({"small": "Please print."})
	return {"name": "admission form", "style": "typed", "paper": "ece4cc", "accent": "17307f", "size": [0.22, 0.32], "pages": [blocks]}


## The visitor's chart as it stands: the tests, and whatever else was noted.
static func chart_doc(node: Node) -> Dictionary:
	var hospital := Hospital.of(node)
	var kept := memory(node)
	var name := answer(kept, "name")
	var top: Array = [{"small": "HALE MEMORIAL HOSPITAL     BED 7", "center": true}, {"title": "Your chart", "center": true, "points": 58}, {"line": true}]
	top.append({"hand": (name if not name.is_empty() else "Not admitted") + (". " + answer(kept, "reason") + "." if not name.is_empty() else "."), "points": 40})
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
	top.append({"small": "%d of 10 tests completed. Tests may be done in any order. Ask at the front desk to be discharged." % done})
	var pages: Array = [top]
	var remarks: Array = hospital.remarks() if hospital != null else []
	if remarks.is_empty():
		pages.append(_remarks_page() + [{"hand": "None.", "points": 40}])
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


## The discharge summary, made from the form and what is on the chart.
static func letter_doc(node: Node) -> Dictionary:
	var hospital := Hospital.of(node)
	var kept := memory(node)
	var chart: Dictionary = hospital.chart() if hospital != null else {}
	var form: Dictionary = kept.get("front_form", {})
	var from: Dictionary = data().letter
	var blocks: Array = [{"small": "HALE MEMORIAL HOSPITAL", "center": true}, {"title": "Discharge summary", "center": true, "points": 46}, {"line": true}]
	if hospital != null:
		blocks.append({"small": "Discharged at %s" % hospital.clock_time()})
	var parts: Array = [String(from.admitted).format({"name": answer(kept, "name"), "reason": answer(kept, "reason").to_lower()}) if form.has("name") else from.no_form]
	parts.append(from.whole if chart.size() >= 10 else String(from.part).format({"done": chart.size()}))
	if int(form.get("valuables", 0)) > 0:
		parts.append(String(from.allergy).format({"allergy": answer(kept, "valuables").to_lower()}))
	for part: String in parts:
		blocks.append({"text": part, "points": 25})
	blocks.append({"small": "ADVICE"})
	blocks.append({"text": from.advice[clampi(int(form.get("reason", 0)), 0, 3)], "points": 25})
	if int(form.get("feeling", 0)) == 2:
		blocks.append({"text": from.poor, "points": 25})
	blocks.append({"hand": from.sign, "points": 58, "color": "17307f"})
	blocks.append({"small": "Night Supervisor"})
	var found: Array = [{"small": "FINDINGS", "center": true}, {"line": true}]
	for test: String in chart:
		found.append({"small": title(test).to_upper()})
		found.append({"text": chart[test].result, "points": 25})
	return {"name": "discharge summary", "style": "typed", "paper": "f3eedd", "accent": "17307f", "size": [0.216, 0.33], "pages": [blocks, found]}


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
	var long := node.mesh.get_aabb().get_longest_axis_size()
	if long < 0.8: # Small things aren't drawn from the far end of the lobby.
		node.visibility_range_end = 7.0 + long * 14.0
	if long < 0.25:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func ring(radius: float, count := 28) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in count + 1:
		path.append(Vector3(cos(TAU * i / count), sin(TAU * i / count), 0) * radius)
	return path
