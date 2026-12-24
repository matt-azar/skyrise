class_name LabPhysicsCell
extends Prop
## The test cell's cradle with Sample 9, and eight things that weigh different amounts.
##
## At its own setting each thing hangs in the air. A little past that it falls east,
## and further on it falls up. It is run from the desk at the window
## (LabPhysicsCellDesk). The things are real bodies on a physics layer of their own,
## inside invisible walls, so they never meet the player.

signal found_one(id: String)
signal changed ## The power is being turned, or things have been put back.

const GROUP := &"lab_physics_cell"
const LAYER := 1 << 19
const NEAR := 1.6 # How close to its setting a thing hangs still.
const EAST := 9.5 # So far past its setting, down is east, and beyond that it is up.
const HOLD := 1.0 # Seconds to hang still before it counts.
const SAMPLE := Vector3(0, 1.36, 0)
const VIOLET := Color("9468ff")
const PAD := 0.06
## The space things may move in, from the prop: west, north, east, south, and the ceiling.
const SPACE := Rect2(-2.3, -2.7, 4.42, 5.4)
const TOP := 3.42
## id: name, kilograms, setting, size, place (degrees from south, going east), and what it is like by hand.
const THINGS: Dictionary[String, Array] = {
	"feather": ["Feather", 0.001, 14.0, Vector3(0.05, 0.02, 0.2), 20.0, "A feather. It weighs a gram, with the dust."],
	"ball": ["Ping-Pong ball", 0.0027, 20.0, Vector3(0.05, 0.05, 0.05), -20.0, "A Ping-Pong ball. Somebody has written BALL on it."],
	"apple": ["Apple", 0.15, 44.5, Vector3(0.09, 0.09, 0.09), 58.0, "An apple. It was traditional."],
	"hammer": ["Hammer", 0.6, 52.9, Vector3(0.32, 0.05, 0.13), -58.0, "A hammer, for comparison."],
	"mug": ["Dr. Vail's mug", 0.35, 71.0, Vector3(0.1, 0.1, 0.1), 94.0, "A white mug. It feels like a mug."],
	"brick": ["Brick", 2.3, 61.0, Vector3(0.2, 0.065, 0.095), -94.0, "A brick. Five pounds and an ounce."],
	"chair": ["Chair", 5.0, 65.8, Vector3(0.4, 0.82, 0.42), 136.0, "A chair, eleven pounds. Not for sitting in, today."],
	"anvil": ["Anvil", 30.0, 76.7, Vector3(0.44, 0.24, 0.16), -136.0, "The anvil does not move. It is very good at that."],
}

## What the desk asks for, and what the field has reached, both 0 to 100.
var setting := 0.0
var power := 0.0
var found: Array[String] = []

var _bodies: Dictionary[String, RigidBody3D] = {}
var _homes: Dictionary[String, Transform3D] = {}
var _handles: Dictionary[String, Interactable] = {}
var _still: Dictionary[String, float] = {}
var _spin: Dictionary[String, Vector3] = {}
var _rings: Array[Node3D] = []
var _stone: Node3D
var _glow := StandardMaterial3D.new()
var _light: OmniLight3D
var _hum: AudioStreamPlayer3D
var _voice: Voice
var _said: Array[String] = []
var _told := 0.0
var _alone := 0.0
var _clock := 0.0
var _homing := false
var _moves: Array[Tween] = []
var _is_loose := false # The things are free to move.
var _thud_after := 0.0
var _is_out := false # Something is away from its mark.
var _noticed := false
var _is_posed := false


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	for i: int in 3:
		var ring := pivot(SAMPLE, self if i == 0 else _rings[i - 1])
		if i > 0:
			ring.position = Vector3.ZERO
		LabPhysicsKit.piece(ring, "lab_physics_ring_%d" % (i + 1), Vector3.ZERO)
		_rings.append(ring)
	_stone = pivot(SAMPLE)
	_glow.albedo_color = Color("6e6a80")
	_glow.metallic = 0.6
	_glow.roughness = 0.25
	_glow.emission_enabled = true
	_glow.emission = VIOLET
	var stone := part(_shard(), Vector3.ZERO, _stone)
	stone.material_override = _glow
	_light = lamp(SAMPLE + Vector3(0, 0.25, 0.45), VIOLET, 0.0, 5.5)
	_wall_in()
	for id: String in THINGS:
		_put_down(id)
		var name_at := place_of(id) * 1.0
		var tag := LabPhysicsKit.label(self, String(THINGS[id][0]).trim_prefix("Dr. Vail's ").to_upper(), 0.05, Vector3(name_at.x, PAD + 0.003, name_at.z + 0.235))
		tag.rotation.x = -PI / 2.0
	_hum = loop("loop_lab_physics_field", SAMPLE, -60.0, 18.0)
	_voice = Voice.add_to(self, Vector3(0, 2.4, 3.2))
	_voice.earshot = 14.0
	_shine()
	set_physics_process(false)
	add_to_group(LabPhysicsGeiger.HOT)


## A sliver of something, smooth on every side but one.
func _shard() -> ArrayMesh:
	return Shapes.lathe(PackedVector2Array([Vector2(0, -0.12), Vector2(0.017, -0.094), Vector2(0.037, -0.042), Vector2(0.048, 0.014), Vector2(0.04, 0.064), Vector2(0.017, 0.1), Vector2(0, 0.116)]), null, 9, Vector2(1.0, 0.55))


func _wall_in() -> void:
	var walls := StaticBody3D.new()
	walls.collision_layer = LAYER
	walls.collision_mask = 0
	add_child(walls)
	var middle := Vector3(SPACE.get_center().x, TOP / 2.0, SPACE.get_center().y)
	var size := Vector3(SPACE.size.x, TOP, SPACE.size.y)
	for axis: int in 3:
		for side: float in [-1.0, 1.0]:
			var thick := size + Vector3.ONE
			thick[axis] = 0.5
			var at := middle
			at[axis] += side * (size[axis] / 2.0 + 0.25)
			Blocks.add_shape(walls, "Wall", thick, at)
	Blocks.add_shape(walls, "Cradle", Vector3(0.9, 1.0, 0.9), Vector3(0, 0.5, 0))
	Blocks.add_shape(walls, "Rings", Vector3(0.62, 0.62, 0.62), SAMPLE)


static func place_of(id: String) -> Vector3:
	var a := deg_to_rad(float(THINGS[id][4]))
	return Vector3(sin(a) * 1.55, PAD, cos(a) * 1.55)


func _put_down(id: String) -> void:
	var about := THINGS[id]
	var size: Vector3 = about[3]
	var body := RigidBody3D.new()
	body.name = id.capitalize()
	body.mass = 1.0 + 0.8 * maxf(log(float(about[1]) * 1000.0) / log(10.0), 0.0) # Kept close together, or light things get crushed.
	body.gravity_scale = 0.0
	body.linear_damp = 0.25
	body.angular_damp = 0.5
	body.collision_layer = LAYER
	body.collision_mask = LAYER
	body.can_sleep = false
	body.freeze = true
	body.contact_monitor = true
	body.max_contacts_reported = 2
	body.continuous_cd = true
	var place := place_of(id)
	body.position = place + Vector3.UP * size.y / 2.0
	body.rotation.y = {"chair": 2.6, "anvil": -0.5, "feather": 0.7, "hammer": 0.4, "mug": -0.6}.get(id, 0.0)
	add_child(body)
	LabPhysicsKit.piece(body, "lab_physics_thing_" + id, Vector3.DOWN * size.y / 2.0)
	for child: Node in body.find_children("*", "StaticBody3D", true, false):
		(child as StaticBody3D).collision_layer = 0
	Blocks.add_shape(body, "Shape", size.max(Vector3.ONE * 0.05), Vector3.ZERO)
	body.body_entered.connect(func(_other: Node) -> void: _knock(id))
	_bodies[id] = body
	_homes[id] = body.transform
	_still[id] = 0.0
	_spin[id] = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.5
	_handles[id] = handle("Try the " + String(about[0]).trim_prefix("Dr. Vail's ").to_lower(), size.max(Vector3.ONE * 0.18), Vector3.ZERO, _try.bind(id), body)


func capture() -> Variant:
	return {"found": found.duplicate()}


func restore(state: Variant) -> void:
	found.assign((state as Dictionary).get("found", []) as Array)
	changed.emit()


# --- What the desk does

func turn(by: float) -> void:
	set_to(setting + by)


func set_to(to: float) -> void:
	setting = clampf(to, 0.0, 100.0)
	if setting > 0.0 and not _is_loose:
		_wake()
	changed.emit()


## Shuts the field off and brings everything back to its mark.
func home() -> void:
	set_to(0.0)
	if not _is_out:
		return
	_homing = true
	_is_loose = false
	sound("lab_physics_release", SAMPLE, -8.0, 0.7)
	for id: String in _bodies:
		var body := _bodies[id]
		body.freeze = true
		var from := body.transform
		var over := from.interpolate_with(_homes[id], 0.55)
		over.origin.y = maxf(from.origin.y, 0.9)
		var move := create_tween()
		_moves.append(move)
		move.tween_method(func(part: float) -> void:
			body.transform = from.interpolate_with(over, part * 2.0) if part < 0.5 else over.interpolate_with(_homes[id], part * 2.0 - 1.0),
			0.0, 1.0, 1.6).set_trans(Tween.TRANS_SINE)
	get_tree().create_timer(1.65).timeout.connect(func() -> void:
		if not _homing: # Somebody could not wait.
			return
		_homing = false
		_moves.clear()
		_is_out = false
		for id: String in _bodies:
			_bodies[id].transform = _homes[id]
		sound("lab_physics_tap", Vector3(0, 0.1, 0), -8.0)
		changed.emit())


## For pictures: everything where it would have gone by now.
func demo(to: float) -> void:
	_is_posed = true
	set_to(to)
	power = to
	for id: String in _bodies:
		var past := to - float(THINGS[id][2])
		var at := _homes[id].origin
		var half := (THINGS[id][3] as Vector3).y / 2.0
		if absf(past) <= NEAR:
			at.y = 1.2
		elif past > EAST:
			at.y = TOP - half
		elif past > 0.0:
			at = Vector3(SPACE.end.x - half, 1.1, at.z)
		else:
			continue
		_bodies[id].transform = Transform3D(Basis.from_euler(_spin[id] * 2.0) if past < EAST else Basis(Vector3.RIGHT, PI), at)
		found.append(id)
	_shine()


## The thing that hangs still at this power, or "".
func floating() -> String:
	for id: String in THINGS:
		if absf(power - float(THINGS[id][2])) <= NEAR:
			return id
	return ""


## What a thing weighs now, from 1 to 0.
func weight_of(id: String) -> float:
	return clampf(1.0 - pow(power / float(THINGS[id][2]), 3.0), 0.0, 1.0)


func body_of(id: String) -> RigidBody3D:
	return _bodies[id]


# --- Every moment

func _wake() -> void:
	set_physics_process(true)
	_is_out = true
	_is_loose = true
	_homing = false
	for move: Tween in _moves:
		move.kill()
	_moves.clear()
	if not _hum.playing:
		_hum.play()
	for id: String in _bodies:
		_bodies[id].freeze = false
	_say("sample")


func _physics_process(delta: float) -> void:
	_clock += delta
	_thud_after -= delta
	_alone = 0.0 if _is_posed or LabPhysicsKit.is_near(self, 9.0) else _alone + delta
	if _alone > 6.0 and setting > 0.0:
		set_to(0.0) # Nobody is left to watch it.
	power = move_toward(power, setting, delta * 24.0)
	if absf(power - _told) > 1.5 or (power == 0.0 and _told > 0.0):
		_told = power
		var annex := SecretLab.of(self)
		if annex != null:
			annex.tell(&"sample", {"power": power / 100.0})
	for id: String in _bodies:
		if _is_loose:
			_pull(id, delta)
	_shine()
	_notice()
	if power == 0.0 and setting == 0.0 and _hum.playing:
		_hum.stop()
	if power == 0.0 and setting == 0.0 and not _homing and _is_at_rest():
		for body: RigidBody3D in _bodies.values():
			body.freeze = true
		_is_loose = false
		set_physics_process(false)


func _is_at_rest() -> bool:
	return _bodies.values().all(func(body: RigidBody3D) -> bool:
		return body.freeze or body.linear_velocity.length() < 0.05 and body.angular_velocity.length() < 0.3 and body.position.y < 0.9)


func _pull(id: String, delta: float) -> void:
	var body := _bodies[id]
	var past := power - float(THINGS[id][2])
	if past < -NEAR:
		body.linear_velocity += Vector3.DOWN * 9.81 * weight_of(id) * delta
		_still[id] = 0.0
	elif past <= NEAR:
		# Nothing pulls on it. What little is left brings it to hang over its mark.
		var over := _homes[id].origin
		over.y = 1.15 + 0.18 * sin(_clock * 0.9 + over.x * 3.0)
		over += Vector3(over.x, 0, over.z).normalized() * 0.1
		var way := (over - body.position).limit_length(0.8)
		body.linear_velocity += (way * 3.4 - body.linear_velocity * 2.6) * delta
		body.angular_velocity = body.angular_velocity.lerp(_spin[id], 1.0 - exp(-delta * 1.5))
		_still[id] += delta
		if _still[id] > HOLD and id not in found:
			_find(id)
	elif past < EAST:
		body.linear_velocity += Vector3(1, 0.04, 0) * 3.6 * smoothstep(NEAR, NEAR + 2.5, past) * delta
		if past > NEAR + 2.0 and id in found:
			_say("sideways")
	else:
		body.linear_velocity += Vector3.UP * 4.2 * smoothstep(EAST, EAST + 3.0, past) * delta
		if past > EAST + 2.0 and id in found:
			_say("up")


func _find(id: String) -> void:
	found.append(id)
	sound("lab_physics_found", SAMPLE, -8.0)
	found_one.emit(id)
	if found.size() == THINGS.size():
		_say("all")
	elif id == "mug":
		_say("mug")
	elif found.size() == 1:
		_say("first")


## Says each line once a visit, and never over another.
func _say(line: String) -> void:
	if line in _said or (_voice.is_speaking() and line not in ["mug", "all"]):
		return
	_said.append(line)
	_voice.speak("lab_physics/" + line)


func _shine() -> void:
	var part := power / 100.0
	_glow.emission_energy_multiplier = 0.9 + 1.5 * part
	_light.light_energy = 0.4 + 4.6 * part
	_hum.volume_db = lerpf(-34.0, -8.0, sqrt(part))
	_hum.pitch_scale = 0.8 + 0.5 * part
	var pace := part * 0.045
	_rings[0].rotate_y(pace)
	_rings[1].rotate_x(pace * 1.4)
	_rings[2].rotate_z(pace * 1.9)
	_stone.position.y = SAMPLE.y + 0.02 * part * sin(_clock * 1.7)
	_stone.rotation.y += pace * 0.35


## A visitor who walks in while it runs hears about it once.
func _notice() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or _noticed or power < 55.0 or player.station != null:
		return
	var at := to_local(player.global_position)
	if at.x > -5.0 and at.x < 2.5 and at.z < 3.3 and at.z > -3.0:
		_noticed = true
		Captions.say(self, "Your feet are less sure of the floor than they were.", 4.0)


func _knock(id: String) -> void:
	if _thud_after > 0.0 or _bodies[id].linear_velocity.length() < 0.35:
		return
	_thud_after = 0.12
	var heavy := float(THINGS[id][1]) > 1.0
	var loud := clampf(-22.0 + _bodies[id].linear_velocity.length() * 5.0 + (6.0 if heavy else 0.0), -30.0, -4.0)
	if float(THINGS[id][1]) > 0.01:
		sound("lab_physics_thud" if heavy else "lab_physics_tap", _bodies[id].position, loud, randf_range(0.9, 1.1))


## Over the rail, by hand.
func _try(_by: Player, id: String) -> void:
	var body := _bodies[id]
	var weight := weight_of(id)
	if power < 2.0:
		Captions.say(self, String(THINGS[id][5]))
		sound("lab_physics_tap", body.position, -16.0, 1.2)
	elif weight > 0.05:
		Captions.say(self, "It weighs %s of what it did." % ["a tenth", "a quarter", "half", "three quarters", "nearly all"][clampi(floori(weight * 5.0), 0, 4)])
	else:
		Captions.say(self, "It goes where you push it.")
		body.linear_velocity += Vector3(randf_range(-0.4, 0.4), randf_range(0.1, 0.4), randf_range(-0.5, 0.1))
		body.angular_velocity += Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2))
