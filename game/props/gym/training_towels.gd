extends Prop
## Clean towels and the spray bottle. Spray leaves drops on whatever it hits, and
## a towel wipes them off again.

const MARKS := &"gym_drops"
const MOST := 14
const BOTTLE := Vector3(0.3, 0.92, 0.02)
const TOWELS := Vector3(-0.18, 0.92, 0)

static var _drops: StandardMaterial3D

var _bottle: MeshInstance3D
var _pile: Array[MeshInstance3D] = []


func _ready() -> void:
	_bottle = part(_bottle_mesh(), BOTTLE)
	for i: int in 6:
		_pile.append(part(_towel_mesh(i), TOWELS + Vector3((i % 3 - 1) * 0.15, 0.065 + (i / 3) * 0.115, 0)))
	GymOffer.add(self, Vector3(0.16, 0.34, 0.2), BOTTLE + Vector3(0, 0.13, 0.02),
			func() -> String: return "Take the spray bottle" if _bottle.visible else ("Put back the spray bottle" if Hands.has(self, "gym_spray") else ""), _use_bottle)
	GymOffer.add(self, Vector3(0.5, 0.32, 0.34), TOWELS + Vector3(0, 0.12, 0.02),
			func() -> String: return "Put back the towel" if Hands.has(self, "gym_towel") else ("Take a towel" if _pile[0].visible else ""), _use_towels)


func _use_bottle(player: Player) -> void:
	if _bottle.visible:
		var held := Held.new(&"gym_spray", "Spray bottle", Vector3(0.09, 0.26, 0.09))
		part(_bottle_mesh(), Vector3.ZERO, held)
		held.verb = "Spray"
		held.pose = Transform3D(Basis.from_euler(Vector3(0.05, 0.12, 0)), Vector3(0.2, -0.36, -0.42))
		held.on_use = _spray
		Hands.of(player).take(held)
	else:
		Hands.of(player).discard()
	_bottle.visible = not _bottle.visible
	sound("gym_training_pin", BOTTLE, -16.0, 0.8)


func _use_towels(player: Player) -> void:
	if Hands.has(self, "gym_towel"):
		Hands.of(player).discard()
		for i: int in _pile.size():
			if not _pile[i].visible:
				_pile[i].show()
				break
	else:
		for i: int in range(_pile.size() - 1, -1, -1):
			if _pile[i].visible:
				_pile[i].hide()
				break
		var held := Held.new(&"gym_towel", "Towel", Vector3(0.3, 0.05, 0.2))
		part(_folded_mesh(), Vector3(0, 0.02, 0), held)
		held.verb = "Wipe"
		held.pose = Transform3D(Basis.from_euler(Vector3(0.5, -0.2, 0.06)), Vector3(0.16, -0.27, -0.45))
		held.on_use = _wipe
		Hands.of(player).take(held)
	sound("rustle", TOWELS, -14.0, 1.2)


static func _aimed(player: Player) -> Dictionary:
	var from := player.camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - player.camera.global_basis.z * 1.9, 1, [player.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(query)


static func _spray(player: Player) -> void:
	Sounds.play(player.camera, "gym_training_spray", Vector3(0.1, -0.2, -0.4), -10.0, randf_range(0.95, 1.06))
	var hit := _aimed(player)
	if hit.is_empty():
		return
	var old := player.get_tree().get_nodes_in_group(MARKS)
	if old.size() >= MOST:
		old[0].queue_free()
	var mark := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * randf_range(0.26, 0.34)
	quad.material = _drops_look()
	mark.mesh = quad
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.add_to_group(MARKS)
	(hit.collider as Node3D).add_child(mark)
	var normal: Vector3 = hit.normal
	mark.global_transform = Transform3D(Basis.looking_at(-normal, Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).rotated(normal, randf() * TAU), hit.position + normal * 0.004)


static func _wipe(player: Player) -> void:
	var hit := _aimed(player)
	if hit.is_empty():
		return
	Sounds.play(player.camera, "gym_training_wipe", Vector3(0.1, -0.2, -0.4), -8.0, randf_range(0.92, 1.08))
	var gone := 0
	for mark: Node in player.get_tree().get_nodes_in_group(MARKS):
		if (mark as Node3D).global_position.distance_to(hit.position) < 0.5:
			mark.remove_from_group(MARKS)
			mark.queue_free()
			gone += 1
	if gone > 0:
		Captions.say(player, "Cleaner than you found it.", 2.0)


static func _drops_look() -> StandardMaterial3D:
	if _drops != null:
		return _drops
	var picture := Image.create_empty(96, 96, true, Image.FORMAT_RGBA8)
	picture.fill(Color(0.9, 0.96, 1.0, 0.0))
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i: int in 130:
		var way := dice.randf() * TAU
		var at := Vector2(48, 48) + Vector2(cos(way), sin(way)) * 42.0 * sqrt(dice.randf())
		var radius := dice.randf_range(0.7, 2.6)
		for x: int in range(int(at.x - 3), int(at.x + 4)):
			for y: int in range(int(at.y - 3), int(at.y + 4)):
				if x >= 0 and y >= 0 and x < 96 and y < 96 and Vector2(x, y).distance_to(at) < radius:
					picture.set_pixel(x, y, Color(0.9, 0.96, 1.0, 0.42))
	picture.generate_mipmaps()
	_drops = StandardMaterial3D.new()
	_drops.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_drops.albedo_texture = ImageTexture.create_from_image(picture)
	_drops.roughness = 0.04
	_drops.metallic_specular = 0.9
	return _drops


func _bottle_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.039, 0.004), Vector2(0.039, 0.12), Vector2(0.03, 0.15), Vector2(0.014, 0.17), Vector2(0.014, 0.185), Vector2(0, 0.185)] as Array[Vector2], Vector3.ZERO, "#7fb9e0 r0.25")
	made.cylinder(0.0395, 0.055, Vector3(0, 0.07, 0), "#f1ece0 r0.6", Vector3.ZERO, 24)
	made.text("SHINE", 0.02, Vector3(0, 0.07, 0.0402), "#1f57b8 r0.6", "round")
	made.cylinder(0.018, 0.02, Vector3(0, 0.192, 0), "#e4572e r0.5")
	made.rounded(Vector3(0.024, 0.03, 0.085), 0.008, Vector3(0, 0.215, -0.012), "#e4572e r0.5")
	made.rounded(Vector3(0.012, 0.05, 0.012), 0.005, Vector3(0, 0.185, -0.034), "#e4572e r0.5", Vector3(-20, 0, 0))
	return made.build()


## Rolled, with the club's stripe on it.
func _towel_mesh(i: int) -> Mesh:
	var made := BowlingAssembly.new()
	made.cylinder(0.064, 0.3, Vector3.ZERO, "#f1ece0 r0.95", Vector3(90, 0, i * 31.0), 18)
	made.cylinder(0.0646, 0.03, Vector3(0, 0, 0.08), "#f2b632 r0.95", Vector3(90, 0, i * 31.0), 18)
	for ring: int in 3:
		made.lathe([Vector2(0.018 + ring * 0.016, 0), Vector2(0.022 + ring * 0.016, 0)] as Array[Vector2], Vector3(0, 0, 0.1504), "#c9c2b2 r0.95", Vector3(90, 0, 0))
	return made.build()


func _folded_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	for i: int in 3:
		made.rounded(Vector3(0.3 - i * 0.006, 0.016, 0.2 - i * 0.004), 0.007, Vector3(0, i * 0.015 - 0.012, 0), "#f1ece0 r0.95")
	made.box(Vector3(0.03, 0.0008, 0.197), Vector3(0.09, 0.0266, 0), "#f2b632 r0.95")
	return made.build()
