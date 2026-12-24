class_name MobyCabinKit
## What several things in the cabin, the mess and the mates' rooms share.


## A whale-oil flame that costs no light.
static func flame(prop: Prop, at: Vector3, tall := 1.0, parent: Node3D = null) -> Node3D:
	var made := prop.pivot(at, parent if parent != null else prop)
	var fire := MeshInstance3D.new()
	fire.mesh = HotelParts.shared("moby_cabin_flame", func() -> Array:
		return [[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0055, 0.006), Vector2(0.0068, 0.012), Vector2(0.004, 0.024), Vector2(0, 0.036)]), HotelCandle._burning(), 10), Transform3D.IDENTITY]])
	fire.scale = Vector3.ONE * tall
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire.visibility_range_end = 16.0
	made.add_child(fire)
	var halo := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * 0.24 * tall
	sheet.material = HotelCandle._halo()
	halo.mesh = sheet
	halo.position.y = 0.014
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.visibility_range_end = 12.0
	made.add_child(halo)
	return made


## Smoke that rises in a thin thread. It starts off.
static func smoke(prop: Prop, at: Vector3, parent: Node3D = null) -> CPUParticles3D:
	var made := CPUParticles3D.new()
	made.position = at
	made.amount = 14
	made.lifetime = 2.6
	made.emitting = false
	made.direction = Vector3.UP
	made.spread = 7.0
	made.gravity = Vector3(0, 0.05, 0)
	made.initial_velocity_min = 0.09
	made.initial_velocity_max = 0.14
	made.scale_amount_min = 0.6
	made.scale_amount_max = 1.2
	var grow := Curve.new()
	grow.max_value = 3.0
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 2.6))
	made.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.8, 0.78, 0.74, 0.22))
	fade.set_color(1, Color(0.8, 0.78, 0.74, 0.0))
	made.color_ramp = fade
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * 0.035
	sheet.material = _puff()
	made.mesh = sheet
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.visibility_range_end = 9.0
	(parent if parent != null else prop).add_child(made)
	return made


static func _puff() -> StandardMaterial3D:
	var material := HotelCandle._halo()
	material.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	var round_one := (material.albedo_texture as GradientTexture2D).duplicate() as GradientTexture2D
	round_one.gradient = Gradient.new()
	round_one.gradient.set_color(0, Color.WHITE)
	round_one.gradient.set_color(1, Color(1, 1, 1, 0))
	material.albedo_texture = round_one
	return material


static func player_near(prop: Node3D) -> Player:
	return prop.get_tree().get_first_node_in_group(&"player") as Player


## True if the player can't see a point given from the prop's origin, so that a
## thing may change there.
static func is_unseen(prop: Node3D, at: Vector3) -> bool:
	var ship := Pequod.of(prop)
	return ship != null and not ship.is_watched(prop.to_global(at))


## Calls `action` every few seconds while nobody sees the point.
static func behind_back(prop: Node3D, seconds: float, at: Vector3, action: Callable) -> Timer:
	var timer := Timer.new()
	timer.name = "BehindBack"
	timer.wait_time = seconds
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		if is_unseen(prop, at):
			action.call())
	prop.add_child(timer)
	return timer


## True once a thing taken from its place may be found there again: nobody holds
## it, and wherever it was put down, nobody sees it go.
static func may_go_home(prop: Node3D, id: String) -> bool:
	if Hands.has(prop, id):
		return false
	var floors := FloorManager.containing(prop)
	for node: Node in floors.floor_root.get_children():
		if node is Hands.Dropped and (node as Hands.Dropped).item.id == StringName(id):
			if Pequod.of(prop).is_watched((node as Hands.Dropped).global_position):
				return false
			node.queue_free()
	return true


## Lets a handle be used, or not. One that can't be is out of the way of what is
## behind it, which `enabled` alone doesn't do.
static func enable(handle: Interactable, on: bool) -> void:
	handle.enabled = on
	handle.collision_layer = Interactable.LAYER if on else 0


## Stops drawing a prop's small moving parts from across the ship.
static func only_near(prop: Prop, reach := 9.0) -> void:
	for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
		if node.owner != prop and (node as MeshInstance3D).visibility_range_end == 0.0:
			(node as MeshInstance3D).visibility_range_end = reach
