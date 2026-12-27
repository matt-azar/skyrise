class_name Hands
extends Node3D
## What the player carries: one thing at a time, in front of the camera.
##
## F uses it, R brings it close to be turned and looked at, and Q puts it down.
## Holding Q throws it, harder the longer it is held. A thing put down falls, can be
## picked up again, and stays until the player leaves the floor.

const USE := &"use_held"
const EXAMINE := &"examine"
const TAP := 0.2 ## Q let go sooner than this only puts the thing down.
const FULL := 0.9 ## Seconds until a throw is as hard as it gets.
const SOFTEST := 3.5 ## Meters a second.
const HARDEST := 12.0
const TURN := 0.008 ## Radians for each dot of the mouse.
const EXAMINE_SECONDS := 0.25
const THROWN := "hands:thrown" ## Facts that end the reminders of these two keys.
const EXAMINED := "hands:examined"

var item: Held

var _player: Player
var _sway := Vector3.ZERO
var _last := Basis.IDENTITY
var _drawn := -1.0 # Seconds Q has been held, or -1.
var _near := 0.0 # From 0, carried, to 1, held up to the eyes.
var _turned := Basis.IDENTITY
var _rest := Basis.IDENTITY # How the item was turned before it was held up.


static func of(player: Player) -> Hands:
	var found := player.camera.get_node_or_null(^"Hands") as Hands
	if found == null:
		found = Hands.new()
		found.name = "Hands"
		found._player = player
		player.camera.add_child(found)
	return found


## What the player near a node is carrying, or null.
static func carried(from: Node) -> Held:
	var player := from.get_tree().get_first_node_in_group(&"player") as Player
	return of(player).item if player != null else null


## True if they carry something whose id is `id`, or starts with it and a colon.
static func has(from: Node, id: String) -> bool:
	var held := carried(from)
	return held != null and (held.id == id or String(held.id).begins_with(id + ":"))


func _init() -> void:
	if not InputMap.has_action(USE):
		_bind(USE, KEY_F, JOY_BUTTON_Y)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event(USE, click)
	if not InputMap.has_action(EXAMINE):
		_bind(EXAMINE, KEY_R, JOY_BUTTON_DPAD_UP)


static func _bind(action: StringName, code: Key, button: JoyButton) -> void:
	InputMap.add_action(action, 0.2)
	var key := InputEventKey.new()
	key.physical_keycode = code
	InputMap.action_add_event(action, key)
	var pad := InputEventJoypadButton.new()
	pad.button_index = button
	InputMap.action_add_event(action, pad)


## Takes something, putting down whatever was carried before.
func take(new_item: Held) -> void:
	if item != null:
		put_down()
	item = new_item
	if item.get_parent() != null:
		item.get_parent().remove_child(item)
	add_child(item)
	item.transform = item.pose
	_drawn = -1.0
	_near = 0.0
	_player.turning = false
	Blocks.light_from_probes(item)
	describe()


## Hands the item over to whoever asked. It leaves the player's hands.
func give() -> Held:
	var given := item
	if given != null and _near > 0.0:
		given.basis = _rest
	item = null
	_drawn = -1.0
	_near = 0.0
	_player.turning = false
	if given != null:
		remove_child(given)
	describe()
	return given


func discard() -> void:
	var gone := give()
	if gone != null:
		gone.queue_free()


## Sets the item down on the table or shelf the player looks at, or drops it.
func put_down() -> Dropped:
	var floors := get_tree().get_first_node_in_group(FloorManager.GROUP) as FloorManager
	if item == null or floors == null or floors.floor_root == null:
		return null
	var ahead := -global_basis.z
	var query := PhysicsRayQueryParameters3D.create(
			global_position, global_position + ahead * Player.REACH, 1 | Dropped.LAYER, [_player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var dropped := Dropped.new(give())
	floors.floor_root.add_child(dropped)
	var start := global_position + ahead * 0.45 - Vector3.UP * 0.15
	if not hit.is_empty() and (hit.normal as Vector3).y > 0.8:
		start = hit.position + Vector3.UP * 0.005
	else:
		if not hit.is_empty(): # Not through a wall.
			start = global_position.lerp(hit.position, 0.5)
		dropped.linear_velocity = ahead * 0.8 + _player.velocity
	dropped.global_transform = Transform3D(Basis(Vector3.UP, _player.yaw), start)
	return dropped


## Throws the item where the player looks. `strength` runs from 0 to 1. Null if it flies in a way of its own.
func throw(strength: float) -> Dropped:
	if _flies_itself():
		item.on_use.call(_player)
		return null
	var dropped := put_down()
	if dropped == null:
		return null
	var ahead := -global_basis.z
	var start := global_position + ahead * 0.45
	var query := PhysicsRayQueryParameters3D.create(global_position, start, 1, [_player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty(): # Not through a wall.
		start = global_position.lerp(hit.position, 0.5)
	var speed := lerpf(SOFTEST, HARDEST, clampf(strength, 0.0, 1.0)) * clampf(1.1 - dropped.mass * 0.08, 0.35, 1.0)
	dropped.global_position = start
	dropped.linear_velocity = ahead * speed + Vector3.UP * speed * 0.12 + _player.velocity * 0.5
	dropped.angular_velocity = global_basis * Vector3(-randf_range(2, 6), randf_range(-1.5, 1.5), 0)
	dropped.fly()
	Sounds.play(self, "throw", Vector3(0.2, -0.1, -0.3), lerpf(-26.0, -14.0, strength), randf_range(0.9, 1.1))
	_learned(THROWN)
	return dropped


## False once the floor whose script throws the item is gone. Then it is thrown like anything else.
func _flies_itself() -> bool:
	if item == null or not item.own_throw or not item.on_use.is_valid():
		return false
	var thrower := item.on_use.get_object() as Node
	return thrower == null or thrower.is_inside_tree()


func _learned(what: String) -> void:
	if not Facts.has(what):
		Facts.put(what)
		describe()


## True while the item is held up to the eyes.
func is_examining() -> bool:
	return _near > 0.0


## Updates the reminder in the corner. Call after changing an item's words.
func describe() -> void:
	if not is_inside_tree():
		return
	if item == null or _player.station != null: # Its keys do nothing at a station.
		Captions.carry(self, "")
		return
	var words := item.title
	if not item.verb.is_empty():
		words += "     [F]  " + item.verb
	if not Facts.has(EXAMINED):
		words += "     [R]  Hold to look closely"
	words += "     [Q]  Put down"
	if not Facts.has(THROWN) and not _flies_itself():
		words += ", hold to throw"
	Captions.carry(self, words)


func _unhandled_input(event: InputEvent) -> void:
	if item == null or _player.station != null or _player.frozen:
		return
	if _player.turning and event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		_turn(motion.screen_relative * TURN * Settings.mouse_sensitivity)
	elif event.is_action_pressed(USE) and item.on_use.is_valid():
		item.on_use.call(_player)
	elif event.is_action_pressed(&"extra"):
		_drawn = 0.0
	elif event.is_action_released(&"extra") and _drawn >= 0.0:
		if _drawn < TAP:
			put_down()
		else:
			throw(_strength())


func _strength() -> float:
	return clampf((_drawn - TAP) / (FULL - TAP), 0.0, 1.0)


## Turns the item about the player's own axes.
func _turn(amount: Vector2) -> void:
	_turned = (Basis(Vector3.UP, amount.x) * Basis(Vector3.RIGHT, amount.y) * _turned).orthonormalized()


func _process(delta: float) -> void:
	if item == null:
		return
	if visible != (_player.station == null):
		visible = not visible
		describe()
	var free := _player.station == null and not _player.frozen
	_drawn = -1.0 if not free else _drawn + delta if _drawn >= 0.0 else -1.0
	# Lag a little behind quick turns, as hands do.
	var turned := (_last.inverse() * global_basis).get_euler()
	_last = global_basis
	_sway = _sway.lerp(Vector3(turned.y, -turned.x, 0) * 0.4, 1.0 - exp(-10.0 * delta))
	var at := item.pose.origin + _sway.limit_length(0.05)
	if _drawn > TAP:
		at += Vector3(0.05, 0.03, 0.14) * smoothstep(0.0, 1.0, _strength())
	_examine(delta, free and Input.is_action_pressed(EXAMINE), at)


func _examine(delta: float, wanted: bool, at: Vector3) -> void:
	if wanted and _near == 0.0:
		_rest = item.basis
		_turned = Basis.IDENTITY
	_player.turning = wanted
	if wanted:
		var stick := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
		_turn(stick * 3.0 * delta)
		_learned(EXAMINED)
	elif _near == 0.0:
		item.position = at
		return
	_near = move_toward(_near, 1.0 if wanted else 0.0, delta / EXAMINE_SECONDS)
	if _near == 0.0:
		item.transform = Transform3D(_rest, at)
		return
	# Its middle stays in front of the eyes, just far enough to see all of it.
	var away := clampf(item.size.length() * 1.15 + 0.06, 0.2, 0.85)
	var held_up := _turned * _rest
	var middle := held_up * (Vector3.UP * item.size.y / 2.0)
	var close := Transform3D(held_up, Vector3(0, 0, -away) - middle)
	item.transform = Transform3D(_rest, at).interpolate_with(close, smoothstep(0.0, 1.0, _near))


## The player walks into what lies on the ground. A ball rolls off, and other light
## things are only knocked aside at a run.
func _physics_process(_delta: float) -> void:
	var way := Vector3(_player.velocity.x, 0, _player.velocity.z)
	if way.length() < 0.6 or _player.seat != null or _player.swimming:
		return
	for node: Node in get_tree().get_nodes_in_group(Dropped.GROUP):
		var lying := node as Dropped
		var to := lying.global_position - _player.global_position
		if absf(to.y) > 0.3 or Vector2(to.x, to.z).length() > Player.RADIUS + 0.12 or way.dot(to) < 0.0:
			continue
		if lying.linear_velocity.length() < way.length() and not lying.freeze \
				and (lying.rolls or (way.length() > Player.WALK_SPEED * 1.2 and lying.mass < 2.0)):
			var push := way.lerp(Vector3(to.x, 0, to.z).normalized() * way.length(), 0.4)
			lying.sleeping = false
			lying.linear_velocity = push * (1.35 if lying.rolls else 0.8) + Vector3.UP * way.length() * 0.15


## A thing lying where the player put it, or flying where they threw it.
class Dropped extends RigidBody3D:
	const LAYER := 1 << 4 ## Loose things only meet each other here, so they can be stacked.
	const GROUP := &"loose_things"
	const QUIET := 0.7 ## A landing slower than this makes no sound.
	const BREAKS := 5.0 ## Meters a second that break a glass.
	const KNOCKS := 2.0 ## The slowest throw that rings a bell or works a switch.

	var item: Held
	var rolls := false

	var _speed := 0.0
	var _from := Vector3.ZERO
	var _flying := false
	var _quiet_for := 0.0

	func _init(new_item: Held) -> void:
		item = new_item
		name = "Dropped"
		mass = item.mass
		collision_layer = LAYER # Never in the way of walking.
		collision_mask = 1 | LAYER
		continuous_cd = true
		linear_damp = 0.4
		angular_damp = 2.0
		rolls = Stuff.is_round(item)
		var surface := PhysicsMaterial.new()
		surface.bounce = Stuff.of(item).bounce
		physics_material_override = surface
		contact_monitor = true
		max_contacts_reported = 2
		body_entered.connect(_on_body_entered)
		sleeping_state_changed.connect(func() -> void: set_physics_process(not sleeping))
		add_to_group(GROUP)
		item.transform = Transform3D.IDENTITY
		add_child(item)
		if rolls:
			angular_damp = 0.8
			var ball := SphereShape3D.new()
			ball.radius = maxf(item.size.y / 2.0, 0.008)
			var shape := CollisionShape3D.new()
			shape.name = "Shape"
			shape.shape = ball
			shape.position.y = ball.radius
			add_child(shape)
		else:
			Blocks.add_shape(self, "Shape", item.size, Vector3.UP * item.size.y / 2.0)
		var handle := Interactable.new()
		handle.prompt = "Pick up " + item.title.to_lower()
		add_child(handle)
		Blocks.add_shape(handle, "Shape", item.size.max(Vector3.ONE * 0.1), Vector3.UP * item.size.y / 2.0)
		handle.used.connect(func(player: Player) -> void:
			Hands.of(player).take(item)
			queue_free())

	## Thrown, it works bells and switches in its way, and may break where it lands.
	func fly() -> void:
		_flying = true
		_from = global_position
		_speed = linear_velocity.length()
		set_physics_process(true)

	func _physics_process(delta: float) -> void:
		_quiet_for = maxf(_quiet_for - delta, 0.0)
		if _flying:
			if linear_velocity.length() < KNOCKS and _speed < KNOCKS:
				_flying = false
			else:
				_knock()
		_from = global_position
		_speed = linear_velocity.length()

	func _knock() -> void:
		var to := global_position + linear_velocity * get_physics_process_delta_time()
		if to.is_equal_approx(_from):
			return
		var query := PhysicsRayQueryParameters3D.create(_from, to, 1 | Interactable.LAYER)
		query.collide_with_areas = true
		for node: Node in find_children("*", "Interactable", true, false):
			query.exclude += [(node as Interactable).get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		var struck := hit.get("collider") as Interactable
		if struck != null and struck.is_knocked():
			_flying = false
			struck.use(get_tree().get_first_node_in_group(&"player") as Player)

	func _on_body_entered(_body: Node) -> void:
		if _flying and _speed > BREAKS and Stuff.breaks(item) and not _in_finale():
			_break.call_deferred()
		elif _speed > QUIET and _quiet_for == 0.0:
			_quiet_for = 0.09
			var loud := clampf(inverse_lerp(QUIET, 7.0, _speed), 0.0, 1.0)
			# Small things sound higher.
			var pitch := clampf(1.25 - item.size.length() * 0.7, 0.7, 1.2) * randf_range(0.94, 1.06)
			Sounds.play(self, Stuff.of(item).sound, Vector3.ZERO, lerpf(-24.0, -5.0, sqrt(loud)), pitch)

	## A level there can wait for a thing that nobody can fetch again.
	func _in_finale() -> bool:
		var floors := FloorManager.containing(self)
		return floors != null and Building.finale().any(func(stop: Dictionary) -> bool: return int(stop.level) == floors.level)

	func _break() -> void:
		if is_queued_for_deletion() or item.get_parent() != self:
			return
		var shards := CPUParticles3D.new()
		var shard := PrismMesh.new()
		shard.size = Vector3(0.022, 0.03, 0.003)
		shard.material = Blocks.material("#dfe9ea r0.1 a0.75")
		shards.mesh = shard
		shards.amount = 26
		shards.lifetime = 1.4
		shards.one_shot = true
		shards.explosiveness = 1.0
		shards.direction = Vector3.UP
		shards.spread = 80.0
		shards.initial_velocity_min = 0.6
		shards.initial_velocity_max = 2.4
		shards.angular_velocity_min = -500.0
		shards.angular_velocity_max = 500.0
		shards.angle_max = 360.0
		shards.scale_amount_min = 0.4
		shards.gravity = Vector3.DOWN * 9.8
		shards.finished.connect(shards.queue_free)
		get_parent().add_child(shards)
		shards.global_position = global_position + Vector3.UP * item.size.y / 2.0
		shards.emitting = true
		Sounds.play(shards, "land_break", Vector3.ZERO, -4.0, randf_range(0.92, 1.1))
		queue_free()
