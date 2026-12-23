class_name Piano
extends Prop
## A piano to sit down at. An upright or a grand, and either can play rolls by
## itself. Find the nearest with `Piano.near(node)`.
##
## The origin is on the floor under the middle. The player's side is +Z.

signal roll_started(id: String)
signal roll_ended(id: String)

const GROUP := &"piano"
const KEY_TOP := 0.735
const GOLD := "#c79a4a r0.32 m0.85"
const IVORY := Color(0.93, 0.89, 0.78)
const UPRIGHT_FRONT := 0.26 # Where the keys end, toward the player.
const GRAND_FRONT := 0.86
const WINDOW := Vector2(0.44, 0.3)
const WINDOW_AT := Vector3(0, 1.1, 0.0)

## "upright" or "grand": both the shape and the sound.
@export_enum("upright", "grand") var voice := "upright"
## Rolls from data/music, in the order the knob goes through them. Empty is all.
@export var rolls: PackedStringArray = []
## Plays rolls by itself, with the keys going down.
@export var player_piano := true
@export var finish := "walnut"
@export var maker := "Vesper & Sons"
@export var volume_db := 0.0
@export var has_bench := true

var playing := false
## The roll in the machine.
var roll_id := ""
var clock := 0.0
var keys: PianoKeys
var strings: PianoVoice
var seat: PianoStation

var _roll: PianoRoll
var _next := 0
var _next_pedal := 0
var _ends: Array[Array] = [] # [second, note], for keys the roll holds down.
var _start: Interactable
var _change: Interactable
var _paper: ShaderMaterial
var _spools: Array[Node3D] = []
var _card: Label3D


static func near(node: Node3D) -> Piano:
	var best: Piano
	for found: Node in node.get_tree().get_nodes_in_group(GROUP):
		var piano := found as Piano
		if best == null or node.global_position.distance_squared_to(piano.global_position) \
				< node.global_position.distance_squared_to(best.global_position):
			best = piano
	return best


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	if rolls.is_empty():
		rolls = PianoRoll.ids()
	var front := GRAND_FRONT if voice == "grand" else UPRIGHT_FRONT
	if voice == "grand":
		_build_grand()
	else:
		_build_upright()
	if has_bench:
		_build_bench(front + 0.46)
	_merge()
	strings = PianoVoice.new()
	strings.kind = voice
	strings.volume_db = volume_db
	strings.position = Vector3(0, 1.0, 0)
	add_child(strings)
	keys = PianoKeys.new()
	keys.position = Vector3(0, KEY_TOP, front)
	add_child(keys)
	keys.struck.connect(strings.strike)
	keys.released.connect(strings.let_go)
	seat = PianoStation.new()
	seat.name = "Seat"
	seat.keys = keys
	seat.voice = strings
	seat.position = Vector3(0, KEY_TOP + 0.03, front - 0.1)
	add_child(seat)
	Blocks.add_shape(seat, "Shape", Vector3(1.26, 0.26, 0.28), Vector3.ZERO)
	var view := Marker3D.new()
	seat.add_child(view)
	view.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.48, 0.52)).looking_at(Vector3(0, 0.1, -0.1))
	seat.view = view
	if player_piano:
		_build_player(front)
	_load(rolls[0] if not rolls.is_empty() else "")
	set_process(false)
	Blocks.light_from_probes(self)


# --- Playing by itself ---

## Plays a roll from the start, or the one in the machine. False if there is none.
func play_roll(id := "") -> bool:
	if playing:
		stop_roll()
	if not id.is_empty():
		_load(id)
	if _roll == null:
		return false
	clock = -0.6 # The motor takes hold before the first hole.
	_next = 0
	_next_pedal = 0
	playing = true
	strings.warm_up()
	set_process(true)
	_update()
	roll_started.emit(roll_id)
	return true


func stop_roll() -> void:
	if not playing:
		return
	playing = false
	set_process(false)
	for held: Array in _ends:
		keys.release(held[1])
	_ends.clear()
	strings.pedal = false
	_update()
	roll_ended.emit(roll_id)


func next_roll() -> void:
	var was_playing := playing
	stop_roll()
	_load(rolls[(rolls.find(roll_id) + 1) % rolls.size()])
	sound("switch", WINDOW_AT, -14.0)
	if was_playing:
		play_roll()


func _load(id: String) -> void:
	_roll = PianoRoll.of(id)
	roll_id = id if _roll != null else ""
	clock = 0.0
	if _paper != null and _roll != null:
		_paper.set_shader_parameter(&"holes", ImageTexture.create_from_image(_roll.paper()))
		_paper.set_shader_parameter(&"seconds", _roll.seconds + 1.0)
		_paper.set_shader_parameter(&"now", -0.6)
	_update()


func _process(delta: float) -> void:
	clock += delta
	for held: Array in _ends:
		if held[0] <= clock:
			keys.release(held[1])
	_ends = _ends.filter(func(held: Array) -> bool: return held[0] > clock)
	while _next_pedal < _roll.pedal.size() and float(_roll.pedal[_next_pedal][1]) <= clock:
		_next_pedal += 1
		strings.pedal = false
	if _next_pedal < _roll.pedal.size() and float(_roll.pedal[_next_pedal][0]) <= clock:
		strings.pedal = true
	while _next < _roll.notes.size() and float(_roll.notes[_next][0]) <= clock:
		var hole: Array = _roll.notes[_next]
		_next += 1
		keys.press(int(hole[2]), float(hole[3]))
		_ends.append([float(hole[0]) + float(hole[1]), int(hole[2])])
	if _paper != null:
		_paper.set_shader_parameter(&"now", clock)
		for spool: Node3D in _spools:
			spool.rotation.x += delta * 1.4
	if clock > _roll.seconds + 1.0 and _ends.is_empty():
		stop_roll()


func _update() -> void:
	if _start == null:
		return
	_start.prompt = "Stop the piano" if playing else "Play the roll"
	_change.prompt = "Change the roll"
	if _card != null and _roll != null:
		_card.text = "%s\n%s, %d" % [_roll.title, _roll.composer, _roll.year]


func capture() -> Variant:
	return {"roll": roll_id}


func restore(state: Variant) -> void:
	if state is Dictionary and PianoRoll.of(String(state.get("roll", ""))) != null:
		stop_roll()
		_load(state.roll)


# --- Building ---

func _build_player(front: float) -> void:
	var places: Array[Vector3] = [Vector3(-0.42, 1.1, 0.07), Vector3(0.42, 1.1, 0.07)]
	if voice == "grand":
		places = [Vector3(-0.69, 0.835, front - 0.06), Vector3(0.69, 0.835, front - 0.06)]
	_start = handle("Play the roll", Vector3(0.13, 0.13, 0.12), places[0], func(_by: Player) -> void:
		sound("switch", places[0], -12.0)
		if playing:
			stop_roll()
		else:
			play_roll())
	_change = handle("Change the roll", Vector3(0.13, 0.13, 0.12), places[1], func(_by: Player) -> void: next_roll())
	for i: int in 2:
		var knob := cylinder(0.02, 0.03, places[i] + Vector3(0, -0.02 if voice == "grand" else 0.0, 0), GOLD)
		if voice == "upright":
			knob.rotation.x = PI / 2.0
	if voice == "grand":
		return
	_paper = ShaderMaterial.new()
	_paper.shader = load("res://game/music/paper.gdshader")
	var sheet := QuadMesh.new()
	sheet.size = Vector2(WINDOW.x - 0.03, WINDOW.y - 0.05)
	sheet.material = _paper
	part(sheet, WINDOW_AT + Vector3(0, 0, 0.012))
	for side: float in [-1.0, 1.0]:
		var spool := pivot(WINDOW_AT + Vector3(0, side * WINDOW.y * 0.42, 0.0))
		cylinder(0.026, WINDOW.x - 0.03, Vector3.ZERO, "#b9a272 r0.8", spool).rotation.z = PI / 2.0
		for end: float in [-1.0, 1.0]:
			cylinder(0.032, 0.008, Vector3(end * (WINDOW.x / 2.0 - 0.012), 0, 0), GOLD, spool).rotation.z = PI / 2.0
			box(Vector3(0.01, 0.05, 0.01), Vector3(end * (WINDOW.x / 2.0 - 0.007), 0, 0), "metal_dark", spool)
		_spools.append(spool)
	var card := box(Vector3(0.3, 0.052, 0.003), Vector3(0, 0.897, 0.075), "#ddd2b4 r0.9")
	card.rotation.x = -0.12
	_card = words("", 0.015, Vector3(0, 0.0, 0.0025), Color(0.16, 0.11, 0.08), "typed", card)
	_card.line_spacing = 4.0


func _build_upright() -> void:
	const WIDE := 1.48
	const FRONT := 0.04 # Of the tall part.
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.045, 1.33, 0.36), 0.008, Vector3(side * (WIDE / 2.0 - 0.022), 0.665, -0.14), finish)
		rounded(Vector3(0.105, 0.19, 0.27), 0.012, Vector3(side * (WIDE / 2.0 - 0.053), 0.715, 0.165), finish) # Cheeks.
		rounded(Vector3(0.11, 0.07, 0.34), 0.012, Vector3(side * (WIDE / 2.0 - 0.055), 0.035, 0.12), finish) # Toes.
		lathe([Vector2(0.036, 0), Vector2(0.036, 0.03), Vector2(0.022, 0.05), Vector2(0.03, 0.14), Vector2(0.034, 0.3), Vector2(0.024, 0.44),
				Vector2(0.022, 0.47), Vector2(0.036, 0.49), Vector2(0.038, 0.55)], Vector3(side * (WIDE / 2.0 - 0.055), 0.07, 0.23), finish)
	box(Vector3(WIDE - 0.08, 1.3, 0.02), Vector3(0, 0.66, -0.31), finish)
	box(Vector3(WIDE - 0.08, 0.1, 0.33), Vector3(0, 0.05, -0.14), finish)
	box(Vector3(WIDE - 0.08, 0.53, 0.02), Vector3(0, 0.36, FRONT - 0.03), finish) # Knee board.
	for x: float in [-0.34, 0.34]:
		rounded(Vector3(0.6, 0.38, 0.014), 0.006, Vector3(x, 0.38, FRONT - 0.018), finish)
	rounded(Vector3(WIDE - 0.02, 0.07, 0.32), 0.01, Vector3(0, 0.655, 0.125), finish) # Key bed.
	box(Vector3(1.27, 0.045, 0.014), Vector3(0, 0.71, UPRIGHT_FRONT + 0.009), finish)
	var fall := box(Vector3(1.27, 0.115, 0.012), Vector3(0, 0.795, 0.085), "#0d0b0a r0.2")
	fall.rotation.x = -0.28
	words(maker, 0.034, Vector3(0, 0.795, 0.0935), Color(0.85, 0.66, 0.32), "script").rotation.x = -0.28
	box(Vector3(1.23, 0.006, 0.01), Vector3(0, 0.742, UPRIGHT_FRONT - PianoKeys.WHITE.z - 0.004), "velvet_red")
	rounded(Vector3(1.34, 0.018, 0.07), 0.005, Vector3(0, 0.862, FRONT + 0.035), finish) # Ledge for music.
	rounded(Vector3(WIDE + 0.05, 0.03, 0.42), 0.01, Vector3(0, 1.345, -0.125), finish)
	# The upper board, with a window in it for the roll.
	var low := 0.84
	var high := 1.33
	if player_piano:
		var side_wide := (WIDE - 0.09 - WINDOW.x) / 2.0
		for side: float in [-1.0, 1.0]:
			box(Vector3(side_wide, high - low, 0.02), Vector3(side * (WINDOW.x + side_wide) / 2.0, (low + high) / 2.0, FRONT), finish)
			rounded(Vector3(side_wide - 0.1, 0.33, 0.012), 0.005, Vector3(side * (WINDOW.x + side_wide + 0.02) / 2.0, WINDOW_AT.y, FRONT + 0.012), finish)
			box(Vector3(0.012, WINDOW.y + 0.024, 0.014), Vector3(side * (WINDOW.x / 2.0 + 0.004), WINDOW_AT.y, FRONT + 0.012), GOLD)
			box(Vector3(WINDOW.x + 0.02, 0.012, 0.014), Vector3(0, WINDOW_AT.y + side * (WINDOW.y / 2.0 + 0.006), FRONT + 0.012), GOLD)
		var bottom := WINDOW_AT.y - WINDOW.y / 2.0
		var top := WINDOW_AT.y + WINDOW.y / 2.0
		box(Vector3(WINDOW.x, bottom - low, 0.02), Vector3(0, (low + bottom) / 2.0, FRONT), finish)
		box(Vector3(WINDOW.x, high - top, 0.02), Vector3(0, (high + top) / 2.0, FRONT), finish)
		box(Vector3(WINDOW.x + 0.1, WINDOW.y + 0.1, 0.01), WINDOW_AT + Vector3.BACK * -0.07, "#15100c r0.9")
	else:
		box(Vector3(WIDE - 0.09, high - low, 0.02), Vector3(0, (low + high) / 2.0, FRONT), finish)
		for x: float in [-0.46, 0.0, 0.46]:
			rounded(Vector3(0.4, 0.36, 0.014), 0.006, Vector3(x, 1.1, FRONT + 0.012), finish)
	for i: int in 3:
		rounded(Vector3(0.05, 0.012, 0.13), 0.005, Vector3((i - 1) * 0.09, 0.065, FRONT + 0.05), GOLD)
	# A brass lamp over the ledge, for reading in a dark house.
	tube([Vector3(0, 1.36, -0.05), Vector3(0, 1.45, -0.02), Vector3(0, 1.48, 0.06), Vector3(0, 1.465, 0.13)], 0.007, GOLD)
	cylinder(0.05, 0.012, Vector3(0, 1.366, -0.05), GOLD)
	cylinder(0.026, 0.34, Vector3(0, 1.455, 0.14), GOLD).rotation.z = PI / 2.0
	cylinder(0.014, 0.3, Vector3(0, 1.435, 0.146), "#ffd9a0 g2.5").rotation.z = PI / 2.0
	var glow := lamp(Vector3(0, 1.36, 0.24), Color(1.0, 0.8, 0.52), 0.35, 1.7)
	glow.distance_fade_begin = 9.0
	glow.distance_fade_length = 3.0
	_solid_box(Vector3(WIDE, 1.36, 0.36), Vector3(0, 0.68, -0.14))
	_solid_box(Vector3(WIDE, 0.2, 0.25), Vector3(0, 0.71, 0.15))


func _build_grand() -> void:
	const WIDE := 1.48
	const BACK := 0.62 # Where the keys end and the curved case starts.
	const LOW := 0.65
	const TALL := 0.31
	const OPEN := 0.62 # The lid's angle.
	var black := "#0a0909 r0.1" if finish == "walnut" else finish
	var outline := _grand_outline()
	var lying := Basis(Vector3.RIGHT, -PI / 2.0) # Drawn flat, y runs to the tail.
	_add_lying(_rim(outline, 0.032, TALL, Blocks.material(black)), LOW + TALL / 2.0, BACK, lying)
	_add_lying(Shapes.prism(outline, 0.03, Blocks.material(black)), LOW + 0.015, BACK, lying)
	var inside := _inset(outline, 0.03)
	_add_lying(Shapes.prism(inside, 0.012, Blocks.material("#b5834a r0.45")), LOW + 0.13, BACK, lying)
	_build_strings(inside, LOW + 0.18, BACK)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.105, 0.17, 0.27), 0.014, Vector3(side * (WIDE / 2.0 - 0.0525), 0.735, 0.752), black)
	rounded(Vector3(WIDE, 0.06, 0.28), 0.01, Vector3(0, 0.67, 0.748), black)
	box(Vector3(1.27, 0.045, 0.014), Vector3(0, 0.71, GRAND_FRONT + 0.009), black)
	box(Vector3(1.23, 0.006, 0.01), Vector3(0, 0.742, GRAND_FRONT - PianoKeys.WHITE.z - 0.004), "velvet_red")
	var fall := box(Vector3(1.27, 0.16, 0.014), Vector3(0, 0.82, 0.672), black)
	fall.rotation.x = -0.22
	words(maker, 0.042, Vector3(0, 0.82, 0.682), Color(0.85, 0.66, 0.32), "script").rotation.x = -0.22
	box(Vector3(WIDE - 0.02, 0.016, 0.16), Vector3(0, 0.915, 0.585), black)
	# Music desk.
	var desk := rounded(Vector3(0.78, 0.25, 0.014), 0.006, Vector3(0, 1.055, 0.5), black)
	desk.rotation.x = -0.32
	rounded(Vector3(0.8, 0.016, 0.05), 0.005, Vector3(0, 0.935, 0.555), black)
	# The lid, propped, with its front leaf folded back.
	var lid := pivot(Vector3(-WIDE / 2.0 - 0.01, LOW + TALL + 0.012, BACK))
	lid.rotation.z = OPEN
	var cover := PackedVector2Array()
	for point: Vector2 in outline:
		cover.append(Vector2(point.x + WIDE / 2.0 + 0.01, maxf(point.y, 0.36)))
	var board := part(Shapes.prism(_without_doubles(cover), 0.02, Blocks.material(black)), Vector3.ZERO, lid)
	board.transform = Transform3D(lying, Vector3.ZERO)
	rounded(Vector3(WIDE, 0.02, 0.36), 0.004, Vector3(WIDE / 2.0 + 0.01, 0.022, -0.55), black, lid)
	var held := 1.22
	tube([Vector3(0.69, LOW + TALL - 0.02, 0.18), Vector3(-WIDE / 2.0 + held * cos(OPEN), LOW + TALL + held * sin(OPEN), 0.12)], 0.009, black)
	for place: Vector3 in [Vector3(-0.63, 0, 0.7), Vector3(0.63, 0, 0.7), Vector3(-0.42, 0, -0.68)]:
		lathe([Vector2(0.028, 0.06), Vector2(0.034, 0.1), Vector2(0.03, 0.13), Vector2(0.05, 0.48), Vector2(0.062, 0.56), Vector2(0.062, 0.655)], place, black)
		cylinder(0.026, 0.022, place + Vector3(0, 0.026, 0), GOLD).rotation.z = PI / 2.0
		cylinder(0.02, 0.03, place + Vector3(0, 0.05, 0), GOLD)
	# Lyre and pedals.
	for x: float in [-0.09, 0.09]:
		tube([Vector3(x, 0.65, 0.42), Vector3(x * 1.35, 0.42, 0.42), Vector3(x * 0.8, 0.14, 0.42)], 0.012, black)
	rounded(Vector3(0.3, 0.07, 0.16), 0.012, Vector3(0, 0.11, 0.42), black)
	for i: int in 3:
		rounded(Vector3(0.05, 0.012, 0.13), 0.005, Vector3((i - 1) * 0.085, 0.085, 0.54), GOLD)
	_solid_box(Vector3(WIDE, 0.32, 0.9), Vector3(0, 0.81, 0.43))
	_solid_box(Vector3(1.1, 0.32, 0.5), Vector3(-0.19, 0.81, -0.27))
	_solid_box(Vector3(0.72, 0.32, 0.48), Vector3(-0.38, 0.81, -0.75))
	for place: Vector3 in [Vector3(-0.63, 0.33, 0.7), Vector3(0.63, 0.33, 0.7), Vector3(-0.42, 0.33, -0.68), Vector3(0, 0.33, 0.45)]:
		_solid_box(Vector3(0.12, 0.66, 0.12), place)


## Seen from above: x across, y from behind the keys (0) to the tail.
func _grand_outline() -> PackedVector2Array:
	var points := PackedVector2Array([Vector2(-0.74, 0)])
	var bends: Array[Array] = [
		[Vector2(-0.74, 1.32), Vector2(-0.74, 1.52), Vector2(-0.64, 1.6), Vector2(-0.46, 1.6)],
		[Vector2(-0.46, 1.6), Vector2(-0.27, 1.6), Vector2(-0.16, 1.52), Vector2(-0.08, 1.32)],
		[Vector2(-0.08, 1.32), Vector2(0.03, 1.04), Vector2(0.18, 0.92), Vector2(0.42, 0.78)],
		[Vector2(0.42, 0.78), Vector2(0.62, 0.66), Vector2(0.74, 0.56), Vector2(0.74, 0.34)],
	]
	for bend: Array in bends:
		for i: int in 13:
			var point: Vector2 = bend[0].bezier_interpolate(bend[1], bend[2], bend[3], i / 12.0)
			if point.distance_to(points[-1]) > 0.001:
				points.append(point)
	points.append(Vector2(0.74, 0))
	return points


func _without_doubles(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point: Vector2 in points:
		if result.is_empty() or point.distance_to(result[-1]) > 0.001:
			result.append(point)
	return result


func _inset(outline: PackedVector2Array, by: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	var count := outline.size()
	for i: int in count:
		var before := (outline[i] - outline[posmod(i - 1, count)]).normalized()
		var after := (outline[(i + 1) % count] - outline[i]).normalized()
		var out := (before.orthogonal() + after.orthogonal()).normalized()
		# The outline runs clockwise seen with y up, so orthogonal() points out or in.
		var inward := out if Geometry2D.is_point_in_polygon(outline[i] + out * 0.002, outline) else -out
		result.append(outline[i] + inward * by / maxf(absf(out.dot(before.orthogonal())), 0.5))
	return result


## A standing band around an outline.
func _rim(outline: PackedVector2Array, thick: float, tall: float, material: Material) -> ArrayMesh:
	var inner := _inset(outline, thick)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	var count := outline.size()
	var out: Array[Vector2] = []
	for i: int in count:
		var way := (outline[(i + 1) % count] - outline[i]).orthogonal().normalized()
		var middle := (outline[(i + 1) % count] + outline[i]) / 2.0
		out.append(-way if Geometry2D.is_point_in_polygon(middle + way * 0.002, outline) else way)
	var half := tall / 2.0
	for i: int in count:
		var j := (i + 1) % count
		var first := out[i]
		var last := out[i]
		if out[posmod(i - 1, count)].dot(out[i]) > 0.76:
			first = (out[posmod(i - 1, count)] + out[i]).normalized()
		if out[j].dot(out[i]) > 0.76:
			last = (out[j] + out[i]).normalized()
		for side: int in 2:
			var ring := outline if side == 0 else inner
			var sign := 1.0 if side == 0 else -1.0
			var a := Vector3(first.x, first.y, 0) * sign
			var b := Vector3(last.x, last.y, 0) * sign
			Shapes._quad(tool, [Vector3(ring[i].x, ring[i].y, -half), Vector3(ring[j].x, ring[j].y, -half),
					Vector3(ring[j].x, ring[j].y, half), Vector3(ring[i].x, ring[i].y, half)], [a, b, b, a])
		var up := Vector3(0, 0, 1)
		Shapes._quad(tool, [Vector3(outline[i].x, outline[i].y, half), Vector3(outline[j].x, outline[j].y, half),
				Vector3(inner[j].x, inner[j].y, half), Vector3(inner[i].x, inner[i].y, half)], [up, up, up, up])
	return tool.commit()


func _add_lying(mesh: ArrayMesh, y: float, z: float, lying: Basis) -> void:
	part(mesh, Vector3.ZERO).transform = Transform3D(lying, Vector3(0, y, z))


## The gold frame, the strings and the dampers.
func _build_strings(inside: PackedVector2Array, y: float, back: float) -> void:
	box(Vector3(1.38, 0.02, 0.2), Vector3(0, y, back - 0.17), GOLD)
	for i: int in 62:
		var x := lerpf(-0.64, 0.67, i / 61.0)
		var far := 0.3
		while far < 1.6 and Geometry2D.is_point_in_polygon(Vector2(x, far + 0.1), inside):
			far += 0.02
		var thick := lerpf(0.0035, 0.0012, i / 20.0) if i < 20 else 0.0012
		box(Vector3(thick, thick, far - 0.12), Vector3(x, y + 0.014, back - (far + 0.12) / 2.0), "#c08a50 r0.3 m1" if i < 20 else "#d8d8d8 r0.25 m1")
		if i % 12 == 6:
			box(Vector3(0.022, 0.03, far - 0.1), Vector3(x + 0.0107, y + 0.022, back - (far + 0.1) / 2.0), GOLD)
		if i < 52:
			box(Vector3(0.011, 0.03, 0.09), Vector3(x, y + 0.032, back - 0.36), "#0d0c0c r0.4")
	for i: int in inside.size() - 1: # The frame's edge along the case.
		var a := inside[i]
		var b := inside[i + 1]
		if a.distance_to(b) > 0.3 or a.y < 0.3:
			continue
		var bar := box(Vector3(a.distance_to(b) + 0.01, 0.014, 0.09), Vector3((a.x + b.x) / 2.0, y - 0.006, back - (a.y + b.y) / 2.0), GOLD)
		bar.rotation.y = (b - a).angle()


func _build_bench(z: float) -> void:
	var wood := finish if voice == "upright" else "#0a0909 r0.1"
	rounded(Vector3(0.74, 0.07, 0.34), 0.02, Vector3(0, 0.485, z), "leather")
	box(Vector3(0.72, 0.06, 0.32), Vector3(0, 0.425, z), wood)
	for x: float in [-0.32, 0.32]:
		for deep: float in [-0.12, 0.12]:
			lathe([Vector2(0.016, 0), Vector2(0.02, 0.02), Vector2(0.018, 0.05), Vector2(0.028, 0.32), Vector2(0.028, 0.4)], Vector3(x, 0, z + deep), wood)
	_solid_box(Vector3(0.74, 0.52, 0.34), Vector3(0, 0.26, z))
	handle("Sit down at the piano", Vector3(0.76, 0.12, 0.36), Vector3(0, 0.49, z), func(by: Player) -> void: seat.use(by))


func _solid_box(size: Vector3, at: Vector3) -> void:
	Blocks.add_shape(self, "Solid%d" % get_child_count(), size, at)


## Everything that stays still becomes one mesh with a surface for each material.
func _merge() -> void:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for child: Node in get_children():
		var still := child as MeshInstance3D
		if still == null:
			continue
		var material := still.mesh.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(material)
		var arrays := still.mesh.surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		if arrays[Mesh.ARRAY_INDEX] == null: # Or it would be dropped beside parts that have them.
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[material].append_from(plain, 0, still.transform)
		remove_child(still)
		still.free()
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(merged)
	part(merged, Vector3.ZERO).name = "Case"
