class_name HospitalXraySnapshot
extends Node
## Takes a real X-ray of anything that can be carried, once: draws its meshes from the
## front with what is behind added up, then turns the sums into a film.

const PIXELS := Vector2i(320, 400)
const KEPT := 4 # In a save.

static var _made_here: Array[String] = []


## The film's id. Where nothing can be drawn it shows a film of something plain.
static func id_of(item: Held) -> String:
	return "thing/" + item.title.replace("/", " ")


static func take(host: Node, item: Held) -> void:
	var id := id_of(item)
	if HospitalXrayFilm.snapshots.has(id) or DisplayServer.get_name() == "headless":
		return
	var camera_view := SubViewport.new()
	camera_view.size = PIXELS
	camera_view.own_world_3d = true
	camera_view.use_hdr_2d = true
	camera_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var bounds := AABB()
	var is_first := true
	for node: Node in item.find_children("*", "MeshInstance3D", true, false):
		var shown := node as MeshInstance3D
		if shown.mesh == null or not shown.visible:
			continue
		var place := Transform3D.IDENTITY
		var up: Node3D = shown
		while up != null and up != item:
			place = up.transform * place
			up = up.get_parent() as Node3D
		for surface: int in shown.mesh.get_surface_count():
			var copy := MeshInstance3D.new()
			copy.mesh = shown.mesh
			copy.transform = place
			camera_view.add_child(copy)
			for other: int in shown.mesh.get_surface_count():
				copy.set_surface_override_material(other, _ray(shown.get_active_material(other)))
			break
		var box := place * shown.mesh.get_aabb()
		bounds = box if is_first else bounds.merge(box)
		is_first = false
	if is_first:
		camera_view.free()
		return
	var middle := bounds.get_center()
	var tall := maxf(bounds.size.y, bounds.size.x * HospitalXrayFilm.TALL) * 1.5
	for node: Node in camera_view.get_children():
		for surface: int in (node as MeshInstance3D).mesh.get_surface_count():
			((node as MeshInstance3D).get_surface_override_material(surface) as ShaderMaterial).set_shader_parameter(&"deep", tall * 0.4)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = tall
	eye.position = middle + Vector3(0, 0, tall)
	eye.near = 0.001
	eye.far = tall * 3.0
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color.BLACK
	air.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	eye.environment = air
	camera_view.add_child(eye)
	host.add_child(camera_view)
	eye.current = true
	var darkroom := SubViewport.new()
	darkroom.size = PIXELS
	darkroom.disable_3d = true
	darkroom.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var paper := TextureRect.new()
	paper.texture = camera_view.get_texture()
	paper.size = Vector2(PIXELS)
	var bath := ShaderMaterial.new()
	bath.shader = preload("xray_develop.gdshader")
	bath.set_shader_parameter(&"blank", HospitalXrayFilm.texture("empty"))
	paper.material = bath
	darkroom.add_child(paper)
	host.add_child(darkroom)
	for frame: int in 3:
		await RenderingServer.frame_post_draw
	if not is_instance_valid(darkroom):
		return
	var picture := darkroom.get_texture().get_image()
	camera_view.queue_free()
	darkroom.queue_free()
	if picture == null or picture.is_empty():
		return
	picture.convert(Image.FORMAT_L8)
	picture.generate_mipmaps()
	HospitalXrayFilm.snapshots[id] = ImageTexture.create_from_image(picture)
	_made_here.erase(id)
	_made_here.append(id)


static func _ray(surface: Material) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = preload("xray_solid.gdshader")
	var plain := surface as BaseMaterial3D
	made.set_shader_parameter(&"metal", plain.metallic if plain != null else 0.0)
	return made


## The last few, small enough to keep in a save.
static func capture() -> Dictionary:
	var kept := {}
	for id: String in _made_here.slice(-KEPT):
		var picture := HospitalXrayFilm.snapshots[id].get_image()
		picture.clear_mipmaps()
		kept[id] = Marshalls.raw_to_base64(picture.save_webp_to_buffer(true, 0.6))
	return kept


static func restore(kept: Dictionary) -> void:
	for id: String in kept:
		var picture := Image.new()
		if not HospitalXrayFilm.snapshots.has(id) and picture.load_webp_from_buffer(Marshalls.base64_to_raw(String(kept[id]))) == OK:
			picture.convert(Image.FORMAT_L8)
			picture.generate_mipmaps()
			HospitalXrayFilm.snapshots[id] = ImageTexture.create_from_image(picture)
			_made_here.append(id)
