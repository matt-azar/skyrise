class_name CathedralCloisterPress
extends Prop
## The vestment press. Each wide drawer holds the chasuble and stole for one color of the church's year,
## laid flat. What is in the open one can be hung on the stand beside it.

const COLORS: Array[Array] = [ # Id, the label, the cloth, when it is worn
	["white", "White", "#e6dfcc", "White, for Christmas, Easter, and the feasts of Our Lady."],
	["red", "Red", "#8c1018", "Red, for Pentecost and for the feasts of martyrs."],
	["green", "Green", "#1d5a34", "Green, for the ordinary Sundays of the year."],
	["violet", "Violet", "#45206a", "Violet, for Advent and Lent."],
	["rose", "Rose", "#c77a86", "Rose, for one Sunday in Advent and one in Lent."],
	["black", "Black", "#1b1a1d", "Black, for Good Friday and for funerals."],
]
const WIDE := 1.94
const HIGH := 0.146

var open := -1

var _drawers: Array[Node3D] = []
var _folded: Array[Node3D] = []
var _pulls: Array[Interactable] = []
var _hang: Interactable

func _ready() -> void:
	add_to_group(&"cathedral_press")
	for i: int in COLORS.size():
		var y := 0.085 + (COLORS.size() - 1 - i) * HIGH
		var drawer := pivot(Vector3(0, y, 0.43))
		var made := BowlingAssembly.new()
		made.box(Vector3(WIDE + 0.02, HIGH - 0.01, 0.025), Vector3(0, HIGH / 2.0, 0.405), CathedralCloister.OAK)
		made.box(Vector3(WIDE - 0.02, 0.012, 0.8), Vector3(0, 0.012, 0), "#7a5a3a r0.8")
		for side: float in [-1.0, 1.0]:
			made.box(Vector3(0.015, HIGH - 0.04, 0.8), Vector3(side * (WIDE / 2.0 - 0.01), HIGH / 2.0 - 0.01, 0), "#7a5a3a r0.8")
			made.tube([Vector3(side * 0.6 - 0.05, HIGH * 0.55, 0.418), Vector3(side * 0.6 - 0.045, HIGH * 0.4, 0.44), Vector3(side * 0.6 + 0.045, HIGH * 0.4, 0.44), Vector3(side * 0.6 + 0.05, HIGH * 0.55, 0.418)], 0.005, CathedralCloister.BRASS, 6)
		made.box(Vector3(0.17, 0.05, 0.004), Vector3(0, HIGH / 2.0, 0.419), "#dccfae r0.9")
		part(made.build(), Vector3.ZERO, drawer)
		var tag := words(String(COLORS[i][1]), 0.034, Vector3(0, HIGH / 2.0, 0.4225), Color("2a2622"), "serif", drawer)
		tag.shaded = true
		tag.visibility_range_end = 6.0
		var inside := pivot(Vector3(0, 0.018, 0), drawer)
		# The chasuble lies on its face, so that the cross on its back shows.
		var robe := part(CathedralCloister.scan("cathedral_cloister_chasuble"), Vector3.ZERO, inside)
		robe.basis = Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)).scaled_local(Vector3(1, 1, 0.13))
		robe.position = Vector3(0.93, 0.030, -0.02)
		robe.material_override = cloth(COLORS[i][0])
		var stole := part(LibThings.mesh("cloister_stole", "cloth", "cathedral"), Vector3(-0.52, 0.004, 0.0), inside)
		stole.rotation.y = PI / 2.0
		stole.scale = Vector3(0.58, 1, 1.0)
		stole.material_override = Blocks.material(String(COLORS[i][2]) + " r0.75")
		var trim := part(LibThings.mesh("cloister_stole", "gold", "cathedral"), Vector3(-0.52, 0.004, 0.0), inside)
		trim.rotation.y = PI / 2.0
		trim.scale = stole.scale
		inside.hide()
		_drawers.append(drawer)
		_folded.append(inside)
		_pulls.append(handle("", Vector3(WIDE, HIGH - 0.01, 0.06), Vector3(0, HIGH / 2.0, 0.42), func(_player: Player) -> void: pull(i), drawer))
	_hang = handle("", Vector3(1.6, 0.12, 0.42), Vector3.ZERO, _wear)
	_ask()


static func cloth(id: String) -> ShaderMaterial:
	for row: Array in COLORS:
		if row[0] == id:
			return CathedralCloister.vestment(Color(String(row[2])))
	return cloth("white")


func pull(i: int) -> void:
	var was := open
	open = -1 if was == i else i
	for k: int in [was, open]:
		if k < 0:
			continue
		var out := k == open
		_folded[k].show()
		var slide := create_tween()
		slide.tween_property(_drawers[k], ^"position:z", 0.43 + (0.5 if out else 0.0), 0.6).set_trans(Tween.TRANS_SINE)
		if not out:
			slide.tween_callback(_folded[k].hide)
	sound("drawer_open" if open >= 0 else "drawer_close", Vector3(0, 0.5, 0.8), -8.0, 0.7)
	if open >= 0:
		Captions.say(self, String(COLORS[open][3]))
	_ask()


func _ask() -> void:
	for i: int in COLORS.size():
		_pulls[i].prompt = ("Close " if i == open else "Open ") + "the %s drawer" % String(COLORS[i][1]).to_lower()
	CathedralCloister.allow(_hang, open >= 0)
	if open >= 0:
		_hang.prompt = "Hang the %s chasuble on the stand" % String(COLORS[open][1]).to_lower()
		_hang.position = Vector3(0, _drawers[open].position.y + 0.1, 1.08)


func _wear(_player: Player) -> void:
	var stand := get_tree().get_first_node_in_group(&"cathedral_robe") as CathedralCloisterRobe
	if stand != null and open >= 0:
		stand.wear(String(COLORS[open][0]))
		sound("rome_caesar_cloth", Vector3(0, 0.6, 0.8), -6.0)
