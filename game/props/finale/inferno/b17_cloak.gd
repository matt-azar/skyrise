class_name B17Cloak
extends FinaleAct
## The cloak of the hypocrites, gilded outside and lead within. It hangs on a stone where the last bridge
## fell. Only somebody who wears one is let into the procession. It weighs on every step as far as
## the well, and there it falls off.

const STAND := Vector2(16.5, 35.0) # Degrees and how far out. Also in tools/finale/land/b17.py.
const SLOW := 0.37 ## Of the usual pace.
const QUICK := 1.42 ## And for a while afterward.
const QUICK_FOR := 14.0
const SINKS := 0.24 ## Meters that the view goes down.
const FALLS_AT := 14.3 ## This far from the middle of the well.
const DEEP: Array[Vector3] = [Vector3(87.5, 97.0, -6.0), Vector3(77.5, 84.0, -8.2), Vector3(66.0, 74.0, -10.8), Vector3(55.5, 62.5, -13.8), Vector3(41.0, 52.0, -17.2), Vector3(21.5, 27.0, -25.0), Vector3(13.5, 19.5, -28.0)]

var worn := false

var _empty: Node3D
var _take: Interactable
var _hood: MeshInstance3D
var _dress: MeshInstance3D
var _fallen: MeshInstance3D
var _on := 0.0 # How far it has been put on.
var _facing := 0.0
var _walked := 0.0
var _was := Vector3.ZERO
var _safe := Vector3.INF
var _down := 0.0 # Seconds spent in a ditch.
var _light := 0.0 # Seconds left of quick steps.


func focus() -> Vector3:
	var at := player_at()
	var out := Vector2(at.x, at.z).length()
	var turn := rad_to_deg(atan2(at.x, at.z))
	if worn:
		if out > 28.0 and turn < 66.0:
			return to_global(B17Pit.on(minf(maxf(turn, 14.0) + 14.0, 70.0), 31.0, -17.0))
		return to_global(B17Pit.on(72.0, 10.0, -22.0))
	if out > 39.0:
		return to_global(Vector3(0, at.y, maxf(out - 8.0, 37.0)))
	return to_global(B17Pit.on(STAND.x, STAND.y, -17.6))


func capture() -> Dictionary:
	return {"worn": worn}


func restore(state: Dictionary) -> void:
	if state.get("worn", false) and not is_done():
		put_on(true)


func put_on(at_once := false) -> void:
	if worn or is_done():
		return
	worn = true
	_empty.visible = false
	_take.prompt = "Put the cloak down"
	_on = 1.0 if at_once else 0.0
	_facing = player().yaw
	_was = player().global_position
	B17Monks.of(self).parted = true
	if not at_once:
		sound("b17_cloak_on", _empty.position + Vector3.UP, 0.0)


func take_off() -> void:
	worn = false
	_empty.visible = true
	_take.prompt = "Put on the cloak"
	B17Monks.of(self).parted = false
	_free_steps()
	sound("b17_cloak_on", _empty.position + Vector3.UP, 0.0, 0.85)


func _build() -> void:
	remember()
	process_priority = 10 # After the player has placed the camera.
	var pit := B17Pit.of(self)
	var gold := pit.stone(Color("#5d6067"), 0.86, Vector2(0.8, 1.0))
	gold.set_shader_parameter(&"lead_within", true)
	gold.set_shader_parameter(&"rim", 0.6)
	var at: Array = pit.places.spots.cloak
	_empty = pivot(Vector3(at[0], -18.5, at[1]))
	_empty.rotation.y = deg_to_rad(STAND.x + 200.0)
	part(B17Pit.thing("cloak_empty"), Vector3(0, -0.02, 0), _empty).material_override = gold
	var bare := part(B17Pit.thing("cloak_stone"), _empty.position)
	bare.rotation.y = _empty.rotation.y
	bare.material_override = pit.stone(Color("#77787c"), 0.12, Vector2(0.8, 0.8))
	var solid := CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = 0.36
	post.height = 1.3
	solid.shape = post
	solid.position = _empty.position + Vector3.UP * 0.65
	add_child(solid)
	_take = handle("Put on the cloak", Vector3(1.3, 1.5, 1.3), _empty.position + Vector3.UP * 0.75, func(_player: Player) -> void:
		if worn:
			take_off()
		else:
			put_on())
	_hood = part(B17Pit.thing("hood"), Vector3.ZERO)
	_dress = part(B17Pit.thing("cloak_worn"), Vector3.ZERO)
	_fallen = part(B17Pit.thing("cloak_fallen"), B17Pit.on(73.0, 13.2, -23.22))
	var close := pit.stone(Color("#6a6d74"), 0.9, Vector2(0.7, 0.9))
	close.set_shader_parameter(&"lead_within", true)
	close.set_shader_parameter(&"grains", 2.6)
	for piece: MeshInstance3D in [_hood, _dress]:
		piece.material_override = close
		piece.top_level = true
		piece.visible = false
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fallen.material_override = gold
	_fallen.visible = false


func _show_done() -> void:
	worn = false
	_empty.visible = false
	_take.enabled = false
	_take.collision_layer = 0
	_fallen.visible = true
	B17Pit.of(self).open_well(1.0)
	var part_them := func() -> void: B17Monks.of(self).parted = true
	part_them.call_deferred()


func _exit_tree() -> void:
	var who := player()
	if who != null:
		_free_steps()
		who.rumble = 0.0


func _free_steps() -> void:
	player().pace = 1.0
	player().grip = Player.ACCELERATION


func _physics_process(delta: float) -> void:
	var who := player()
	var at := player_at()
	_catch(delta)
	if worn:
		var hurry := Input.is_action_pressed(&"sprint")
		who.pace = SLOW * (0.58 if hurry else 1.0)
		who.grip = 3.2
		var moved := Vector2(who.global_position.x - _was.x, who.global_position.z - _was.z).length()
		_was = who.global_position
		if moved < 0.5:
			var before := floori(_walked / 0.62)
			_walked += moved
			if floori(_walked / 0.62) > before:
				sound("b17_creak_%s" % ("a" if before % 2 else "b"), at + Vector3.UP * 0.8, -7.0, randf_range(0.9, 1.08))
		if Vector2(at.x, at.z).length() < FALLS_AT and at.y < -20.0:
			_let_fall()
	elif _light > 0.0:
		_light -= delta
		who.pace = lerpf(1.0, QUICK, clampf(_light / 5.0, 0.0, 1.0))
		if _light <= 0.0:
			_free_steps()


func _process(delta: float) -> void:
	if not worn:
		return
	var who := player()
	_on = move_toward(_on, 1.0, delta / 1.6)
	var weight := smoothstep(0.0, 1.0, _on)
	_hood.visible = who.station == null
	_dress.visible = who.station == null
	if who.station != null:
		return
	var step := _walked / 0.62 * PI
	var camera := who.camera
	camera.global_position.y -= SINKS * weight + 0.022 * absf(sin(step)) * weight
	camera.rotate_object_local(Vector3.RIGHT, -0.05 * weight)
	camera.rotate_object_local(Vector3.BACK, 0.014 * sin(step) * weight)
	_hood.global_transform = camera.global_transform
	_hood.global_position += camera.global_basis * Vector3(0, 0.25 * (1.0 - weight), 0.02)
	_facing = lerp_angle(_facing, who.yaw, 1.0 - exp(-4.0 * delta))
	_dress.global_transform = Transform3D(Basis(Vector3.UP, _facing) * Basis(Vector3.BACK, 0.02 * sin(step)), Vector3(camera.global_position.x, who.global_position.y, camera.global_position.z) + Basis(Vector3.UP, _facing) * Vector3(0, 0, 0.10))
	_dress.scale = Vector3(1, lerpf(0.4, 1.0, weight), 1)


func _let_fall() -> void:
	worn = false
	_hood.visible = false
	_dress.visible = false
	_take.enabled = false
	_take.collision_layer = 0
	var who := player()
	var from := player_at()
	var rest := _fallen.position
	var back := Vector3(from.x, 0, from.z).normalized()
	rest = Vector3(from.x, rest.y, from.z) + back * 0.55
	_fallen.position = rest + Vector3.UP * 1.1
	_fallen.rotation.y = who.yaw
	_fallen.scale = Vector3(0.7, 2.2, 0.7)
	_fallen.visible = true
	var falls := create_tween().set_parallel()
	falls.tween_property(_fallen, "position", rest, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	falls.tween_property(_fallen, "scale", Vector3.ONE, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	falls.chain().tween_callback(func() -> void:
		sound("b17_crash", rest, 5.0)
		who.rumble = 0.05
		_burst(rest)
		B17Monks.of(self).startle())
	falls.chain().tween_property(who, "rumble", 0.0, 1.6)
	var glow := create_tween()
	glow.tween_interval(0.4)
	glow.tween_method(B17Pit.of(self).open_well, 0.12, 1.0, 3.5)
	finish()
	_light = QUICK_FOR
	who.grip = Player.ACCELERATION
	who.pace = QUICK


## Leaf that flies off it.
func _burst(at: Vector3) -> void:
	var dust := CPUParticles3D.new()
	var speck := QuadMesh.new()
	speck.size = Vector2(0.035, 0.05)
	var leaf := StandardMaterial3D.new()
	leaf.albedo_color = Color("#c8923c")
	leaf.metallic = 0.4
	leaf.roughness = 0.4
	leaf.emission_enabled = true
	leaf.emission = Color("#8a5a1c")
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	speck.material = leaf
	dust.mesh = speck
	dust.position = at + Vector3.UP * 0.2
	dust.one_shot = true
	dust.explosiveness = 0.95
	dust.amount = 130
	dust.lifetime = 3.2
	dust.direction = Vector3.UP
	dust.spread = 75.0
	dust.initial_velocity_min = 0.8
	dust.initial_velocity_max = 3.4
	dust.gravity = Vector3(0, -2.2, 0)
	dust.damping_min = 0.6
	dust.damping_max = 1.6
	dust.angle_max = 360.0
	dust.angular_velocity_max = 400.0
	add_child(dust)
	dust.emitting = true
	dust.finished.connect(dust.queue_free)


## Whoever falls into a ditch is put back where they last stood.
func _catch(delta: float) -> void:
	var who := player()
	var at := player_at()
	var out := Vector2(at.x, at.z).length()
	var low := at.y < -40.0 or (out < 9.5 and at.y < -25.0)
	for ditch: Vector3 in DEEP:
		if out > ditch.x and out < ditch.y and at.y < ditch.z + 2.2:
			low = true
	if low:
		_down += delta
		if (_down > 1.4 or at.y < -40.0) and not Finale.of(self).crossing and not who.frozen:
			_down = -10.0
			_put_back()
	else:
		_down = 0.0
		if who.is_on_floor() and at.y > -24.0:
			var over := false
			for ditch: Vector3 in DEEP:
				over = over or (out > ditch.x - 0.7 and out < ditch.y + 0.7)
			if not over:
				_safe = at


func _put_back() -> void:
	var who := player()
	var finale := Finale.of(self)
	who.frozen = true
	await finale.veil(1.0, Color.BLACK, 0.35)
	if not is_inside_tree():
		return
	var to := _safe if _safe != Vector3.INF else B17Pit.on(-20.6, 100.2, 14.1)
	who.place(to_global(to + Vector3.UP * 0.1))
	who.frozen = false
	_down = 0.0
	await finale.veil(0.0, Color.BLACK, 0.5)
