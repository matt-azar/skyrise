class_name LullDeskPapers
extends Prop
## A pile of papers to leaf through, one at a time, held up in front of the eyes. The
## drawer of Tuesdays and the wall of scores both have one.

var which := 0
var leaf: LullDeskLeaf

var _station: PropStation
var _sheet: SubViewport
var _page: Node3D


## Makes the paper that is held up, facing `eye`.
func _make_page(at: Vector3, eye: Vector3, width: float) -> void:
	leaf = LullDeskLeaf.new()
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(LullDeskLeaf.PIXELS)
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	SecondView.start_dark(_sheet)
	_sheet.add_child(leaf)
	add_child(_sheet)
	var face := StandardMaterial3D.new()
	face.albedo_texture = _sheet.get_texture()
	face.roughness = 0.9
	face.emission_enabled = true # Held to the lamp.
	face.emission_texture = _sheet.get_texture()
	face.emission_energy_multiplier = 0.12
	var quad := QuadMesh.new()
	quad.size = Vector2(width, width * LullDeskLeaf.PIXELS.y / LullDeskLeaf.PIXELS.x)
	quad.material = face
	_page = pivot(at)
	part(quad, Vector3.ZERO, _page)
	_page.basis = Basis.looking_at(at - eye, Vector3.UP)
	_page.visible = false


func _refresh() -> void:
	leaf.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func _turn(by: int, count: int) -> void:
	which = posmod(which + by, count)
	sound("jazz_booth_sleeve", _page.position, -12.0, randf_range(1.1, 1.25))
	var from := _page.position
	_page.position = from + _page.basis.x * 0.03 * by - _page.basis.y * 0.02
	create_tween().tween_property(_page, "position", from, 0.16).set_trans(Tween.TRANS_SINE)
