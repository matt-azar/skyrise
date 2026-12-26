class_name DinerHopRoll
extends Node3D
## Rolling along on skates or a bicycle: momentum, long curves and coasting.
##
## The player still walks by the player's own rules. Just before each of their steps
## this sets the speed they start from, so that their step ends at the speed wanted
## here. So walls, doors and floors work as ever, and nobody can roll through or get
## stuck in anything. It ends by itself at the elevator, in a seat or at a station.

signal ended

const GROUP := &"diner_hop_roll"
const KEY := &"diner_hop_off"
const STOPPED := 0.07
## What each kind can do, in meters and seconds. `drift` is how fast sliding
## sideways turns into rolling ahead.
const KINDS: Dictionary[String, Dictionary] = {
	"skates": {"top": 4.6, "sprint": 6.2, "push": 3.6, "brake": 6.0, "drift": 2.6, "side": 2.4, "tall": 0.06, "lean": 0.022, "word": "Take off the skates"},
	"bicycle": {"top": 5.2, "sprint": 7.0, "push": 2.9, "brake": 7.0, "drift": 5.5, "side": 0.0, "tall": 0.05, "lean": 0.03, "word": "Get off"},
}
const FIRM := 5.0 # Turning harder than this, in m/s², makes dishes slide.
const DISH_SECONDS := 1.6 # How long at twice that before one goes.

var kind := "skates"
var player: Player
## 0 when the dishes sit still, 1 when one falls.
var slip := 0.0
## Meters rolled since it began.
var rolled := 0.0

var _wanted := Vector3.ZERO
var _lean := 0.0
var _stride := 0.0
var _pushing := 0.0
var _pull := Vector2.ZERO # Smoothed: how hard the dishes are pulled, right and back.
var _warned := false
var _rest := 0.0 # Until another dish may fall.
var _feet: Node3D
var _boots: Array[Node3D] = []
var _hum: AudioStreamPlayer
var _rough: AudioStreamPlayer


static func current(node: Node) -> DinerHopRoll:
	return node.get_tree().get_first_node_in_group(GROUP) as DinerHopRoll if node.is_inside_tree() else null


## Starts the player rolling. `holder` is the prop it belongs to, which outlives it.
static func begin(new_kind: String, by: Player, holder: Node3D, feet: Node3D = null) -> DinerHopRoll:
	var before := by.get_tree().get_first_node_in_group(GROUP) as DinerHopRoll
	if before != null:
		before.end()
	var made := DinerHopRoll.new()
	made.kind = new_kind
	made.player = by
	made._feet = feet
	holder.add_child(made)
	return made


func _init() -> void:
	top_level = true
	process_physics_priority = -10 # Before the player's step
	process_priority = 10 # After the player's camera
	if not InputMap.has_action(KEY):
		InputMap.add_action(KEY, 0.2)
		var key := InputEventKey.new()
		key.physical_keycode = KEY_R
		InputMap.action_add_event(KEY, key)
		var pad := InputEventJoypadButton.new()
		pad.button_index = JOY_BUTTON_DPAD_DOWN
		InputMap.action_add_event(KEY, pad)


func _ready() -> void:
	add_to_group(GROUP)
	_wanted = Vector3(player.velocity.x, 0, player.velocity.z)
	Sounds.set_up()
	_hum = _loop("loop_diner_hop_roll")
	_rough = _loop("loop_diner_hop_gravel")
	if _feet != null:
		add_child(_feet)
		_feet.top_level = true
		for boot: Node in _feet.get_children():
			_boots.append(boot as Node3D)
	player.hint_changed.emit("[R]  " + String(KINDS[kind].word))


func _loop(id: String) -> AudioStreamPlayer:
	var speaker := AudioStreamPlayer.new()
	speaker.stream = Sounds.stream(id)
	speaker.bus = Sounds.ROOM_BUS
	speaker.volume_linear = 0.0
	add_child(speaker)
	speaker.play()
	return speaker


## Stops rolling. The player walks on.
func end() -> void:
	if is_queued_for_deletion():
		return
	remove_from_group(GROUP)
	if is_instance_valid(player):
		player.hint_changed.emit("")
	DinerHop.add(self, "rolled", roundi(rolled))
	queue_free()
	ended.emit()


func speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(KEY) and player.station == null:
		end()
		get_viewport().set_input_as_handled()


## True inside the foot of the sign tower, where the elevator is.
static func _at_elevator(at: Vector3) -> bool:
	return absf(at.x) < 1.4 and at.z < 1.25 and at.z > -2.0


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or player.station != null or player.seat != null or player.swimming \
			or _at_elevator(player.global_position):
		end()
		return
	var was := Vector3(player.velocity.x, 0, player.velocity.z)
	var hit := _wanted.length() - was.length()
	if hit > 1.6: # Something was in the way.
		Sounds.play(player, "diner_hop_bump", Vector3.UP * 0.4, remap(clampf(hit, 1.6, 6.0), 1.6, 6.0, -18.0, -8.0))
		slip += hit * 0.06
	var input := Vector2.ZERO if player.frozen else Input.get_vector(&"left", &"right", &"forward", &"back")
	_wanted = _roll(was, input, delta)
	rolled += _wanted.length() * delta
	_sway(was, delta)
	_lead(input, delta)


## The speed after this step.
func _roll(from: Vector3, input: Vector2, delta: float) -> Vector3:
	var can: Dictionary = KINDS[kind]
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, player.yaw)
	var right := Vector3.RIGHT.rotated(Vector3.UP, player.yaw)
	var forth := from.dot(ahead)
	var side := from.dot(right)
	var pace := from.length()
	var rough := is_rough()
	# Wheels don't go sideways: what slips that way mostly rolls on ahead.
	side *= exp(-float(can.drift) * (1.0 if input.y < 0.0 else 0.55) * delta)
	forth = lerpf(forth, sqrt(maxf(pace * pace - side * side, 0.0)) * signf(forth), 0.85)
	_pushing = move_toward(_pushing, 1.0 if input.y < 0.0 else 0.0, delta * 3.0)
	if input.y < 0.0:
		var top := float(can.sprint if Input.is_action_pressed(&"sprint") else can.top) * (0.72 if rough else 1.0) * -input.y
		if forth < top:
			forth = minf(forth + float(can.push) * delta * clampf(1.35 - forth / top, 0.3, 1.35), top)
	elif input.y > 0.0:
		if forth > 0.15:
			forth = move_toward(forth, 0.0, float(can.brake) * input.y * delta)
		else:
			forth = move_toward(forth, -1.2, 2.2 * delta)
	if input.x != 0.0 and absf(side) < 1.5:
		side += input.x * float(can.side) * delta
	var now := ahead * forth + right * side
	var drag := (0.95 if rough else 0.3) + 0.06 * now.length()
	if input.y < 0.0:
		drag *= 0.3
	now = now.move_toward(Vector3.ZERO, drag * delta)
	return Vector3.ZERO if input == Vector2.ZERO and now.length() < STOPPED else now


## Gravel, as opposed to asphalt and tiles.
func is_rough() -> bool:
	if Diner.of(self) == null:
		return false
	var at := player.global_position
	return DinerHop.LOT.has_point(Vector2(at.x, at.z)) and not Rect2(-15.5, 11.4, 8, 3.6).has_point(Vector2(at.x, at.z))


## Sets the speed that the player's own step turns into `_wanted`.
func _lead(input: Vector2, delta: float) -> void:
	var walk := Player.WALK_SPEED
	if move_toward(player._crouch, 1.0 if Input.is_action_pressed(&"crouch") else 0.0, delta * 5.0) > 0.5:
		walk = Player.CROUCH_SPEED
	elif Input.is_action_pressed(&"sprint"):
		walk = Player.SPRINT_SPEED
	var pull := 1.0 - exp(-Player.ACCELERATION * delta)
	var stepping := Vector3(input.x, 0, input.y).rotated(Vector3.UP, player.yaw) * walk
	var start := (_wanted - stepping * pull) / (1.0 - pull)
	player.velocity = Vector3(start.x, player.velocity.y, start.z)
	player._bob = 0.0 # No footsteps.


## How hard the turn pulls at a tray.
func _sway(was: Vector3, delta: float) -> void:
	var pull := (_wanted - was).rotated(Vector3.UP, -player.yaw) / delta
	_pull = _pull.lerp(Vector2(pull.x, pull.z).limit_length(16.0), 1.0 - exp(-6.0 * delta))
	_rest = maxf(_rest - delta, 0.0)
	var tray := Hands.of(player).item as DinerTray
	if tray == null or tray.dishes().is_empty():
		slip = 0.0
		_warned = false
		return
	var extra := _pull.length() - FIRM
	slip = clampf(slip + (extra / FIRM / DISH_SECONDS if extra > 0.0 else -0.7) * delta, 0.0, 1.2)
	if slip > 0.4 and not _warned:
		_warned = true
		Sounds.play(player, "diner_hop_rattle", Vector3(0, 1.3, 0), -8.0)
		player.hint_changed.emit("Slow down. The dishes are sliding.")
	elif slip < 0.1:
		_warned = false
	if slip >= 1.0 and _rest <= 0.0:
		_drop(tray)


func _drop(tray: DinerTray) -> void:
	slip = 0.0
	_warned = false
	_rest = 4.0
	var dish := DinerDish.new(tray.take_last())
	dish.data["quality"] = float(dish.data.get("quality", 1.0)) * 0.6
	Hands.of(player).describe()
	DinerHop.add(self, "dropped")
	var falling := Hands.Dropped.new(dish)
	FloorManager.containing(self).floor_root.add_child(falling)
	var side := signf(_pull.x) if _pull.x != 0.0 else 1.0
	falling.global_transform = Transform3D(Basis(Vector3.UP, player.yaw), player.camera.global_transform * Vector3(-side * 0.35, -0.3, -0.5))
	falling.linear_velocity = player.velocity * 0.6
	Sounds.play(player, "diner_hop_drop", Vector3(0, 0.3, 0), -6.0)
	Captions.say(player, "A dish slid off.", 3.0)


func _process(delta: float) -> void:
	if not is_instance_valid(player) or is_queued_for_deletion():
		return
	var pace := speed()
	var rough := is_rough()
	var loud := clampf(pace / 5.0, 0.0, 1.0)
	_hum.volume_linear = lerpf(_hum.volume_linear, 0.0 if rough else loud * 0.32, 1.0 - exp(-10.0 * delta))
	_rough.volume_linear = lerpf(_rough.volume_linear, loud * 0.4 if rough else 0.0, 1.0 - exp(-10.0 * delta))
	_hum.pitch_scale = 0.75 + loud * 0.6
	_rough.pitch_scale = 0.8 + loud * 0.4
	var before := _stride
	_stride += delta * (1.05 if kind == "skates" else 0.0) * _pushing
	if floori(_stride * 2.0) > floori(before * 2.0) and pace > 0.5:
		Sounds.play(player, "diner_hop_push", Vector3.ZERO, -17.0, randf_range(0.92, 1.08))
	var can: Dictionary = KINDS[kind]
	_lean = lerpf(_lean, clampf(-_pull.x * 0.011, -0.075, 0.075), 1.0 - exp(-5.0 * delta))
	var swing := sin(_stride * TAU) * _pushing * clampf(pace / 3.0, 0.0, 1.0) if Settings.head_bob else 0.0
	var camera := player.camera
	camera.global_position += Vector3.UP * float(can.tall) + camera.global_basis.x * swing * 0.035
	camera.global_basis = camera.global_basis * Basis(Vector3.BACK, _lean + swing * 0.012)
	var tray := Hands.of(player).item as DinerTray
	if tray != null:
		var shake := sin(Time.get_ticks_msec() * 0.05) * 0.012 * slip
		tray.basis = tray.pose.basis * Basis.from_euler(Vector3(clampf(_pull.y * 0.006, -0.08, 0.08), 0, clampf(-_pull.x * 0.014, -0.16, 0.16) + shake))
		tray.slide(Vector2(-signf(_pull.x) * slip * 0.05, 0))
	_move_feet(swing)


func _move_feet(swing: float) -> void:
	if _feet == null:
		return
	var body := Transform3D(Basis(Vector3.UP, player.yaw), player.camera.global_position)
	body.origin.y = player.global_position.y
	if kind == "bicycle":
		body.basis = body.basis * Basis(Vector3.BACK, _lean * 1.6)
	_feet.global_transform = body
	if kind != "skates":
		return
	for i: int in _boots.size():
		var side := -1.0 if i == 0 else 1.0
		var out := maxf(swing * side, 0.0)
		_boots[i].position = Vector3(side * (0.11 + out * 0.09), out * 0.03, 0.02 + out * 0.2)
		_boots[i].rotation = Vector3(0, -side * (0.08 + out * 0.4), 0)


func _exit_tree() -> void:
	if is_instance_valid(player) and player.is_inside_tree():
		var tray := Hands.of(player).item as DinerTray
		if tray != null:
			tray.transform = tray.pose
			tray.slide(Vector2.ZERO)
