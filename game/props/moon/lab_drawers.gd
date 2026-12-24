extends Prop
## A cabinet of shallow drawers: what was collected before today, and what else ends up in a drawer.

const COLUMNS := 2
const ROWS := 6
const EACH := Vector3(0.665, 0.165, 0.5)
const LABELS: Array[String] = ["1966  A-L", "1966  M-Z", "1967", "1967 (GOOD ONES)", "1968  A-F", "1968  THE REST", "TOOLS", "GOLF BALLS, T.L.", "DUST, FINE", "DUST, OTHER", "STRING", "NOT ROCKS"]
const SAYS: Array[String] = ["Basalt, basalt, basalt.", "More basalt.", "Each in its own little box, with its own little number.", "These are the good ones. They look like the others.", "Small gray stones, sorted by gray.", "Unsorted, with a note: SORRY.", "Hammers, brushes, a lens.", "Six dozen, and one lemon.", "Fine dust.", "It looks the same as the fine dust.", "String. Pokorny saves it.", "A sandwich, labeled 1968. Do not eat."]

var open := -1
var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in COLUMNS * ROWS:
		var at := Vector3((i % COLUMNS - 0.5) * 0.69, 1.03 - (i / COLUMNS) * 0.173, 0.0)
		var drawer := pivot(at)
		rounded(Vector3(EACH.x, EACH.y, 0.018), 0.005, Vector3(0, 0, 0.268), "#8fa392 r0.5", drawer)
		rounded(Vector3(0.14, 0.016, 0.022), 0.006, Vector3(0, -0.035, 0.284), "#b4b9bb r0.38 m0.75", drawer)
		box(Vector3(0.2, 0.034, 0.002), Vector3(0, 0.03, 0.278), "#e8e2d0 r0.9", drawer)
		words(LABELS[i], 0.018, Vector3(0, 0.03, 0.2795), Color("26241f"), "typed", drawer)
		box(Vector3(EACH.x - 0.03, 0.01, EACH.z), Vector3(0, -0.07, 0.01), "#c9c6ba r0.8", drawer)
		for x: float in [-0.315, 0.315]:
			box(Vector3(0.008, 0.09, EACH.z), Vector3(x, -0.03, 0.01), "#b4b9bb r0.4 m0.6", drawer)
		_drawers.append(drawer)
		_handles.append(handle("Open drawer: " + LABELS[i].to_lower(), Vector3(EACH.x, EACH.y, 0.05), Vector3(0, 0, 0.29), func(_player: Player) -> void: _pull(i), drawer))
	remember()


func _fill(i: int) -> void:
	var drawer := _drawers[i]
	if drawer.has_node(^"Inside"):
		return
	var inside := pivot(Vector3(0, -0.064, 0.02), drawer)
	inside.name = "Inside"
	match i:
		6:
			tube([Vector3(-0.2, 0.015, 0.1), Vector3(0.05, 0.015, 0.06)], 0.011, "#b08a5c r0.6", inside)
			rounded(Vector3(0.03, 0.03, 0.12), 0.006, Vector3(0.06, 0.018, 0.06), "#8b9194 r0.3 m0.8", inside)
			tube([Vector3(-0.18, 0.014, -0.04), Vector3(0.0, 0.014, -0.08)], 0.009, "#d2571e r0.5", inside)
			rounded(Vector3(0.06, 0.02, 0.04), 0.006, Vector3(0.03, 0.014, -0.085), "#c9b48a r1", inside)
			cylinder(0.045, 0.012, Vector3(0.2, 0.008, -0.05), "#b4b9bb r0.3 m0.8", inside)
			cylinder(0.038, 0.014, Vector3(0.2, 0.009, -0.05), "#cfe0dc r0.05 a0.4", inside)
		7:
			for n: int in 40:
				ball(0.0215, Vector3(-0.26 + (n % 10) * 0.052, 0.022, 0.13 - (n / 10) * 0.052), "#f2f0e8 r0.4" if n != 27 else "#e8cf3a r0.6", inside)
		8, 9:
			for n: int in 6:
				lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.042, 0.05), Vector2(0.036, 0.056), Vector2(0, 0.056)], Vector3(-0.2 + (n % 3) * 0.2, 0.002, 0.09 - (n / 3) * 0.15), "#%s r1" % ["8d8a84", "7a7771", "8a8781"][n % 3], inside)
		10:
			for n: int in 5:
				lathe([Vector2(0.02, 0), Vector2(0.05, 0.004), Vector2(0.056, 0.022), Vector2(0.05, 0.04), Vector2(0.02, 0.044)], Vector3(-0.22 + n * 0.11, 0.001, 0.06 - (n % 2) * 0.12), ["#c9b48a r1", "#b8a06c r1", "#d8ceb0 r1"][n % 3], inside)
		11:
			rounded(Vector3(0.13, 0.016, 0.12), 0.007, Vector3(-0.12, 0.012, 0.03), "#c89a5c r1", inside)
			rounded(Vector3(0.135, 0.008, 0.125), 0.004, Vector3(-0.12, 0.023, 0.03), "#d9826a r0.7", inside)
			rounded(Vector3(0.13, 0.016, 0.12), 0.007, Vector3(-0.118, 0.034, 0.031), "#c89a5c r1", inside)
			tube([Vector3(0.1, 0.006, 0.08), Vector3(0.2, 0.006, 0.02), Vector3(0.12, 0.006, -0.06)], 0.004, "#c22a1a r0.5", inside)
			cylinder(0.02, 0.004, Vector3(0.22, 0.004, 0.09), "#b87333 r0.4 m0.8", inside)
		_:
			for n: int in 12:
				var at := Vector3(-0.24 + (n % 4) * 0.16, 0.0, 0.13 - (n / 4) * 0.13)
				box(Vector3(0.13, 0.008, 0.1), at + Vector3(0, 0.004, 0), "#e8e2d0 r0.9", inside)
				var gray := 0.24 + 0.05 * ((n * 7 + i * 3) % 6)
				var stone := rounded(Vector3(0.05 + 0.006 * ((n * 5 + i) % 5), 0.034, 0.045), 0.013, at + Vector3(0, 0.024, 0), "#%s r1" % Color(gray, gray, gray * 0.97).to_html(false), inside)
				stone.rotation = Vector3(0.2 * sin(n), n * 1.7 + i, 0.2 * cos(n * 2.0))
	Blocks.light_from_probes(inside)


func _pull(i: int) -> void:
	if open >= 0 and open != i:
		_slide(open, false)
	var now := open != i
	open = i if now else -1
	_slide(i, now)
	if now:
		Captions.say(self, SAYS[i])


func _slide(i: int, now: bool) -> void:
	if now:
		_fill(i)
	sound("moon_lab_drawer", _drawers[i].position, -10.0, 1.15 if now else 1.3)
	_handles[i].prompt = ("Close drawer: " if now else "Open drawer: ") + LABELS[i].to_lower()
	create_tween().tween_property(_drawers[i], ^"position:z", 0.33 if now else 0.0, 0.4).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	open = int(state)
	if open >= 0 and open < _drawers.size():
		_fill(open)
		_drawers[open].position.z = 0.33
		_handles[open].prompt = "Close drawer: " + LABELS[open].to_lower()
