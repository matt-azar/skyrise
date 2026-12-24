class_name LullBandSheet
extends Node3D
## The sheet on a player's stand: the bar, the chord and the next one, who has the solo and
## when the player's comes. The middle of the paper is the origin, and it faces +Z.

const SIZE := Vector2(0.36, 0.27)
const INK := Color("1f2436")
const FADED := Color("6d675c")
const RED := Color("a8402c")
const NEAR := 5.0

var part := &"trumpet"

var _title: Label3D
var _bar: Label3D
var _chord: Label3D
var _next: Label3D
var _who: Label3D
var _keys: Label3D
var _dots: Array[MeshInstance3D] = []
var _dot_ink: Array[Material] = []
var _shown: Array = []


func _ready() -> void:
	var paper := MeshInstance3D.new()
	paper.mesh = Blocks.box_mesh(Vector3(SIZE.x, SIZE.y, 0.002), "#e9e0c8 r0.85 g0.22")
	paper.position.z = -0.0015
	paper.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(paper)
	for i: int in 5: # The part itself, printed faintly.
		var line := MeshInstance3D.new()
		line.mesh = Blocks.box_mesh(Vector3(SIZE.x - 0.04, 0.0007, 0.0004), "#a89f8c r0.9")
		line.position = Vector3(0, 0.026 + i * 0.0085, 0)
		line.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		line.visibility_range_end = NEAR
		add_child(line)
	var left := -SIZE.x / 2.0 + 0.02
	_title = _words(0.017, Vector3(left, 0.115, 0.001), "serif_bold", INK, HORIZONTAL_ALIGNMENT_LEFT)
	_bar = _words(0.014, Vector3(-left, 0.115, 0.001), "typed", FADED, HORIZONTAL_ALIGNMENT_RIGHT)
	_chord = _words(0.072, Vector3(left, 0.043, 0.0015), "serif_bold", INK, HORIZONTAL_ALIGNMENT_LEFT)
	_next = _words(0.026, Vector3(-left, 0.043, 0.0015), "serif", FADED, HORIZONTAL_ALIGNMENT_RIGHT)
	_who = _words(0.027, Vector3(0, -0.052, 0.001), "serif_bold", INK, HORIZONTAL_ALIGNMENT_CENTER)
	_keys = _words(0.0125, Vector3(0, -0.108, 0.001), "typed", FADED, HORIZONTAL_ALIGNMENT_CENTER)
	_dot_ink = [Blocks.material("#b9ae98 r0.9"), Blocks.material("#1f2436 r0.8"), Blocks.material("#d9694f r0.6 g0.7")]
	for i: int in 4:
		var dot := MeshInstance3D.new()
		dot.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0055, 0), Vector2(0.0055, 0.001), Vector2(0, 0.001)]), null, 16)
		dot.rotation.x = PI / 2.0
		dot.position = Vector3((i - 1.5) * 0.03, -0.012, 0.0004)
		dot.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		dot.visibility_range_end = NEAR
		add_child(dot)
		_dots.append(dot)
	refresh(null, false, false)


func is_near() -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_squared_to(global_position) < NEAR * NEAR


func refresh(band: LullBand, theirs: bool, free: bool) -> void:
	var name_: String = LullBandPlaying.NAMES.get(part, "singer")
	var about: Dictionary = band.about(band.tune) if band != null and band.playing else {}
	var beat := maxf(band.beat_now(), 0.0) if not about.is_empty() else -1.0
	var bar := floori(beat / 4.0) + 1
	if about.is_empty():
		_write(["", "", "", "", "", "", -1, false])
		_put(_title, name_.capitalize())
		_put(_who, "Counting in..." if band != null and band.counting else "[Enter] counts the band in" if theirs else "Sit in. The chair is free.", INK)
		_put(_keys, _guide(free))
		return
	var chord: String = band.chord_now().name
	var next := band.chord_next()
	var who := ""
	var color := INK
	var wait := band.next_solo(part)
	var leader := band.leader_now()
	var hot := theirs and wait == 0.0
	if hot:
		var left := ceili(band.solo_left())
		who = "Your solo!" if left > 8 else "Your solo. %d more" % left
		color = RED
	elif theirs and wait > 0.0 and wait <= 8.0:
		who = "Your solo in %d..." % ceili(wait)
		color = RED
	elif theirs and wait > 0.0 and wait <= 128.0:
		who = "Your solo in %d bars" % ceili(wait / 4.0)
	elif leader != &"":
		who = "%s has it" % String(LullBandPlaying.NAMES.get(leader, "")).capitalize()
	else:
		who = String(band.section_now().get("name", ""))
	_put(_title, about.title)
	_put(_bar, "bar %d of %d" % [mini(bar, int(about.bars)), int(about.bars)])
	_put(_chord, chord)
	_put(_next, "" if next.is_empty() else "%s\nin %d" % [next.name, ceili(float(next.beats))])
	_put(_who, who, color)
	_put(_keys, _guide(free) if theirs else String(band.section_now().get("name", "")))
	for i: int in 4:
		_dots[i].material_override = _dot_ink[(2 if hot else 1) if i == floori(beat) % 4 else 0]


func _guide(free: bool) -> String:
	if part == &"drums":
		return "Z X C V drums   A S D F cymbals   Q W E toms"
	return "Z to / and Q to P: every note there is" if free else "Z low   A   Q   1 high   all of it fits"


func _write(_all: Array) -> void:
	for label: Label3D in [_bar, _chord, _next]:
		_put(label, "")
	for dot: MeshInstance3D in _dots:
		dot.material_override = _dot_ink[0]


func _put(label: Label3D, text: String, color := Color.TRANSPARENT) -> void:
	if label.text != text: # Laying words out again costs time.
		label.text = text
	if color.a > 0.0 and label.modulate != color:
		label.modulate = color


func _words(height: float, at: Vector3, font: String, color: Color, side: HorizontalAlignment) -> Label3D:
	var label := Label3D.new()
	label.font = Lettering.font(font)
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 0
	label.modulate = color
	label.position = at
	label.horizontal_alignment = side
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.visibility_range_end = NEAR
	add_child(label)
	return label
