class_name CasinoPoolMusicBox
extends Prop
## The deck's music box. Each of its three records has a key beside its title, and the
## chosen one rises into the window and turns there until it is stopped.

const TUNES: Array[Array] = [["Marimba Moon", "casino_pool_marimba"], ["Cha-Cha Mirage", "casino_pool_chacha"], ["Slow Boat to Barstow", "casino_pool_slow"]]
const LABELS: Array[String] = ["#1f8f96 r0.6", "#d8573c r0.6", "#d9a441 r0.6"]
const TITLES := Vector3(-0.035, 1.128, 0.2455) ## The middle of the first title. The front is at its z.
const ROW := 0.09
const WINDOW := Vector3(0, 1.225, 0.2062) ## The middle of its sill.
const UP := Vector3(0, 1.372, 0.216) ## The record as it plays, and where it waits inside.
const DOWN := Vector3(0, 1.03, 0.216)
const TURN := 4.7 ## Radians a second: 45 a minute.
const ON_RECORD := 0.9 ## How far the arm swings in.

var tune := -1

var _speakers: Array[AudioStreamPlayer3D] = []
var _bulbs: CasinoBulbs
var _records: Array[Node3D] = []
var _keys: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _papers: Array[StandardMaterial3D] = []
var _rays: StandardMaterial3D
var _arm: Node3D
var _moving: Tween


func _ready() -> void:
	_build_front()
	_build_window()
	for i: int in TUNES.size():
		var y := TITLES.y - i * ROW
		_keys.append(_key(Vector3(-0.302, y, TITLES.z), Vector3(0.058, 0.05, 0.02), "#efe4c8 r0.3", str(i + 1), 0.034, "#2a2320 r0.5"))
		var lit := part(Shapes.sphere(Vector3(0.017, 0.017, 0.012), Blocks.material("#ffb040 r0.3 g3")), Vector3(0.219, y, TITLES.z + 0.006))
		_lamps.append(lit)
		handle("Play " + String(TUNES[i][0]), Vector3(0.58, ROW - 0.004, 0.06), Vector3(-0.055, y, 0.27), func(_player: Player) -> void: play(i))
		var speaker := loop("loop_" + String(TUNES[i][1]), Vector3(0, 0.75, 0.3), -9.0, 17.0)
		speaker.unit_size = 4.0
		_speakers.append(speaker)
	_keys.append(_key(Vector3(0.292, TITLES.y - ROW - 0.018, TITLES.z), Vector3(0.07, 0.15, 0.022), "#c22a20 r0.3", "", 0.0, ""))
	handle("Stop the music", Vector3(0.115, 0.28, 0.06), Vector3(0.293, TITLES.y - ROW, 0.27), func(_player: Player) -> void: play(-1))
	var arc_path := PackedVector3Array()
	for i: int in 19:
		arc_path.append(Vector3(cos(PI * i / 18.0) * 0.37, 1.22 + sin(PI * i / 18.0) * 0.37, 0.205))
	_bulbs = CasinoBulbs.along(self, arc_path, 0.06, CasinoBulbs.AMBER, 0.0, 0.012)
	remember()
	_light()
	set_process(false)
	CasinoPoolWet.only_near(self, 11.0)


## The title strips in their holders, the frame round them and the name over the speaker.
func _build_front() -> void:
	var front := BowlingAssembly.new()
	var z := TITLES.z
	for y: float in [0.8815, 1.1785]: # A chrome frame round the dark panel.
		front.rounded(Vector3(0.716, 0.012, 0.016), 0.005, Vector3(0, y, z), "chrome")
	for x: float in [-0.352, 0.24, 0.352]:
		front.rounded(Vector3(0.012 if absf(x) > 0.3 else 0.006, 0.29, 0.016 if absf(x) > 0.3 else 0.006), 0.0025, Vector3(x, 1.03, z), "chrome")
	for i: int in TUNES.size():
		var at := TITLES + Vector3(0, -i * ROW, 0)
		var paper := StandardMaterial3D.new()
		paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED # A tube behind the titles lights them.
		_papers.append(paper)
		var sheet := QuadMesh.new()
		sheet.size = Vector2(0.452, 0.064)
		sheet.material = paper
		part(sheet, at + Vector3(0, 0, 0.0012))
		for side: float in [-1.0, 1.0]: # The holder's lips, top and bottom, and its ends.
			front.rounded(Vector3(0.47, 0.007, 0.009), 0.003, at + Vector3(0, side * 0.0345, 0.003), "chrome")
			front.rounded(Vector3(0.008, 0.074, 0.009), 0.003, at + Vector3(side * 0.231, 0, 0.003), "chrome")
			front.box(Vector3(0.446, 0.0035, 0.0006), at + Vector3(0, side * 0.0255, 0.002), "#b8322c r0.7")
		front.text(String(TUNES[i][0]), 0.036, at + Vector3(0, 0.001, 0.0024), "#1c1a22 r0.8", "sign")
		front.lathe([Vector2(0, 0), Vector2(0.0125, 0), Vector2(0.0125, 0.005), Vector2(0.009, 0.007), Vector2(0, 0.007)], Vector3(0.219, at.y, z), "chrome", Vector3(90, 0, 0), 16)
		front.ball(Vector3(0.0155, 0.0155, 0.01), Vector3(0.219, at.y, z + 0.006), "#54300f r0.25", Vector3.ZERO, 10)
	front.text("STOP", 0.034, Vector3(0.296, TITLES.y + 0.008, z + 0.001), "#ffe2a4 r0.5", "sign")
	# The name, on a turquoise boomerang across the speaker's bars.
	var wing := PackedVector2Array()
	for i: int in 13:
		var t := i / 12.0
		wing.append(Vector2(lerpf(-0.24, 0.24, t), 0.05 + 0.02 * sin(t * PI)))
	for i: int in 13:
		var t := 1.0 - i / 12.0
		wing.append(Vector2(lerpf(-0.205, 0.205, t), -0.05 + 0.03 * sin(t * PI)))
	front.prism(wing, 0.006, Vector3(0, 0.755, 0.2575), "#1f8f96 r0.35")
	front.text("Starlight", 0.082, Vector3(0, 0.765, 0.2612), "#fff0cc r0.4", "script")
	front.box(Vector3(0.7, 0.01, 0.012), Vector3(0, 0.64, 0.247), "chrome")
	part(front.build(), Vector3.ZERO)


## Rays behind the record, the chrome round them, and the three records and their arm.
func _build_window() -> void:
	const RAYS := 15
	const REACH := 0.312
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	for i: int in RAYS:
		var color := Color("ffd488") if i % 2 == 0 else Color("e8704a")
		for step: int in 2:
			var from := PI * (i + step * 0.5) / RAYS
			var to := from + PI * 0.5 / RAYS
			points.append_array([Vector3.ZERO, Vector3(cos(to), sin(to), 0) * REACH, Vector3(cos(from), sin(from), 0) * REACH])
			colors.append_array([color.lightened(0.35), color, color])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var fan := ArrayMesh.new()
	fan.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_rays = StandardMaterial3D.new()
	_rays.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rays.vertex_color_use_as_albedo = true
	_rays.vertex_color_is_srgb = true
	fan.surface_set_material(0, _rays)
	part(fan, WINDOW)
	var trim := BowlingAssembly.new()
	var rim: Array[Vector3] = []
	for i: int in 25:
		rim.append(WINDOW + Vector3(cos(PI * i / 24.0) * 0.318, sin(PI * i / 24.0) * 0.318, 0.006))
	trim.tube(rim, 0.009, "chrome")
	trim.rounded(Vector3(0.66, 0.016, 0.036), 0.005, Vector3(0, 1.224, 0.222), "chrome")
	trim.cylinder(0.02, 0.018, Vector3(0.225, 1.29, 0.216), "chrome", Vector3(90, 0, 0))
	part(trim.build(), Vector3.ZERO)
	for i: int in TUNES.size():
		var record := BowlingAssembly.new()
		record.cylinder(0.125, 0.0022, Vector3.ZERO, "#0d0c0f r0.22", Vector3(90, 0, 0), 40)
		for ring: float in [0.112, 0.096, 0.08]: # Lands between the songs, which catch the light.
			record.lathe([Vector2(ring - 0.0012, 0), Vector2(ring + 0.0012, 0), Vector2(ring, 0.0006)], Vector3(0, 0, 0.0011), "#3a383f r0.3", Vector3(90, 0, 0), 40)
		record.cylinder(0.054, 0.0008, Vector3(0, 0, 0.0014), LABELS[i], Vector3(90, 0, 0), 28)
		record.box(Vector3(0.07, 0.002, 0.0004), Vector3(0, 0.017, 0.002), "#fff0cc r0.6")
		record.text("COMET", 0.018, Vector3(0, 0.031, 0.0021), "#fff0cc r0.6", "sign")
		record.text(str(i + 1), 0.024, Vector3(0, -0.032, 0.0021), "#fff0cc r0.6", "sign")
		record.cylinder(0.018, 0.0006, Vector3(0, 0, 0.002), "#0d0c0f r0.5", Vector3(90, 0, 0), 18)
		record.cylinder(0.007, 0.016, Vector3(0, 0, 0.006), "chrome", Vector3(90, 0, 0), 12)
		var node := pivot(DOWN)
		part(record.build(), Vector3.ZERO, node)
		node.hide()
		_records.append(node)
	_arm = pivot(Vector3(0.225, 1.29, 0.228))
	var arm := BowlingAssembly.new()
	arm.cylinder(0.013, 0.012, Vector3.ZERO, "chrome", Vector3(90, 0, 0), 16)
	arm.tube([Vector3.ZERO, Vector3(0.0, 0.1, 0.0), Vector3(-0.014, 0.135, -0.002)], 0.0045, "chrome")
	arm.rounded(Vector3(0.018, 0.034, 0.01), 0.003, Vector3(-0.02, 0.148, -0.003), "#efe4c8 r0.35", Vector3(0, 0, 25))
	part(arm.build(), Vector3.ZERO, _arm)


## A key in a chrome collar. It goes in while its record plays.
func _key(at: Vector3, size: Vector3, paint: String, letters: String, tall: float, ink: String) -> Node3D:
	rounded(Vector3(size.x + 0.012, size.y + 0.012, 0.01), 0.004, at + Vector3(0, 0, 0.001), "chrome")
	var key := pivot(at + Vector3(0, 0, 0.012))
	var made := BowlingAssembly.new()
	made.rounded(size, 0.006, Vector3.ZERO, paint)
	if not letters.is_empty():
		made.text(letters, tall, Vector3(0, 0, size.z / 2.0 + 0.0006), ink, "sign")
	part(made.build(), Vector3.ZERO, key)
	return key


func play(i: int) -> void:
	sound("casino_pool_lever", Vector3(0, 1.0, 0.25), -14.0, 1.4)
	var before := tune
	if tune >= 0:
		_speakers[tune].stop()
	tune = -1 if i == tune else i
	if tune >= 0:
		_speakers[tune].play()
	_change(before)
	_light()


## Lowers the record that played, and raises the next one.
func _change(before: int) -> void:
	if _moving != null:
		_moving.kill()
	_moving = create_tween()
	_moving.tween_property(_arm, "rotation:z", 0.0, 0.2)
	for i: int in _records.size(): # Any that was still on its way, too.
		if i != tune and _records[i].visible:
			_moving.tween_property(_records[i], "position", DOWN, 0.4 if i == before else 0.1).set_trans(Tween.TRANS_SINE)
			_moving.tween_callback(_records[i].hide)
	set_process(tune >= 0)
	if tune >= 0:
		_moving.tween_callback(_records[tune].show)
		_moving.tween_property(_records[tune], "position", UP, 0.5).set_trans(Tween.TRANS_SINE)
		_moving.tween_property(_arm, "rotation:z", ON_RECORD, 0.3)
	for i: int in _keys.size():
		_keys[i].position.z = TITLES.z + (0.006 if i == tune else 0.012)
	if tune < 0: # The stop key goes in and comes out again.
		_keys[-1].position.z = TITLES.z + 0.005
		create_tween().tween_property(_keys[-1], "position:z", TITLES.z + 0.012, 0.3).set_delay(0.12)


func _process(delta: float) -> void:
	_records[tune].rotation.z = fposmod(_records[tune].rotation.z - TURN * delta, TAU)


func _light() -> void:
	_bulbs.chase(4.0 if tune >= 0 else 0.0)
	_bulbs.dim(1.0 if tune >= 0 else 0.4)
	_rays.albedo_color = Color.WHITE * (1.0 if tune >= 0 else 0.42)
	for i: int in _lamps.size():
		_lamps[i].visible = i == tune
		_papers[i].albedo_color = Color("fff2d2") * (1.0 if i == tune else 0.76)


func capture() -> Dictionary:
	return {"tune": tune}


func restore(state: Dictionary) -> void:
	var wanted := int(state.get("tune", -1))
	if wanted != tune and wanted < TUNES.size():
		play(wanted if wanted >= 0 else tune)
