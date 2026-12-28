class_name HauntedFilm
## What Mr. Finch's cameras take: real pictures of the house, in brown, and
## sometimes somebody the eye did not see.

const SHOT := Vector2i(384, 288)
## Spirits on this layer show in his cameras and never to the player's eye.
const ONLY_ON_FILM := 1 << 17
## Cameras held in the hand are on this one, which film never shows.
const BEHIND_LENS := 1 << 16
const TINT := Color("f0dcb6")


## A picture of what a lens at `eye` sees now, or null without a screen.
static func take(host: Node, eye: Transform3D, field := 62.0) -> Image:
	if DisplayServer.get_name() == "headless":
		await host.get_tree().process_frame
		return null
	var plate := SubViewport.new()
	SecondView.like_the_screen(plate)
	plate.size = SHOT
	plate.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(plate)
	var lens := Camera3D.new()
	lens.fov = field
	lens.cull_mask = 0xFFFFF & ~BEHIND_LENS
	plate.add_child(lens)
	lens.global_transform = eye
	lens.make_current()
	for i: int in 3:
		await host.get_tree().process_frame
	var shot := plate.get_texture().get_image()
	plate.queue_free()
	if shot == null or shot.is_empty():
		return null
	_expose(shot)
	return shot


## Black and white, and as bright as a long exposure would make it.
static func _expose(shot: Image) -> void:
	shot.convert(Image.FORMAT_L8)
	var small := shot.duplicate() as Image
	small.resize(48, 36)
	var tones := small.get_data()
	tones.sort()
	var white := float(tones[int(tones.size() * 0.95)])
	shot.convert(Image.FORMAT_RGB8)
	shot.adjust_bcs(clampf(215.0 / maxf(white, 12.0), 1.0, 7.0), 1.12, 0.0)


## Puts somebody pale where a lens will catch them. Free it after the picture.
static func stranger(room: Node3D, eye: Transform3D, who: String) -> HauntedGhost:
	var space := room.get_world_3d().direct_space_state
	var ahead := -eye.basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	for tries: int in 8:
		var way := ahead.rotated(Vector3.UP, randf_range(-0.42, 0.42))
		var spot := eye.origin + way * randf_range(2.2, 4.4)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye.origin, spot, 1)).is_empty():
			continue
		var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(spot, spot + Vector3.DOWN * 2.6, 1))
		if ground.is_empty():
			continue
		var floors := FloorManager.containing(room)
		var ghost := HauntedGhost.add_to(floors.floor_root if floors != null else room, who)
		ghost.global_position = ground.position
		ghost.global_rotation.y = atan2(-way.x, -way.z)
		only_on_film(ghost)
		ghost.appear(0.0, 0.8)
		return ghost
	return null


static func only_on_film(ghost: Node3D) -> void:
	for mesh: Node in ghost.find_children("*", "VisualInstance3D", true, false):
		(mesh as VisualInstance3D).layers = ONLY_ON_FILM
	var player := ghost.get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		player.camera.cull_mask &= ~ONLY_ON_FILM


static func pack(shot: Image) -> String:
	return Marshalls.raw_to_base64(shot.save_jpg_to_buffer(0.68)) if shot != null else ""


static func unpack(packed: String) -> Image:
	if packed.is_empty():
		return null
	var shot := Image.new()
	return shot if shot.load_jpg_from_buffer(Marshalls.base64_to_raw(packed)) == OK else null


## A picture as something to put on a print.
static func face(packed: String, glow := 0.0) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = TINT
	made.roughness = 0.45
	var shot := unpack(packed)
	if shot != null:
		made.albedo_texture = ImageTexture.create_from_image(shot)
	else:
		made.albedo_color = Color("3a2c20")
	if glow > 0.0 and shot != null:
		made.emission_enabled = true
		made.emission_texture = made.albedo_texture
		made.emission = TINT
		made.emission_energy_multiplier = glow
	return made
