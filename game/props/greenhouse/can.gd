class_name GreenhouseCan
extends GreenhouseToolPlace
## The watering can on its shelf. It starts empty.
##
## Anything that can be watered sets the meta GreenhouseCan.THIRSTY on its
## Interactable: a Callable that gets the player. F and E then both water it.

const THIRSTY := &"greenhouse_water"
const SIP := 0.15
const PATCHES := &"greenhouse_patches"
const COPPER := "#b0693c r0.35 m0.9"
const BRASS := "#b8924a r0.3 m0.9"


func _ready() -> void:
	words("RETURN THE CAN", 0.0165, Vector3(0, 1.5275, 0.0095), Color("ece6d2"), "serif_bold").shaded = true
	keep(make(), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-0.05, 1.12, 0.14)), Vector3(0.52, 0.34, 0.24), Vector3(0, 1.28, 0.17))


## Pours a little on `target`, or on the ground in view. Returns false if the
## can is empty.
static func pour(player: Player, can: Held, target: Interactable = null) -> bool:
	var level := float(can.data.get("water", 0.0))
	if level < 0.01:
		Captions.say(player, "The can is empty.")
		return false
	if can.has_meta(&"busy"):
		return true
	can.data["water"] = maxf(level - SIP, 0.0) if level > SIP + 0.05 else 0.0
	_tilt(can)
	Sounds.play(player.camera, "greenhouse_pour", Vector3(0, -0.4, -0.7), -9.0, randf_range(0.95, 1.05))
	if target != null and is_instance_valid(target) and target.has_meta(THIRSTY):
		(target.get_meta(THIRSTY) as Callable).call(player)
	else:
		stain(player, Color(0.03, 0.035, 0.04, 0.55), 0.3)
	return true


## Leaves a patch on whatever flat thing the player looks at. It dries up.
static func stain(player: Player, color: Color, wide: float) -> void:
	var from := player.camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - player.camera.global_basis.z * 3.5, 1, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.8:
		return
	var fade := GradientTexture2D.new()
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(0.5, 0.0)
	fade.width = 64
	fade.height = 64
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.55, 0.8, 1.0])
	fade.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	var paint := StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = fade
	paint.albedo_color = color
	paint.roughness = 0.12
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(wide, wide * randf_range(0.75, 0.95)) * 2.0
	sheet.material = paint
	var patch := MeshInstance3D.new()
	patch.mesh = sheet
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.add_to_group(PATCHES)
	var floors := FloorManager.containing(hit.collider)
	(floors.floor_root if floors != null else player.get_parent()).add_child(patch)
	patch.global_position = hit.position + Vector3.UP * randf_range(0.002, 0.004)
	patch.rotation.y = randf() * TAU
	patch.scale = Vector3.ONE * 0.3
	var life := patch.create_tween()
	life.tween_property(patch, "scale", Vector3.ONE, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	life.tween_interval(12.0)
	life.tween_property(paint, "albedo_color:a", 0.0, 40.0)
	life.tween_callback(patch.queue_free)
	var others := patch.get_tree().get_nodes_in_group(PATCHES)
	if others.size() > 10:
		others[0].queue_free()


## A copper can with a long spout, pointing along -Z.
static func make() -> Held:
	var can := Held.new(&"greenhouse_can", "Watering can", Vector3(0.18, 0.24, 0.4))
	can.data = {"water": 0.0}
	can.verb = "Pour"
	can.pose = Transform3D(Basis.from_euler(Vector3(0.06, 0.22, 0)), Vector3(0.24, -0.4, -0.52))
	can.on_use = func(player: Player) -> void:
		var target := player.target
		pour(player, can, target if target != null and target.has_meta(THIRSTY) else null)
	var body := Node3D.new()
	body.name = "Body"
	can.add_child(body)
	var copper := Blocks.material(COPPER)
	var brass := Blocks.material(BRASS)
	var pieces: Array[Mesh] = [
		Shapes.lathe(PackedVector2Array([Vector2(0.0001, 0.004), Vector2(0.074, 0.004), Vector2(0.078, 0), Vector2(0.083, 0.008), Vector2(0.081, 0.02), Vector2(0.079, 0.09), Vector2(0.074, 0.12), Vector2(0.062, 0.14), Vector2(0.046, 0.15), Vector2(0.044, 0.164), Vector2(0.05, 0.17), Vector2(0.045, 0.17), Vector2(0.041, 0.15), Vector2(0.0001, 0.148)]), copper, 32),
		Shapes.lathe(PackedVector2Array([Vector2(0.081, 0.028), Vector2(0.0835, 0.03), Vector2(0.0835, 0.036), Vector2(0.081, 0.038)]), brass, 32),
		Shapes.lathe(PackedVector2Array([Vector2(0.078, 0.1), Vector2(0.0805, 0.102), Vector2(0.0795, 0.108), Vector2(0.076, 0.11)]), brass, 32),
		Shapes.tube(_curve([Vector3(0, 0.035, -0.07), Vector3(0, 0.05, -0.13), Vector3(0, 0.12, -0.19), Vector3(0, 0.2, -0.27)]), 0.0115, copper, 12),
		Shapes.tube(PackedVector3Array([Vector3(0, 0.1, -0.06), Vector3(0, 0.135, -0.205)]), 0.004, brass, 8),
		Shapes.tube(_curve([Vector3(0, 0.155, -0.045), Vector3(0, 0.225, -0.035), Vector3(0, 0.245, 0.03), Vector3(0, 0.2, 0.1), Vector3(0, 0.1, 0.115), Vector3(0, 0.045, 0.078)]), 0.0065, brass, 10),
	]
	for mesh: Mesh in pieces:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		body.add_child(node)
	var rose := MeshInstance3D.new()
	rose.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.012, -0.012), Vector2(0.014, 0.0), Vector2(0.03, 0.028), Vector2(0.031, 0.032), Vector2(0.026, 0.037), Vector2(0.0001, 0.041)]), brass, 24)
	rose.position = Vector3(0, 0.2, -0.27)
	rose.rotation.x = -0.72
	body.add_child(rose)
	var spray := _spray()
	spray.position = Vector3(0, 0.235, -0.3)
	body.add_child(spray)
	return can


static func _tilt(can: Held) -> void:
	if not can.is_inside_tree():
		return
	can.set_meta(&"busy", true)
	var body := can.get_node(^"Body") as Node3D
	var spray := body.get_node(^"Spray") as GPUParticles3D
	var move := can.create_tween()
	move.tween_property(body, "rotation:x", -0.72, 0.28).set_trans(Tween.TRANS_SINE)
	move.parallel().tween_property(body, "position:y", 0.09, 0.28).set_trans(Tween.TRANS_SINE)
	move.tween_callback(func() -> void: spray.emitting = true)
	move.tween_interval(0.95)
	move.tween_callback(func() -> void: spray.emitting = false)
	move.tween_property(body, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	move.parallel().tween_property(body, "position:y", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	move.tween_callback(func() -> void: can.remove_meta(&"busy"))


static func _spray() -> GPUParticles3D:
	var spray := GPUParticles3D.new()
	spray.name = "Spray"
	spray.emitting = false
	spray.amount = 110
	spray.lifetime = 0.55
	spray.local_coords = false
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	var move := ParticleProcessMaterial.new()
	move.direction = Vector3(0, 0.25, -1)
	move.spread = 9.0
	move.initial_velocity_min = 0.8
	move.initial_velocity_max = 1.1
	move.gravity = Vector3(0, -7.0, 0)
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	move.emission_sphere_radius = 0.018
	spray.process_material = move
	var drop := BoxMesh.new()
	drop.size = Vector3(0.0016, 0.022, 0.0016)
	drop.material = Blocks.material("#cfe6f2 r0.05 a0.55")
	spray.draw_pass_1 = drop
	return spray


static func _curve(points: Array[Vector3]) -> PackedVector3Array:
	var curve := Curve3D.new()
	curve.bake_interval = 0.012
	for i: int in points.size():
		var way := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		curve.add_point(points[i], -way, way)
	return curve.get_baked_points()
