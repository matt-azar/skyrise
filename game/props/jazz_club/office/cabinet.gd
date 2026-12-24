class_name LullOfficeCabinet
extends Prop
## A filing cabinet with four drawers. One is open at a time, or the whole thing tips.

const DRAWERS: Dictionary[String, Array] = {
	"people": [["BAND", "jazz_office/band"], ["LANDLORD", "jazz_office/landlord"], ["TUESDAYS", "jazz_office/tuesdays"], ["HATS, LOST", "One bowler. One beret. One very small top hat, with teeth marks."]],
	"money": [["PAID", "jazz_office/paid"], ["UNPAID", "Empty. He is proud of this one."], ["COMBINATION", "jazz_office/plain"], ["LUNCH", "Half a pastrami on rye, filed under L."]],
}
const OUT := 0.36

@export_enum("people", "money") var which := "people"

var open := -1

var _drawers: Array[Node3D] = []
var _pulls: Array[Interactable] = []
var _things: Array[Interactable] = []


func _ready() -> void:
	remember()
	var green := "#4a5548 r0.5 m0.3"
	for i: int in 4:
		var y := 1.15 - i * 0.311
		var drawer := pivot(Vector3(0, y, 0.29))
		rounded(Vector3(0.43, 0.296, 0.02), 0.005, Vector3(0, 0, 0.01), green, drawer)
		rounded(Vector3(0.1, 0.045, 0.006), 0.002, Vector3(0, 0.055, 0.022), "#b8924e r0.32 m0.9", drawer)
		box(Vector3(0.088, 0.033, 0.002), Vector3(0, 0.055, 0.0255), "#efe6cc r0.8", drawer)
		words(DRAWERS[which][i][0], 0.014, Vector3(0, 0.055, 0.0272), Color("26241f"), "typed", drawer).visibility_range_end = 6.0
		tube([Vector3(-0.045, -0.025, 0.02), Vector3(-0.04, -0.03, 0.042), Vector3(0.04, -0.03, 0.042), Vector3(0.045, -0.025, 0.02)], 0.005, "#b8924e r0.32 m0.9", drawer)
		box(Vector3(0.4, 0.008, 0.54), Vector3(0, -0.13, -0.27), "#5a6558 r0.6 m0.3", drawer)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.006, 0.16, 0.54), Vector3(side * 0.2, -0.05, -0.27), "#5a6558 r0.6 m0.3", drawer)
		var folders: Array = []
		var full := String(DRAWERS[which][i][0]) not in ["UNPAID", "LUNCH", "HATS, LOST"]
		for k: int in (13 if full else 0):
			folders.append([Blocks.box_mesh(Vector3(0.36, 0.2 + 0.012 * (k % 3), 0.004), ["#c9a566 r0.9", "#bd9a5c r0.9", "#d2b076 r0.9"][k % 3]), Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, -0.02, -0.08 - k * 0.032))])
		if full:
			drawer.add_child(MeshInstance3D.new())
			(drawer.get_child(-1) as MeshInstance3D).mesh = LullAlley.joined(folders)
		elif String(DRAWERS[which][i][0]) == "LUNCH":
			box(Vector3(0.2, 0.002, 0.2), Vector3(0, -0.12, -0.14), "#ece4cc r0.9", drawer)
			for layer: int in 3:
				rounded(Vector3(0.12, 0.02, 0.09), 0.008, Vector3(0, -0.108 + layer * 0.02, -0.14), ["#8a5a34 r0.95", "#a04a40 r0.7", "#8a5a34 r0.95"][layer], drawer)
		elif String(DRAWERS[which][i][0]) == "HATS, LOST":
			lathe([Vector2(0.06, 0.0), Vector2(0.1, 0.004), Vector2(0.105, 0.012), Vector2(0.07, 0.01), Vector2(0.066, 0.05), Vector2(0.03, 0.08), Vector2(0, 0.082)], Vector3(-0.06, -0.12, -0.2), "#17151a r0.8", drawer)
			lathe([Vector2(0.024, 0.0), Vector2(0.036, 0.002), Vector2(0.024, 0.004), Vector2(0.026, 0.05), Vector2(0, 0.05)], Vector3(0.1, -0.12, -0.1), "#17151a r0.5", drawer)
		_drawers.append(drawer)
		_pulls.append(handle("", Vector3(0.43, 0.29, 0.06), Vector3(0, 0, 0.03), func(_by: Player) -> void: slide(i), drawer))
		var inside := String(DRAWERS[which][i][1])
		if inside.begins_with("jazz_office/"):
			var sheet := LullOffice.page(self, inside, Vector3(0, 0.105, -0.17), 0.0, drawer)
			sheet.rotation.x = 0.35
			_things.append(sheet)
		else:
			_things.append(handle("Look in the drawer", Vector3(0.36, 0.1, 0.26), Vector3(0, 0.03, -0.17), func(_by: Player) -> void: Captions.say(self, inside, 5.0), drawer))
	_show(true)


func slide(i: int) -> void:
	sound("office80_drawer_close" if open == i else "office80_drawer_open", _drawers[i].position, -8.0)
	open = -1 if open == i else i
	_show(false)


func _show(instant: bool) -> void:
	for i: int in 4:
		var out := i == open
		_pulls[i].prompt = "Close the drawer" if out else "Open \"%s\"" % String(DRAWERS[which][i][0]).capitalize()
		LullOffice.allow(_things[i], out)
		_things[i].visible = out
		var to := 0.29 + (OUT if out else 0.0)
		if instant:
			_drawers[i].position.z = to
		else:
			create_tween().tween_property(_drawers[i], ^"position:z", to, 0.45).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	open = int(state)
	_show(true)
