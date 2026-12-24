class_name WaitingPanel
extends MeshInstance3D
## A flat thing with a drawing on it: a page, a card, a screen. It is drawn again
## only when asked.

var drawing: Control
var viewport: SubViewport


static func make(new_drawing: Control, pixels: Vector2i, size: Vector2, glow := 0.12) -> WaitingPanel:
	var panel := WaitingPanel.new()
	panel.viewport = SubViewport.new()
	panel.viewport.size = pixels
	panel.viewport.disable_3d = true
	panel.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	panel.add_child(panel.viewport)
	panel.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = size
	var material := StandardMaterial3D.new()
	material.albedo_texture = panel.viewport.get_texture()
	material.emission_enabled = true
	material.emission_texture = panel.viewport.get_texture()
	material.emission_energy_multiplier = glow
	material.roughness = 0.8
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if glow >= 1.0: # A screen makes its own light.
		material.albedo_texture = null
		material.albedo_color = Color.BLACK
		material.roughness = 0.25
	quad.material = material
	panel.mesh = quad
	panel.put(new_drawing)
	return panel


func material() -> StandardMaterial3D:
	return (mesh as QuadMesh).material as StandardMaterial3D


func put(new_drawing: Control) -> void:
	if drawing != null:
		drawing.queue_free()
	drawing = new_drawing
	drawing.size = Vector2(viewport.size)
	viewport.add_child(drawing)
	redraw()


func redraw() -> void:
	drawing.queue_redraw()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
