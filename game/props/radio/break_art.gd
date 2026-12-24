class_name BackRoomArt
extends SubViewport
## A picture drawn by code once and shown on a flat part of a prop: a meter's
## scale, a label, a photograph. Call `repaint` when what it shows changes.

var _canvas: Control


## `paint` is called with the canvas to draw on, `pixels` large.
static func add(host: Node3D, pixels: Vector2i, size: Vector2, at: Vector3, paint: Callable, glow := 0.1) -> BackRoomArt:
	var art := BackRoomArt.new()
	art.size = pixels
	art.disable_3d = true
	art.render_target_update_mode = SubViewport.UPDATE_ONCE
	art._canvas = Control.new()
	art._canvas.size = pixels
	art._canvas.draw.connect(func() -> void: paint.call(art._canvas))
	art.add_child(art._canvas)
	host.add_child(art)
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = art.material(glow)
	var picture := MeshInstance3D.new()
	picture.name = "Picture"
	picture.mesh = quad
	picture.position = at
	picture.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(picture)
	art.set_meta(&"picture", picture)
	return art


func picture() -> MeshInstance3D:
	return get_meta(&"picture") as MeshInstance3D


func material(glow: float) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_texture = get_texture()
	made.roughness = 0.6
	made.emission_enabled = glow > 0.0
	made.emission_texture = get_texture()
	made.emission_energy_multiplier = glow
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return made


func repaint() -> void:
	_canvas.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE


## Writes words centered on a point, or to the right of it.
static func write(canvas: Control, words: String, at: Vector2, points: int, color: Color, font := "sign", centered := true) -> void:
	var face := Lettering.font(font)
	var wide := face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var rise := (face.get_ascent(points) - face.get_descent(points)) / 2.0
	canvas.draw_string(face, at + Vector2(-wide / 2.0 if centered else 0.0, rise), words,
			HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)
