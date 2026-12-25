class_name CasinoKenoKit
## Small things the keno lounge and the race book share.

const INK := Color("2a2420")
const CREAM := Color("efe6cd")
const RED := Color("b0302a")


## A flat picture that a Control draws. It is drawn once, and again when asked with `redraw`.
static func canvas(parent: Node, art: Control, pixels: Vector2i, metres: Vector2, glow := 0.12) -> MeshInstance3D:
	var sheet := SubViewport.new()
	sheet.name = "Sheet"
	sheet.size = pixels
	sheet.disable_3d = true
	sheet.gui_disable_input = true
	sheet.msaa_2d = Viewport.MSAA_2X
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	art.size = pixels
	sheet.add_child(art)
	var quad := QuadMesh.new()
	quad.size = metres
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = sheet.get_texture()
	paint.roughness = 0.75
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.emission_enabled = true
	paint.emission_texture = sheet.get_texture()
	paint.emission_energy_multiplier = glow
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paint
	var made := MeshInstance3D.new()
	made.mesh = quad
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	made.add_child(sheet)
	parent.add_child(made)
	return made


static func redraw(made: MeshInstance3D) -> void:
	var sheet := made.get_node(^"Sheet") as SubViewport
	(sheet.get_child(0) as Control).queue_redraw()
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


## One line of text whose middle, or left end, is at a point. The height is that of the letters' box.
static func write(on: CanvasItem, text: String, at: Vector2, size: int, font: String, ink: Color, wide := 0.0, centered := true) -> void:
	var face := Lettering.font(font)
	var used := size
	if wide > 0.0:
		while used > 8 and face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, used).x > wide:
			used -= 1
	var length := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, used).x
	var middle := (face.get_ascent(used) - face.get_descent(used)) / 2.0
	on.draw_string(face, at + Vector2(-length / 2.0 if centered else 0.0, middle), text, HORIZONTAL_ALIGNMENT_LEFT, -1, used, ink)


## Turns a station made by `Prop.station` toward where the player stands, and leaves its view alone.
static func face(station: PropStation, yaw: float) -> void:
	var view := station.transform * station.view.transform
	station.rotation.y = yaw
	station.view.transform = station.transform.affine_inverse() * view


## True while the player is near enough to notice, on this storey.
static func is_near(from: Node3D, reach: float) -> bool:
	var player := from.get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var away := player.global_position - from.global_position
	return absf(away.y) < 2.5 and Vector2(away.x, away.z).length() < reach


static func in_words(count: int) -> String:
	return ["none", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"][clampi(count, 0, 10)]
