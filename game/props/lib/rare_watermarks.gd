extends LibRareBench
## A table with a lit glass. Sheets of old paper lie in a stack. Held to the light
## each shows its maker's mark, to be found in the book beside it.

const PLACE := Vector3(0, 0.853, 0.0)
const PAPER := Vector2(0.24, 0.319)
const MARKS := 6
const NAMES: Array[String] = ["bull's head", "hand and star", "foolscap", "post horn", "anchor", "pot", "lantern"]
## The order in the stack, and what the book says.
const SHEETS: Array[int] = [2, 0, 5, 3, 1, 4, 6]
const FACTS: Array[String] = [
	"The bull's head. Germany and Italy, fourteen and fifteen hundreds. Gutenberg bought it by the bale.",
	"The hand and star. Genoa. Half the letters of the sixteenth century were waved at by it.",
	"Foolscap. The size is still called after the fool.",
	"The post horn. It meant that the paper was good enough for a letter.",
	"The anchor in a ring. Venice, and it went everywhere the ships did.",
	"The pot. France, made for England, which had no paper of its own worth stealing.",
	"A lantern. It isn't in the book. It is over the front door.",
]
const HINT := "[A] [D]  Another sheet     [Mouse]  Find its mark in the book, and click it"

var sheet := 0
var matched: Dictionary[int, bool] = {}

var _paper: MeshInstance3D
var _look: ShaderMaterial
var _light: ShaderMaterial
var _rings: Array[MeshInstance3D] = []
var _through := 0.0
var _wrong := 0


func _ready() -> void:
	remember()
	surface = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(6)), PLACE)
	reach = Vector2(0.52, 0.24)
	set_up("Hold paper to the light", HINT, Vector3(1.16, 0.16, 0.56), Vector3(0, 0.89, 0), over(Vector2(-0.12, 0.09), 0.62), over(Vector2(-0.12, 0)), 48.0)
	work_light(over(Vector2(0.15, 0.0), 0.35), 0.35, 1.3, Color("ffe2b0"))
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/lib/rare_sheet.gdshader") as Shader
	var marks := load("res://art/grand_library/rare/watermarks.png") as Texture2D
	_look.set_shader_parameter(&"marks", marks)
	_look.set_shader_parameter(&"parchment", load("res://art/textures/moby_library/paper.jpg"))
	var plane := PlaneMesh.new()
	plane.size = PAPER
	_paper = part(plane, Vector3.ZERO)
	_paper.material_override = _look
	_paper.transform = surface.translated_local(Vector3(0.12, 0.004, 0))
	# The book of marks, with six drawings
	var ink := ShaderMaterial.new()
	ink.shader = load("res://game/props/lib/rare_marks.gdshader") as Shader
	ink.set_shader_parameter(&"marks", marks)
	for i: int in MARKS:
		var spot := _spot(i)
		var drawn := QuadMesh.new()
		drawn.size = Vector2(0.066, 0.0877)
		drawn.orientation = PlaneMesh.FACE_Y
		var one := part(drawn, Vector3.ZERO)
		one.transform = surface.translated_local(Vector3(spot.x, 0.0175, spot.y))
		one.material_override = ink
		one.set_instance_shader_parameter(&"which", float(i))
		one.visibility_range_end = 4.0
		var label := words(NAMES[i], 0.0085, Vector3.ZERO, Color("4a3220"), "serif_italic")
		label.transform = surface * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(spot.x, 0.0178, spot.y + 0.051))
		label.visibility_range_end = 3.0
		var tick := part(Ironwork.join([[Ironwork.box(Vector3(0.004, 0.0004, 0.012), 0.0, "#8f2a20 r0.8"), Transform3D(Basis(Vector3.UP, 0.6), Vector3(-0.005, 0, 0.002))], [Ironwork.box(Vector3(0.004, 0.0004, 0.024), 0.0, "#8f2a20 r0.8"), Transform3D(Basis(Vector3.UP, -0.6), Vector3(0.004, 0, -0.003))]]), Vector3.ZERO)
		tick.transform = surface.translated_local(Vector3(spot.x + 0.028, 0.0182, spot.y - 0.034))
		tick.visible = false
		_rings.append(tick)
	_show()


func _spot(i: int) -> Vector2:
	return Vector2(-0.455 + (i % 3) * 0.088, -0.075 + (i / 3) * 0.125)


func capture() -> Dictionary:
	return {"sheet": sheet, "matched": matched.keys()}


func restore(state: Dictionary) -> void:
	sheet = clampi(int(state.get("sheet", 0)), 0, SHEETS.size() - 1)
	for one: Variant in state.get("matched", []):
		matched[int(one)] = true
	_show()


func _show() -> void:
	_look.set_shader_parameter(&"which", float(SHEETS[sheet]))
	for i: int in MARKS:
		_rings[i].visible = matched.has(i)


func change(step: int) -> void:
	sheet = posmod(sheet + step, SHEETS.size())
	_wrong = 0
	_through = 0.0
	sound("lib_rare_parchment", PLACE, -12.0, 1.25)
	_show()


## Points to a mark in the book. True if it is this sheet's.
func point(mark: int) -> bool:
	var mine := SHEETS[sheet]
	if mark == mine:
		matched[mark] = true
		sound("lib_rare_pen", PLACE, -8.0)
		Captions.say(self, FACTS[mark], 5.0)
		_show()
		if matched.size() >= MARKS and not matched.has(MARKS):
			Captions.say(self, FACTS[mark] + " One sheet is left over.", 6.0)
		return true
	_wrong += 1
	if mine == MARKS and _wrong >= 2:
		matched[MARKS] = true
		Captions.say(self, FACTS[MARKS], 5.0)
	else:
		Captions.say(self, "Not the %s. Look where the paper is thin." % NAMES[mark], 3.0)
	return false


func _started() -> void:
	_through = 0.0


func _stopped() -> void:
	_look.set_shader_parameter(&"through", 0.55)


func _key(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		change(1)
	elif event.is_action_pressed(&"left"):
		change(-1)


func _grip() -> void:
	for i: int in MARKS:
		if (hand - _spot(i)).abs() < Vector2(0.042, 0.055) and absf(hand.x - _spot(i).x) < 0.042 and absf(hand.y - _spot(i).y) < 0.055:
			point(i)
			return
	if hand.x > -0.02:
		change(1)


func _work(delta: float, _held: bool) -> void:
	_through = move_toward(_through, 1.0, delta * 1.6)
	_look.set_shader_parameter(&"through", _through)
