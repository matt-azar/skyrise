extends Node3D
## The works of a disposable camera: twelve pictures and no way to see them
## until they are printed. It is a child of the thing the player carries.
##
## The shop always gives back one more than was taken. That one is taken from
## behind.

const Photos := preload("res://game/props/mall/west16/photos.gd")
const Figure := preload("res://game/props/mall/west16/figure.gd")
const ID := &"disposable_camera"
const OWN_LAYER := 8 # Its own body, so it is never in its own pictures.
const ALL := 0xFFFFF

var shots: Array[Image] = []
var extra: Image
var extra_at := 0

var _picture: SubViewport
var _lens: Camera3D
var _flash: OmniLight3D
var _busy := false


static func make() -> Held:
	var item := Held.new(ID, "Disposable camera", Vector3(0.12, 0.065, 0.04))
	var works: Node3D = load("res://game/props/mall/west16/disposable.gd").new()
	works.name = "Works"
	for block: Array in [
		[Vector3(0.12, 0.062, 0.028), Vector3(0, 0.031, 0), "#f0b040 r0.5"], [Vector3(0.122, 0.02, 0.029), Vector3(0, 0.014, 0), "#d86c9c r0.5"],
		[Vector3(0.026, 0.016, 0.004), Vector3(0, 0.05, 0.0145), "#1d1f24 r0.2"], [Vector3(0.026, 0.02, 0.004), Vector3(0.04, 0.046, 0.0145), "#fff8e8 r0.2 g0.6"],
		[Vector3(0.026, 0.016, 0.004), Vector3(0, 0.05, -0.0145), "#1d1f24 r0.2"], [Vector3(0.018, 0.006, 0.014), Vector3(-0.04, 0.064, 0), "#d04030 r0.5"]]:
		Blocks.add_mesh(item, "Part%d" % item.get_child_count(), Blocks.rounded_mesh(block[0], 0.0025, block[2]), block[1])
	Blocks.add_mesh(item, "Lens", Blocks.cylinder_mesh(Vector3(0.026, 0.012, 0.026), "#1d1f24 r0.2"), Vector3(0, 0.027, 0.016)).rotation.x = PI / 2.0
	Blocks.add_mesh(item, "Wheel", Blocks.cylinder_mesh(Vector3(0.022, 0.008, 0.022), "#3a3c44 r0.6"), Vector3(0.047, 0.058, -0.007))
	for node: Node in item.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).layers = 1 << (OWN_LAYER - 1)
	item.add_child(works)
	item.pose = Transform3D(Basis(Vector3.UP, PI + 0.1), Vector3(0.13, -0.17, -0.3))
	item.verb = "Take a picture (12 left)"
	item.on_use = Callable(works, &"shoot")
	return item


func left() -> int:
	return Photos.ROLL - shots.size()


func shoot(player: Player) -> void:
	if _busy:
		return
	if left() <= 0:
		sound("click")
		Captions.say(self, "That was the last one. The photo shop will want this.")
		return
	_busy = true
	if _picture == null:
		_build()
	sound("mall_shutter")
	_flash.light_energy = 1.3
	_lens.cull_mask = ALL & ~(1 << (OWN_LAYER - 1)) & ~(1 << (Figure.LAYER - 1))
	_lens.global_transform = player.camera.global_transform
	shots.append(await _develop())
	if not is_inside_tree():
		return
	create_tween().tween_property(_flash, "light_energy", 0.0, 0.2)
	if shots.size() in [2, 5, 9] or extra == null:
		await _take_extra(player)
	if not is_inside_tree():
		return
	var item := get_parent() as Held
	item.verb = "Take a picture (%d left)" % left() if left() > 0 else "Take a picture (none left)"
	Hands.of(player).describe()
	await get_tree().create_timer(0.25, false).timeout
	if not is_inside_tree():
		return
	sound("mall_wind")
	_busy = false


func sound(id: String) -> void:
	Sounds.play(self, id, Vector3.ZERO, -6.0)


## All of them, with the one nobody took somewhere among them.
func finish() -> Array[Image]:
	var all := shots.duplicate()
	if extra != null:
		all.insert(clampi(extra_at, 0, all.size()), extra)
	return all


func _take_extra(player: Player) -> void:
	var figure := Figure.build(player)
	get_tree().root.add_child(figure)
	Figure.follow(figure, player)
	var eye := player.global_position + Vector3.UP * 1.9
	var back := (player.camera.global_basis.z * Vector3(1, 0, 1)).normalized()
	var query := PhysicsRayQueryParameters3D.create(eye, eye + back * 3.6, 1, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	var room := 3.6 if hit.is_empty() else eye.distance_to(hit.position)
	_lens.cull_mask = ALL & ~(1 << (OWN_LAYER - 1))
	_lens.global_position = eye + back * maxf(room - 0.25, 0.3) + back.cross(Vector3.UP) * 0.35
	_lens.look_at(eye - back * 1.2 - Vector3.UP * 0.7)
	extra = await _develop()
	extra_at = shots.size()
	figure.queue_free()


func _develop() -> Image:
	_picture.render_target_update_mode = SubViewport.UPDATE_ONCE
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return Photos.blank()
	var image := _picture.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.adjust_bcs(1.12, 1.06, 1.05)
	return image


func _build() -> void:
	_picture = SubViewport.new()
	_picture.size = Photos.SIZE
	_picture.msaa_3d = Viewport.MSAA_4X
	_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_picture)
	_lens = Camera3D.new()
	_lens.fov = 56
	_lens.near = 0.08
	_picture.add_child(_lens)
	_flash = OmniLight3D.new()
	_flash.omni_range = 7.0
	_flash.light_energy = 0.0
	_flash.light_color = Color("fff4e4")
	_flash.position = Vector3(0, 0.05, 0.02)
	add_child(_flash)
