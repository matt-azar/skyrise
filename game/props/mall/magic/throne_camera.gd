extends Prop
## The grotto's portrait camera. It counts to eight, long enough to reach the
## throne, and prints what it saw. You don't come out. What you hold does.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const LENS := Vector3(0, 1.42, 0.2)
const LAYER := 1 << (Theater.ONLY_ON_FILM - 1)
const SHOT := Vector2i(384, 288)

## Where the throne's cushion is, from the camera.
@export var throne := Vector3(0, 0.85, 3.6)

var last: Image

var _count: Label3D
var _flash: OmniLight3D
var _light: MeshInstance3D
var _start: Interactable
var _busy := false


func _ready() -> void:
	var join := Kit.Join.new()
	for i: int in 3:
		var a := TAU * i / 3.0 + 0.5
		join.tube([Vector3(0, 1.2, 0), Vector3(sin(a) * 0.36, 0.0, cos(a) * 0.36)], 0.016, "walnut")
	join.cylinder(0.05, 0.08, Vector3(0, 1.23, 0), "brass")
	join.rounded(Vector3(0.24, 0.22, 0.16), 0.012, Vector3(0, 1.41, 0), "walnut")
	for i: int in 4:
		join.box(Vector3(0.2 - i * 0.012, 0.18 - i * 0.012, 0.018), Vector3(0, 1.41, 0.09 + i * 0.022), "#2a1218 r0.9")
	join.cylinder(0.05, 0.06, Vector3(0, 1.42, 0.18), "brass", Vector3(PI / 2.0, 0, 0))
	join.cylinder(0.036, 0.062, Vector3(0, 1.42, 0.181), "#0a1420 r0.05", Vector3(PI / 2.0, 0, 0))
	join.tube([Vector3(0.1, 1.5, 0), Vector3(0.2, 1.62, 0), Vector3(0.2, 1.72, 0)], 0.008, "brass")
	join.lathe([Vector2(0.02, 0.0), Vector2(0.09, 0.05), Vector2(0.095, 0.055), Vector2(0.0, 0.02)], Vector3(0.2, 1.72, 0), "chrome")
	join.box(Vector3(0.18, 0.1, 0.02), Vector3(0, 1.58, 0), "#1d1f24 r0.5")
	part(join.done(), Vector3.ZERO)
	_light = ball(0.012, Vector3(-0.09, 1.5, 0.09), "#401010 r0.3")
	_count = words("SMILE", 0.055, Vector3(0, 1.58, 0.012), Color(1.8, 0.7, 0.3), "terminal")
	var behind := words("SMILE", 0.055, Vector3(0, 1.58, -0.012), Color(1.8, 0.7, 0.3), "terminal")
	behind.rotation.y = PI
	_count.set_meta(&"back", behind)
	_flash = lamp(Vector3(0.2, 1.8, 0.2), Color("fff4e0"), 0.0, 7.0)
	_start = handle("Start the timer", Vector3(0.34, 0.5, 0.4), Vector3(0, 1.45, 0.02), func(_player: Player) -> void: _shoot())


func _say_count(text: String) -> void:
	_count.text = text
	(_count.get_meta(&"back") as Label3D).text = text


func _shoot() -> void:
	if _busy:
		return
	_busy = true
	_start.enabled = false
	Captions.say(self, "Eight seconds. The throne is free.")
	for number: int in range(8, 0, -1):
		_say_count(str(number))
		sound("mall_magic_beep", LENS, -10.0, 1.4 if number < 4 else 1.0)
		_light.mesh = Shapes.sphere(Vector3.ONE * 0.024, Blocks.material("#ff3020 g3"))
		await get_tree().create_timer(0.5 if number > 3 else 0.7, false).timeout
		_light.mesh = Shapes.sphere(Vector3.ONE * 0.024, Blocks.material("#401010 r0.3"))
		await get_tree().create_timer(0.5 if number > 3 else 0.3, false).timeout
	_say_count("!")
	var player := Kit.player_of(self)
	var seated := player != null and player.seat != null and to_local(player.seat.global_position).distance_to(throne) < 1.2
	var props: Array[Node] = []
	if seated and Hands.of(player).item != null:
		props = _pose_item(Hands.of(player).item, player.seat)
	var picture := SubViewport.new()
	picture.size = SHOT
	picture.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(picture)
	var eye := Camera3D.new()
	eye.fov = 50
	eye.cull_mask = 1 | LAYER
	picture.add_child(eye)
	eye.global_position = to_global(LENS + Vector3(0, 0, 0.05))
	eye.look_at(to_global(throne + Vector3(0, 0.35, 0)))
	sound("camera_flash", LENS, -4.0)
	_flash.light_energy = 2.6
	await get_tree().process_frame
	await get_tree().process_frame
	last = null if DisplayServer.get_name() == "headless" else picture.get_texture().get_image()
	picture.queue_free()
	for node: Node in props:
		node.queue_free()
	create_tween().tween_property(_flash, "light_energy", 0.0, 0.3)
	await get_tree().create_timer(0.8, false).timeout
	sound("printer", LENS, -10.0)
	_say_count("SMILE")
	await get_tree().create_timer(0.8, false).timeout
	_busy = false
	_start.enabled = true
	if player == null or Kit.distance(self) > 9.0:
		return
	var said := "A very good picture of a chair."
	if not props.is_empty():
		said = "The chair, and floating in front of it: " + Hands.of(player).item.title.to_lower() + "."
	elif seated:
		said = "You held still. It didn't help."
	Hands.of(player).take(_photo())
	Captions.say(self, said, 5.0)
	fact("grotto_photo")


## Hangs a copy of what the player carries over the throne, for the lens only.
func _pose_item(item: Held, seat: Seat) -> Array[Node]:
	var made: Array[Node] = []
	var hand := seat.global_transform * Transform3D(Basis.from_euler(Vector3(0.3, 0.4, 0)), Vector3(0.12, 0.42, 0.3))
	if item.id == &"mall_santa_hat":
		hand = seat.global_transform * Transform3D(Basis.from_euler(Vector3(-0.1, 0.2, 0)), Vector3(0, 0.78, 0.0))
	elif item.id == &"mall_mustache":
		hand = seat.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.66, 0.1))
	for shape: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
		if not shape.visible:
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = shape.mesh
		copy.layers = LAYER
		add_child(copy)
		copy.global_transform = hand * (item.global_transform.affine_inverse() * shape.global_transform)
		made.append(copy)
	return made


func _photo() -> Held:
	var held := Held.new(&"mall_photo", "Grotto photo", Vector3(0.13, 0.006, 0.11))
	box(Vector3(0.136, 0.001, 0.112), Vector3(0, 0.0005, 0), "#fbf8f0 r0.3", held)
	if last != null and not last.is_empty():
		last.adjust_bcs(1.05, 1.05, 1.0)
		var paper := StandardMaterial3D.new()
		paper.albedo_texture = ImageTexture.create_from_image(last)
		paper.roughness = 0.35
		paper.emission_enabled = true
		paper.emission_texture = paper.albedo_texture
		paper.emission_energy_multiplier = 0.25
		var quad := QuadMesh.new()
		quad.size = Vector2(0.12, 0.09)
		quad.material = paper
		part(quad, Vector3(0, 0.0014, -0.005), held).rotation.x = -PI / 2.0
	var line := words("Perpetua Galleria, Christmas", 0.0068, Vector3(0, 0.0016, 0.047), Color("a8282c"), "script", held)
	line.rotation.x = -PI / 2.0
	held.pose = Transform3D(Basis.from_euler(Vector3(1.15, 0, 0.04)), Vector3(0.09, -0.07, -0.27))
	return held
