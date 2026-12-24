extends Prop
## Ink that climbs a strip of paper in a jar and comes apart in colors. Five inks
## from round the hospital, and a line to hang the strips on. The origin is on the bench top.

## Whose ink, what it turned out to hold, its colors, and how high each climbs.
const INKS: Array[Array] = [
	["Miss Greer's black", "Cobalt, rose, and a little gold. She would rather you did not mention it.", ["#2848b8", "#c83870", "#e0a020", "#6a4a90"], [0.42, 0.62, 0.86, 0.3]],
	["Dr. Farrow's brown", "Orange, green and most of a cup of tea.", ["#c86a20", "#4a8a38", "#a87838", "#803018"], [0.8, 0.5, 0.64, 0.3]],
	["Mr. Lindqvist's label ink", "Black. Black all the way up. He is thorough.", ["#383434", "#484444", "#2c2828", "#585250"], [0.35, 0.55, 0.45, 0.78]],
	["Miss Vale's own violet", "Pink and blue, holding on to each other.", ["#d83888", "#2c60d0", "#a040b8", "#e878a0"], [0.72, 0.56, 0.64, 0.84]],
	["The ink on the visitor's chart", "Every color there is.", ["#d02838", "#e0a820", "#2f9a50", "#2c50c8"], [0.86, 0.7, 0.52, 0.34]],
]
const SECONDS := 20.0
const JAR := Vector3(0.0, 0.0, 0.05)
const STRIP := Vector2(0.038, 0.2)

var ink := 0
var climb := 0.0
var hung: Array[int] = []

var _paper: MeshInstance3D
var _look: ShaderMaterial
var _pegs: Array[MeshInstance3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	set_process(false)
	var parts: Array[Array] = [
		[HospitalLab.glass([Vector2(0, 0), Vector2(0.046, 0), Vector2(0.05, 0.005), Vector2(0.05, 0.225), Vector2(0.056, 0.232)] as Array[Vector2], 1.0, "glass", 28), JAR],
		[Blocks.cylinder_mesh(Vector3(0.092, 0.018, 0.092), "#bcd4e8 r0.05 a0.6"), JAR + Vector3(0, 0.012, 0)],
		[Blocks.cylinder_mesh(Vector3(0.006, 0.12, 0.006), HospitalLab.STEEL), HospitalLab.turned(JAR + Vector3(0, 0.236, 0), Vector3(0, 0, 90))],
		[Blocks.rounded_mesh(Vector3(0.05, 0.02, 0.012), 0.003, "hospital_birch"), JAR + Vector3(0, 0.228, 0.002)],
	]
	for side: float in [-1.0, 1.0]:
		parts.append([Blocks.cylinder_mesh(Vector3(0.012, 0.47, 0.012), HospitalLab.STEEL), Vector3(side * 0.24, 0.235, -0.13)])
		parts.append([Blocks.rounded_mesh(Vector3(0.09, 0.014, 0.1), 0.005, HospitalLab.BLACK), Vector3(side * 0.24, 0.007, -0.12)])
	parts.append([Shapes.tube(PackedVector3Array([Vector3(-0.24, 0.455, -0.13), Vector3(-0.1, 0.443, -0.13), Vector3(0.1, 0.443, -0.13), Vector3(0.24, 0.455, -0.13)]), 0.0016, Blocks.material("#d8d0bc r0.9"), 5), Vector3.ZERO])
	for i: int in INKS.size(): # Five small ink bottles.
		var dye := String((INKS[i][2] as Array)[0])
		parts.append([HospitalLab.glass(HospitalLab.BOTTLE, 0.42, dye + " r0.15", 14), Vector3(0.12 + 0.034 * (i % 3), 0, 0.05 + 0.036 * (i / 3))])
	part(HospitalLab.joined(parts), Vector3.ZERO)
	_look = _strip_look(0)
	_paper = _strip(_look)
	_paper.position = JAR + Vector3(0, 0.124, 0)
	for i: int in INKS.size():
		var strip := _strip(_strip_look(i))
		strip.position = Vector3((i - 2) * 0.088, 0.335, -0.127)
		strip.rotation.z = [0.02, -0.03, 0.01, 0.03, -0.02][i]
		(strip.material_override as ShaderMaterial).set_shader_parameter(&"climb", 1.0)
		_pegs.append(strip)
		rounded(Vector3(0.008, 0.03, 0.012), 0.002, Vector3(0, 0.106, 0), "hospital_birch", strip)
	_handle = handle("", Vector3(0.2, 0.26, 0.16), JAR + Vector3(0, 0.13, 0.02), func(_player: Player) -> void: use())
	_show()


func capture() -> Dictionary:
	return {"ink": ink, "climb": climb, "hung": hung}


func restore(state: Dictionary) -> void:
	ink = clampi(int(state.get("ink", 0)), 0, INKS.size() - 1)
	climb = 1.0 if float(state.get("climb", 0.0)) > 0.0 else 0.0 # It had all night.
	hung.clear()
	for which: Variant in state.get("hung", []) as Array:
		hung.append(int(which))
	_show()


## Dots the paper, or hangs up a finished strip and sets out the next.
func use() -> void:
	if climb <= 0.0:
		climb = 0.001
		sound("hospital_lab_drop", JAR, -10.0, 1.3)
		set_process(true)
	elif climb >= 1.0:
		if not hung.has(ink):
			hung.append(ink)
		sound("moby_hold_paper", JAR, -12.0)
		ink = (ink + 1) % INKS.size()
		climb = 0.0
		if hung.size() == INKS.size() and ink == 0:
			var hospital := Hospital.of(self)
			if hospital != null:
				hospital.remark("Took five inks apart. Nobody's black was black.")
	else:
		Captions.say(self, "It climbs at its own pace.", 2.5)
	_show()


func _process(delta: float) -> void:
	climb = minf(climb + delta / SECONDS * (1.6 - climb), 1.0)
	_look.set_shader_parameter(&"climb", climb)
	if climb >= 1.0:
		set_process(false)
		sound("hospital_lab_glass", JAR, -18.0, 1.5)
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		if player != null and player.global_position.distance_to(global_position) < 4.0:
			Captions.say(self, String(INKS[ink][1]), 5.0)
		_show()


func _show() -> void:
	var fresh := _strip_look(ink)
	fresh.set_shader_parameter(&"climb", climb)
	_look = fresh
	_paper.material_override = _look
	var whose := String(INKS[ink][0])
	_handle.prompt = ("Dot the paper with " + (whose if not whose.begins_with("The") else "t" + whose.substr(1))) if climb <= 0.0 else ("Hang the strip up to dry" if climb >= 1.0 else "Watch it climb")
	for i: int in INKS.size():
		_pegs[i].visible = hung.has(i)


func _strip_look(which: int) -> ShaderMaterial:
	var look := HospitalLab.shader("chroma")
	var colors := PackedColorArray()
	for color: String in INKS[which][2]:
		colors.append(Color(color))
	look.set_shader_parameter(&"colors", colors)
	look.set_shader_parameter(&"heights", PackedFloat32Array(INKS[which][3] as Array))
	look.set_shader_parameter(&"seed", which * 2.3)
	return look


func _strip(look: ShaderMaterial) -> MeshInstance3D:
	var node := part(null, Vector3.ZERO)
	var quad := QuadMesh.new()
	quad.size = STRIP
	node.mesh = quad
	node.material_override = look
	return node
