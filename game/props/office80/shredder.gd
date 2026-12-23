extends Office80PaperProp
## Eats any sheet the player carries. The strips land in the bin, and one bundle
## of them can still be read.

const SLOT := Vector3(0, 0.587, 0)
const FULL := 9

## What the strips already in the bin say.
@export var leftovers := "office80_paper/strips"

var eaten := 4
var last: Dictionary = {}
var took_bundle := false
var bin_out := false

var _busy := false
var _bin: Node3D
var _heap: Node3D
var _motor: AudioStreamPlayer3D
var _lamp: MeshInstance3D


func _ready() -> void:
	_motor = loop("loop_office80_shredder", SLOT, -7.0, 16.0)
	_bin = pivot(Vector3(0, 0.03, 0))
	box(Vector3(0.316, 0.008, 0.24), Vector3(0, 0, 0), "#2a2522 r0.35", _bin)
	for x: float in [-0.156, 0.156]:
		box(Vector3(0.004, 0.36, 0.24), Vector3(x, 0.18, 0), "#2a2522 r0.35", _bin)
	box(Vector3(0.316, 0.36, 0.004), Vector3(0, 0.18, -0.12), "#2a2522 r0.35", _bin)
	rounded(Vector3(0.324, 0.414, 0.016), 0.006, Vector3(0, 0.205, 0.128), "#a89c80 r0.6", _bin)
	rounded(Vector3(0.11, 0.024, 0.008), 0.0035, Vector3(0, 0.34, 0.136), "#2a2522 r0.35", _bin)
	box(Vector3(0.05, 0.22, 0.002), Vector3(0.1, 0.17, 0.1365), "#1c1a18 r0.15", _bin)
	_heap = pivot(Vector3.ZERO, _bin)
	words("Corvane", 0.017, Vector3(-0.09, 0.503, 0.1478), Color("e9dfc6"), "round")
	box(Vector3(0.012, 0.005, 0.004), Vector3(0.12, 0.503, 0.146), "#0a2a14 r0.4")
	_lamp = box(Vector3(0.012, 0.005, 0.005), Vector3(0.12, 0.503, 0.1462), "#62f08a g2")
	_lamp.visible = false
	live_handle(_slot_prompt, Vector3(0.35, 0.09, 0.27), SLOT + Vector3(0, 0.0, 0), _feed)
	live_handle(func() -> String: return "Push the bin back" if bin_out else "Slide out the bin",
			Vector3(0.32, 0.38, 0.03), Vector3(0, 0.19, 0.13), func(_player: Player) -> void: _slide_bin(), _bin)
	live_handle(func() -> String: return "" if not bin_out or not _has_bundle() else "Take a bundle of strips",
			Vector3(0.3, 0.12, 0.2), Vector3(0, 0.36, 0), _take_bundle, _bin)
	remember()
	_fill()


func capture() -> Dictionary:
	return {"eaten": eaten, "last": last, "took": took_bundle, "out": bin_out}


func restore(state: Dictionary) -> void:
	eaten = int(state.eaten)
	last = state.last
	took_bundle = state.took
	bin_out = state.out
	_bin.position.z = 0.24 if bin_out else 0.0
	_fill()


func _slot_prompt() -> String:
	if _busy:
		return ""
	if Hands.carried(self) == null:
		return "Shredder"
	return "Shred it" if has_sheet() else "It only takes paper"


func _feed(player: Player) -> void:
	if _busy or not has_sheet():
		if not _busy:
			sound("click", SLOT, -10.0, 0.8)
		return
	if bin_out or eaten >= FULL:
		sound("wrong", SLOT, -16.0)
		Captions.say(self, "Push the bin back first." if bin_out else "The bin is full. Slide it out to empty it.")
		return
	_busy = true
	last = take_from(player)
	took_bundle = false
	var shape := OfficePaper.size_of(last)
	_motor.play()
	_lamp.visible = true
	var holder := pivot(SLOT + Vector3(0, shape.y / 2.0 + 0.015, 0))
	var sheet := Office80Sheets.lying(last, holder)
	sheet.rotation = Vector3.ZERO # Standing, with its top edge last.
	await pause(0.35)
	var tween := create_tween()
	tween.tween_property(holder, "position:y", SLOT.y - shape.y / 2.0 - 0.01, 0.8 + shape.y * 5.0)
	tween.parallel().tween_method(func(turn: float) -> void: holder.rotation.y = sin(turn * 60.0) * 0.006, 0.0, 1.0, 0.8 + shape.y * 5.0)
	await tween.finished
	holder.queue_free()
	eaten += 1
	_fill()
	await pause(0.5)
	_motor.stop()
	_lamp.visible = false
	_busy = false
	refresh()


func _slide_bin() -> void:
	if _busy:
		return
	bin_out = not bin_out
	sound("office80_slide", Vector3(0, 0.2, 0.1), -7.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_bin, "position:z", 0.24 if bin_out else 0.0, 0.5)
	if not bin_out and eaten >= FULL:
		eaten = 1 # Somebody empties it. Nobody sees who.
		_fill()


func _has_bundle() -> bool:
	return not took_bundle


func _take_bundle(player: Player) -> void:
	took_bundle = true
	give_to(player, strips_of(last) if not last.is_empty() else Document.find(leftovers))
	_fill()


## What can still be made out on the strips of one sheet: a slice of each line.
static func strips_of(sheet: Dictionary) -> Dictionary:
	var blocks: Array = [{"small": "Strips, held together."}]
	var words_left := Office80Sheets.words_of(sheet)
	for i: int in mini(words_left.size(), 14):
		var line := words_left[i].replace("\n", " ").replace("  ", " ").strip_edges()
		var from := hash(line + str(i)) % maxi(1, line.length() - 12)
		var cut := ""
		for j: int in mini(line.length(), 22):
			cut += "|" if j % 5 == 4 else line[mini(from + j, line.length() - 1)] if from + j < line.length() else " "
		blocks.append({"text": " ".repeat(hash(i * 77) % 9) + cut, "points": 42})
	return {"name": "bundle of strips", "style": "typed", "size": [0.12, 0.17], "pages": [blocks]}


## Curls of paper, more of them the more it has eaten.
func _fill() -> void:
	for old: Node in _heap.get_children():
		old.queue_free()
	if eaten <= 0:
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = 1986
	var top := 0.05 + 0.24 * minf(eaten, FULL) / FULL
	box(Vector3(0.30, top - 0.02, 0.225), Vector3(0, top / 2.0, 0), "#d8d1bd r0.95", _heap)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 150:
		var at := Vector3(dice.randf_range(-0.135, 0.135), top - 0.012 + dice.randf() * 0.025, dice.randf_range(-0.1, 0.1))
		var heading := dice.randf() * TAU
		var pitch := dice.randf_range(-0.6, 0.9)
		var curl := dice.randf_range(-9.0, 9.0)
		var shade := dice.randf_range(0.7, 1.0)
		tool.set_color(Color(0.93 * shade, 0.9 * shade, 0.83 * shade))
		for j: int in 6:
			var ahead := Vector3(cos(heading) * cos(pitch), sin(pitch), sin(heading) * cos(pitch)) * 0.014
			var next := at + ahead
			next = Vector3(clampf(next.x, -0.15, 0.15), next.y, clampf(next.z, -0.112, 0.112))
			var side := Vector3(-sin(heading), 0, cos(heading)) * 0.0022
			for corner: Vector3 in [at - side, at + side, next + side, at - side, next + side, next - side]:
				tool.add_vertex(corner)
			at = next
			heading += curl * 0.05
			pitch -= 0.25
	tool.generate_normals()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.95
	tool.set_material(paint)
	part(tool.commit(), Vector3.ZERO, _heap)
