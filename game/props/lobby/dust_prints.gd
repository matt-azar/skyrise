extends Prop
## Gray footprints with ribbed soles, from the door as far as the mop bucket.

const STEPS := 11
const STRIDE := 0.44
const RIBS := 9
const SOLE := Vector2(0.115, 0.31)


func _ready() -> void:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	made.set_normal(Vector3.UP)
	for step: int in STEPS:
		var side := 1.0 if step % 2 == 0 else -1.0
		var foot := Transform3D(Basis(Vector3.UP, -side * 0.12), Vector3(side * 0.12, 0.003, -step * STRIDE))
		# The dust wears off on the way.
		made.set_color(Color(1, 1, 1, lerpf(0.85, 0.2, step / float(STEPS - 1))))
		for rib: int in RIBS:
			var along := (rib + 0.5) / RIBS - 0.5
			# Round at both ends, and narrower at the waist of the sole.
			var half := SOLE.x / 2.0 * sqrt(maxf(1.0 - pow(absf(along) * 1.9, 4.0), 0.1)) * (1.0 - 0.16 * exp(-pow((along - 0.1) * 7.0, 2.0)))
			var deep := SOLE.y / RIBS * 0.3
			var middle := along * SOLE.y
			var corners: Array[Vector3] = [Vector3(-half, 0, middle - deep), Vector3(half, 0, middle - deep), Vector3(half, 0, middle + deep), Vector3(-half, 0, middle + deep)]
			for corner: int in [0, 1, 2, 0, 2, 3]:
				made.add_vertex(foot * corners[corner])
	var dust := StandardMaterial3D.new()
	dust.albedo_color = Color("5a5751")
	dust.vertex_color_use_as_albedo = true
	dust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.roughness = 1.0
	made.set_material(dust)
	var shown := part(made.commit(), Vector3.ZERO)
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.visibility_range_end = 20.0
