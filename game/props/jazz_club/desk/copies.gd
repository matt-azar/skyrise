class_name LullDeskCopies
extends Node
## Copies of the riff on the horns' music stands. Using one puts up the next riff the player
## wrote, and after the last the band goes back to its own.

const CHAIRS: Array[String] = ["BandTrumpet", "BandTenor", "BandClarinet", "BandTrombone"]
const SIZE := Vector2(0.17, 0.105)

var riffs: LullDeskRiffs
var papers: Array[Node3D] = []

var _sheet: SubViewport
var _page: Page
var _paper: StandardMaterial3D
var _handles: Array[Interactable] = []


func _ready() -> void:
	riffs.changed.connect(show_riff)
	FloorManager.when_complete(show_riff)


func show_riff() -> void:
	if riffs.all().is_empty():
		return
	if papers.is_empty():
		_lay_out()
	var riff := riffs.current()
	if papers.is_empty():
		return
	_page.riff = riff
	_page.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	for handle: Interactable in _handles:
		handle.prompt = "Put up another riff" if not riff.is_empty() else "Put your riff back up"


func _lay_out() -> void:
	var props := get_parent().get_parent()
	for chair: String in CHAIRS:
		var place := props.get_node_or_null(chair)
		if place == null:
			continue
		for stand: Node in place.find_children("*", "LullBandSheet", true, false):
			var made := Node3D.new()
			made.name = "RiffCopy"
			made.position = Vector3(-0.15, -0.115, 0.006)
			made.rotation.z = 0.06
			stand.add_child(made)
			papers.append(made)
	if papers.is_empty():
		return
	_page = Page.new()
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(Page.PIXELS)
	_sheet.disable_3d = true
	_sheet.add_child(_page)
	add_child(_sheet)
	_paper = StandardMaterial3D.new()
	_paper.albedo_texture = _sheet.get_texture()
	_paper.roughness = 0.9
	_paper.emission_enabled = true # The stand has a lamp.
	_paper.emission_texture = _sheet.get_texture()
	_paper.emission_energy_multiplier = 0.15
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = _paper
	for made: Node3D in papers:
		var face := MeshInstance3D.new()
		face.mesh = quad
		face.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		face.visibility_range_end = 9.0
		made.add_child(face)
		var handle := Interactable.new()
		made.add_child(handle)
		Blocks.add_shape(handle, "Shape", Vector3(SIZE.x, SIZE.y, 0.02), Vector3.ZERO)
		handle.used.connect(func(_by: Player) -> void: turn())
		_handles.append(handle)


## Puts up the next riff, or none after the last.
func turn() -> void:
	var next := int(riffs.memory().get("current", -1)) + 1
	riffs.choose(next if next < riffs.all().size() else -1)
	Sounds.play(papers[0], "jazz_booth_sleeve", Vector3.ZERO, -12.0, 1.2)
	var riff := riffs.current()
	Captions.say(self, "On the stand: “%s”" % riff.title if not riff.is_empty() else "The band goes back to the riff it knows.")


class Page extends Control:
	const PIXELS := Vector2(680, 420)

	var riff: Dictionary = {}

	func _init() -> void:
		size = PIXELS

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, PIXELS), Color("f3ecd8"))
		var name_ := "“%s”" % riff.title if not riff.is_empty() else "(turned over)"
		var points := 70
		while points > 30 and Lettering.font("hand").get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > 620.0:
			points -= 4
		draw_string(Lettering.font("hand"), Vector2(30, 100), name_, HORIZONTAL_ALIGNMENT_CENTER, 620, points, Color("26346e"))
		if riff.is_empty():
			return
		LullDeskMusic.draw_staff(self, 24.0, 656.0, 210.0, 20.0, LullDeskRiffs.KEY, Color("7a6b58"), 4, 150.0)
		for note: Array in riff.notes:
			LullDeskMusic.draw_note(self, 165.0 + float(note[0]) * 15.4, int(note[1]), int(note[2]), 210.0, 20.0, Color("26346e"))
