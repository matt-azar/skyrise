extends Prop
## A blueprint in a brass frame. The picture is drawn from the building's own
## data, so it always shows the building as it is. Or nearly.

const DOTS := 620.0 # Pixels for each metre of paper.

## What it shows: elevation, plan or section.
@export var drawing := "plan"
@export var size := Vector2(1.5, 1.05)
## Stands the paper on its short side.
@export var tall := false


func _ready() -> void:
	if tall:
		size = Vector2(1.0, 1.5)
	var brass := "#a9854a r0.32 m1"
	for side: float in [-1.0, 1.0]:
		box(Vector3(size.x + 0.08, 0.04, 0.035), Vector3(0, side * (size.y / 2.0 + 0.02), 0.0175), brass)
		box(Vector3(0.04, size.y, 0.035), Vector3(side * (size.x / 2.0 + 0.02), 0, 0.0175), brass)
	var sheet := SubViewport.new()
	sheet.size = Vector2i(size * DOTS)
	sheet.disable_3d = true
	add_child(sheet)
	var lines := BlueprintSheet.new(drawing, Vector2(sheet.size))
	sheet.add_child(lines)
	Visited.whenever(self, func() -> void:
		lines.queue_redraw()
		sheet.render_target_update_mode = SubViewport.UPDATE_ONCE)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = sheet.get_texture()
	paper.roughness = 0.5
	paper.emission_enabled = true
	paper.emission_texture = sheet.get_texture()
	paper.emission_energy_multiplier = 0.15
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = paper
	part(quad, Vector3(0, 0, 0.012))
	var away := maxf(size.y, size.x / 1.7) * 0.56 / tan(deg_to_rad(25.0))
	var look := station("Look at the drawing", "[Esc]  Step away", Vector3(size.x, size.y, 0.05), Vector3(0, 0, 0.03), Vector3(0, 0, away), Vector3.ZERO)
	look.field_of_view = 50.0
	look.event_name = &"item_read"
