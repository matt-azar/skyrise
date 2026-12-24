class_name PierCarouselRide
extends PierCarouselTurner
## The Grand Carousel, 1924. Its origin is on the floor under the middle, and the gate is at -Z.
##
## tools/pier_carousel builds the models. Sections are 36 degrees apart, counted from +X
## toward -Z, which is also the way it turns.

const GROUP := &"pier_carousel"
const DECK := 0.30
const CRANK := 3.30 # Height of the shafts that the poles hang from.
const THROW := 0.17
const OUTER := 3.42
const INNER := 2.45
const RING_AT := deg_to_rad(40) # Where the ring arm is.
const RING_REACH := 0.18 # Radians each way.
const RING_PLACE := Vector3(3.13, 2.02, -2.63)
## Model, section, row (0 is the outer one) and name.
const ANIMALS: Array[Array] = [
	["horse_0", 2, 0, "Duchess"], ["horse_1", 0, 0, "Commodore"], ["hippocampus", 3, 0, "Old Nereus"], ["horse_2", 1, 0, "Pewter"],
	["sea_horse", 5, 0, "Mr. Finlay"], ["horse_3", 6, 0, "Marmalade"], ["fish", 7, 0, "The Alderman"], ["horse_4", 8, 0, "Soot"],
	["horse_5", 1, 1, "Biscuit"], ["gull", 2, 1, "Kittiwake"], ["horse_6", 3, 1, "Trixie"], ["horse_gray", 0, 1, "Ivy's horse"],
	["hippocampus_1", 6, 1, "Calliope"], ["horse_7", 5, 1, "Hopscotch"], ["sea_horse_1", 8, 1, "Pickerel"], ["horse_8", 7, 1, "Ruby"],
]
const CHARIOTS: Array[int] = [4, 9]
const GRAY := 11

## Which seat the rider has: an animal, or 16 and 17 for the chariots.
var chosen := 0
var rings := 0 # Brass ones caught, ever.
var seat: PierSeat

var _rotor: Node3D
var _mounts: Array[Node3D] = []
var _shafts: MultiMesh
var _bulbs: Array[PierBulbs] = []
var _solids: StaticBody3D
var _rumble: AudioStreamPlayer3D
var _lever: Node3D
var _lever_handle: Interactable
var _gate: Node3D
var _gate_shape: CollisionShape3D
var _gate_handle: Interactable
var _gate_open := false
var _ring: MeshInstance3D
var _ring_count := 0 # Rings offered on this ride.
var _ring_there := false
var _missed := false
var _ridden := 0.0
var _picked := false # The rider chose an animal on the deck, not the gate.
var _creak_in := 5.0
var _last_carry := 0.0
var _gray_lift := 0.0 # How far the gray horse is from where its crank would have it.
var _trophies: Array[MeshInstance3D] = []


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	process_priority = -2
	first = deg_to_rad(18)
	angle = first
	_build()
	_build_gate()
	_build_ring()
	seat = PierSeat.add(self, "Ride the Grand Carousel", "", Vector3(1.2, 1.1, 0.4), Vector3(0, 0.6, -4.5), _mounts[0], Vector3.ZERO, 180)
	seat.began.connect(_boarded)
	seat.finished.connect(_got_off)
	seat.pressed.connect(_pressed)
	_pose(0.0)
	_settle()
	var clock := Timer.new()
	clock.wait_time = 2.5
	clock.autostart = true
	clock.timeout.connect(_behind_back)
	add_child(clock)
	if Args.has("shots"): _count() #TEMP


func capture() -> Variant:
	return {"rings": rings, "gray": _gray_lift}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	rings = int(saved.get("rings", 0))
	_gray_lift = clampf(float(saved.get("gray", 0.0)), -2.0 * THROW, 2.0 * THROW)
	_show_trophies()
	_pose(0.0)


# --- What is there

func _build() -> void:
	var frame := model("carousel")
	_rotor = pivot(Vector3.ZERO)
	painted(frame["rotor"], _rotor)
	painted(frame["rotor_pictures"], _rotor, true)
	painted(frame["drum"], self)
	painted(frame["drum_pictures"], self, true)
	_shafts = many(frame["crank"], 8, _rotor)
	for about: Vector3 in [Vector3(4.12, 0.298, 0.149), Vector3(1.15, 3.0, 1.8)]: # The deck and the drum: radius, height and middle
		var round_ := CylinderShape3D.new()
		round_.radius = about.x
		round_.height = about.y
		var shape := CollisionShape3D.new()
		shape.shape = round_
		shape.position.y = about.z
		add_child(shape)
	_solids = StaticBody3D.new()
	_rotor.add_child(_solids)
	for i: int in ANIMALS.size():
		var about := ANIMALS[i]
		var arm := pivot(Vector3.ZERO, _rotor)
		arm.rotation.y = TAU / 10.0 * int(about[1])
		var mount := pivot(Vector3.ZERO, arm)
		var small := 1.0 if int(about[2]) == 0 else 0.86
		mount.scale = Vector3.ONE * small
		painted(model(about[0])[about[0]], mount).lod_bias = 0.6 if small == 1.0 else 0.4
		handle("Ride %s" % about[3], Vector3(0.6, 0.8, 1.2), Vector3(0, 0.05, 0), _climb.bind(i), mount)
		_mounts.append(mount)
		_block(Vector3(0.24, 1.2, 1.0), arm.transform * Vector3(_row(i), 1.2, 0), arm.rotation.y)
	var carved := model("chariot")["chariot"]
	for i: int in CHARIOTS.size():
		var arm := pivot(Vector3.ZERO, _rotor)
		arm.rotation.y = TAU / 10.0 * CHARIOTS[i]
		var mount := pivot(Vector3(3.0, DECK, 0), arm)
		mount.scale = Vector3.ONE * 0.88
		painted(carved, mount)
		handle("Sit in the chariot", Vector3(1.3, 1.0, 1.9), Vector3(0, 0.5, 0), _climb.bind(ANIMALS.size() + i), mount)
		_mounts.append(mount)
		_block(Vector3(1.15, 1.0, 1.7), arm.transform * Vector3(3.0, 0.8, 0), arm.rotation.y)
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	var beams := PackedVector3Array()
	var out := 4.17 / cos(PI / 10.0)
	for i: int in 10:
		var a := TAU * i / 10.0 + PI / 10.0
		low.append(Vector3(out * cos(a), 3.235, -out * sin(a)))
		high.append(Vector3(out * cos(a) * 0.99, 3.955, -out * sin(a) * 0.99))
		for j: int in 9:
			beams.append(Vector3(cos(a), 0, -sin(a)) * (1.5 + j * 0.3) + Vector3.UP * (CRANK + 0.07))
	_bulbs = [
		PierBulbs.along(_rotor, low, 0.17, Color("ffb860"), 1.2, 0.024, true),
		PierBulbs.along(_rotor, high, 0.24, Color("ffb860"), 0.0, 0.017, true),
		PierBulbs.at(_rotor, beams, Color("ffc27a"), 0.0, 0.024),
	]
	lamp(Vector3(0, 3.0, -2.9), Color("ffbf80"), 1.5, 5.5)
	lamp(Vector3(2.4, 3.0, 2.0), Color("ffbf80"), 1.2, 5.0)
	lamp(Vector3(-2.4, 3.0, 2.0), Color("ffb070"), 1.0, 5.0)
	_rumble = loop("loop_pier_carousel_run", Vector3(0, 2.6, 0), -30.0, 18.0)
	# The operator's lever, on the stand to the east of the gate.
	_lever = pivot(Vector3(4.35, 0.86, -4.3))
	tube([Vector3.ZERO, Vector3(0, 0.5, 0)], 0.017, "#57534c r0.5 m0.7", _lever)
	ball(0.04, Vector3(0, 0.52, 0), "#8f2f2a r0.45", _lever)
	_lever.rotation.z = 0.5
	_lever_handle = handle("Start the carousel", Vector3(0.6, 0.7, 0.35), Vector3(4.35, 1.1, -4.38), _pull)


func _block(size: Vector3, at: Vector3, yaw: float) -> void:
	Blocks.add_shape(_solids, "Solid%d" % _solids.get_child_count(), size, at)
	(_solids.get_child(-1) as CollisionShape3D).rotation.y = yaw


func _build_gate() -> void:
	_gate = pivot(Vector3(1.96, 0, -4.5))
	var iron := "pier_car_teal"
	for y: float in [0.16, 0.92]:
		rounded(Vector3(1.05, 0.05, 0.045), 0.012, Vector3(0.545, y, 0), iron, _gate)
	for i: int in 7:
		box(Vector3(0.026, 0.76, 0.026), Vector3(0.08 + i * 0.155, 0.54, 0), iron, _gate)
	ball(0.03, Vector3(1.02, 0.98, 0), "#a8874a r0.5 m0.6", _gate)
	var body := StaticBody3D.new()
	_gate.add_child(body)
	Blocks.add_shape(body, "Shape", Vector3(1.05, 1.1, 0.06), Vector3(0.545, 0.55, 0))
	_gate_shape = body.get_child(0) as CollisionShape3D
	_gate_handle = handle("Open the gate", Vector3(1.05, 0.9, 0.16), Vector3(0.545, 0.6, 0), _swing_gate, _gate)


func _swing_gate(_player: Player) -> void:
	_gate_open = not _gate_open
	_gate_handle.prompt = "Close the gate" if _gate_open else "Open the gate"
	_gate_shape.set_deferred(&"disabled", true)
	sound("pier_carousel_gate", Vector3(2.5, 0.9, -4.5), -4.0)
	var turning := create_tween()
	turning.tween_property(_gate, ^"rotation:y", 1.5 if _gate_open else 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	if not _gate_open:
		turning.tween_callback(_shut_gate)


## The gate only becomes solid when nobody stands in it.
func _shut_gate() -> void:
	if _gate_open:
		return
	var someone := get_tree().get_first_node_in_group(&"player") as Player
	var near := to_local(someone.global_position) - Vector3(2.5, 0, -4.5) if someone != null else Vector3.ONE * 9.0
	if absf(near.x) < 0.95 and absf(near.z) < 0.4 and absf(near.y) < 1.5:
		get_tree().create_timer(0.5).timeout.connect(_shut_gate)
	else:
		_gate_shape.disabled = false


func _build_ring() -> void:
	_ring = MeshInstance3D.new()
	var shape := TorusMesh.new()
	shape.inner_radius = 0.026
	shape.outer_radius = 0.036
	shape.rings = 20
	shape.ring_segments = 8
	_ring.mesh = shape
	_ring.visible = false
	add_child(_ring)
	for i: int in 6: # Hooks on the board beside the lever show what was caught.
		var one := MeshInstance3D.new()
		one.mesh = shape
		one.material_override = Blocks.paint("#d8a840 r0.3 m0.9")
		one.position = Vector3(4.95 + (i % 3 - 1) * 0.13, 1.42 - (i / 3) * 0.13, -4.565)
		one.rotation.x = PI / 2.0
		one.visible = false
		one.visibility_range_end = 9.0
		add_child(one)
		_trophies.append(one)


func _show_trophies() -> void:
	for i: int in _trophies.size():
		_trophies[i].visible = i < rings


# --- Turning

func _row(i: int) -> float:
	return OUTER if int(ANIMALS[i][2]) == 0 else INNER


func _pose(_delta: float) -> void:
	_rotor.rotation.y = angle
	var phase := angle * 4.0
	for i: int in ANIMALS.size():
		var turn := phase + int(ANIMALS[i][1]) * 2.4 + (0.0 if int(ANIMALS[i][2]) == 0 else PI)
		var tall := (0.95 if int(ANIMALS[i][2]) == 0 else 0.85) + THROW * cos(turn)
		if i == GRAY:
			tall += _gray_lift * (1.0 - smoothstep(0.0, 0.3, power()))
		var mount := _mounts[i]
		mount.rotation.x = asin(THROW * sin(turn) / (CRANK - DECK))
		mount.position = Vector3(_row(i), DECK, 0) + Basis(Vector3.RIGHT, mount.rotation.x) * Vector3(0, tall, 0)
	var n := 0
	for section: int in 10:
		if section not in CHARIOTS:
			_shafts.set_instance_transform(n, Transform3D(Basis(Vector3.UP, TAU / 10.0 * section) * Basis(Vector3.RIGHT, phase + section * 2.4), Vector3(0, CRANK, 0)))
			n += 1


func _departed() -> void:
	for shape: Node in _solids.get_children():
		(shape as CollisionShape3D).disabled = true
	_last_carry = angle
	_lever_handle.prompt = "Stop the carousel"
	create_tween().tween_property(_lever, ^"rotation:z", -0.5, 0.35).set_trans(Tween.TRANS_BACK)
	sound("pier_carousel_lever", _lever.position, -3.0)
	sound("pier_bell", Vector3(3.6, 2.2, -3.2), -6.0)
	sound("pier_rusty_start", Vector3(0, 2.6, 0), -5.0)
	_bulbs[0].chase(3.0)
	_rumble.play()
	_ring_count = 0


func _arrived() -> void:
	_lever_handle.prompt = "Start the carousel"
	create_tween().tween_property(_lever, ^"rotation:z", 0.5, 0.35)
	sound("pier_carousel_lever", _lever.position, -6.0, 0.85)
	sound("pier_creak_1", Vector3(0, 0.4, -3.0), -6.0)
	_bulbs[0].chase(1.2)
	_rumble.stop()
	_ring.visible = false
	_ring_there = false
	_organ_power(0.0)
	_settle()
	if seat.in_use():
		seat.leave()


func _process(delta: float) -> void:
	super(delta)
	if parked:
		return
	_rumble.volume_db = lerpf(-30.0, -9.0, sqrt(power()))
	_rumble.pitch_scale = lerpf(0.55, 1.0, power())
	_organ_power(power())
	_creak_in -= delta
	if _creak_in < 0.0:
		_creak_in = randf_range(2.5, 7.0)
		sound("pier_creak_%d" % randi_range(0, 2), Vector3(randf_range(-3, 3), 3.2, randf_range(-3, 3)), randf_range(-16, -9), randf_range(0.8, 1.15))
	if seat.in_use():
		_ridden += delta
		_offer_ring()


## Someone who stands on the deck goes round with it.
func _physics_process(_delta: float) -> void:
	var by := angle - _last_carry
	_last_carry = angle
	if parked or by <= 0.0 or by > 1.0:
		return
	var rider := get_tree().get_first_node_in_group(&"player") as Player
	if rider == null:
		return
	var at := to_local(rider.global_position)
	if Vector2(at.x, at.z).length() < 4.2 and at.y > DECK - 0.1 and at.y < 2.0:
		var there := to_global(at.rotated(Vector3.UP, by))
		rider.yaw = wrapf(rider.yaw + by, -PI, PI)
		rider.global_position = there


## Animals are only solid at rest, and not while somebody stands inside one.
func _settle() -> void:
	if not parked:
		return
	var someone := get_tree().get_first_node_in_group(&"player") as Player
	var waiting := false
	for node: Node in _solids.get_children():
		var shape := node as CollisionShape3D
		var half := (shape.shape as BoxShape3D).size / 2.0 + Vector3(0.35, 1.2, 0.35)
		var inside := someone != null and AABB(-half, half * 2.0).has_point(shape.global_transform.affine_inverse() * someone.global_position)
		shape.disabled = inside
		waiting = waiting or inside
	if waiting:
		get_tree().create_timer(0.7).timeout.connect(_settle)


func _organ_power(share: float) -> void:
	var organ := get_tree().get_first_node_in_group(PierCarouselOrgan.GROUP) as PierCarouselOrgan if is_inside_tree() else null
	if organ != null:
		organ.blow(share)


func _pull(_player: Player) -> void:
	if parked or left <= 0.0:
		set_off()
	else:
		wind_down()
		create_tween().tween_property(_lever, ^"rotation:z", 0.0, 0.35)
		sound("pier_carousel_lever", _lever.position, -4.0)


# --- Riding

func _climb(player: Player, i: int) -> void:
	if seat.in_use():
		return
	chosen = i
	_picked = true
	seat.use(player)


## From the gate, the rider gets whichever outer animal is nearest.
func _boarded() -> void:
	_ridden = 0.0
	if not _picked:
		chosen = 0
		for i: int in 8:
			if absf(_away_from_gate(i)) < absf(_away_from_gate(chosen)):
				chosen = i
	_take_seat()


func _away_from_gate(i: int) -> float:
	return angle_difference(_heading(i), PI / 2.0)


func _heading(i: int) -> float:
	var section := int(ANIMALS[i][1]) if i < ANIMALS.size() else CHARIOTS[i - ANIMALS.size()]
	return angle + TAU / 10.0 * section


func _take_seat() -> void:
	_picked = false
	var mount := _mounts[chosen]
	seat.view.reparent(mount, false)
	seat.view.position = Vector3(0.17, 0.9, 0.31) if chosen < ANIMALS.size() else Vector3(0.24, 1.24, 0.36)
	seat.say_hint(_hint())


func seat_name() -> String:
	return str(ANIMALS[chosen][3]) if chosen < ANIMALS.size() else "A chariot"


func can_reach_ring() -> bool:
	return chosen < 8


func _hint() -> String:
	if parked:
		return "%s.   A / D: another seat   Space: start   Esc: get off" % seat_name()
	return "Space: grab the ring as you pass it   Esc: get off" if can_reach_ring() else "Look around   Esc: get off"


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire"):
		if parked:
			set_off()
			seat.say_hint(_hint())
		elif can_reach_ring():
			_grab()
	elif parked:
		var way := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
		if way != 0:
			chosen = posmod(chosen + way, _mounts.size())
			_take_seat()


func _got_off() -> void:
	if _ridden > 25.0 and is_inside_tree():
		Pier.punch(self, "carousel")
		sound("pier_punch", seat.position, -4.0)
	_ridden = 0.0


# --- The ring arm

## Every third ring and every second after it is brass.
func is_brass() -> bool:
	return _ring_count >= 3 and _ring_count % 2 == 1


## How far the rider is past the ring arm, in radians.
func past_ring() -> float:
	return angle_difference(RING_AT, _heading(chosen))


func _offer_ring() -> void:
	var past := past_ring()
	if can_reach_ring() and not _ring_there and past < -0.35 and past > -1.6 and power() > 0.55:
		_ring_there = true
		_missed = false
		_ring_count += 1
		_ring.visible = true
		_ring.position = RING_PLACE + Vector3(0.1, 0.0, -0.08)
		_ring.rotation = Vector3(PI / 2.0, 0, 0)
		_ring.scale = Vector3.ONE * 1.5
		_ring.material_override = Blocks.paint("#e0ad3c r0.25 m0.9" if is_brass() else "#6d6a66 r0.45 m0.7")
		create_tween().tween_property(_ring, ^"position", RING_PLACE, 0.2)
		sound("pier_carousel_ring", RING_PLACE, -4.0)
		if is_brass():
			Captions.say(self, "The brass ring!", 2.0)
	elif _ring_there and past > RING_REACH + 0.25 and past < 1.6:
		_ring_there = false


func _grab() -> void:
	var past := past_ring()
	if not _ring_there or _missed or past < -0.75:
		return
	if absf(past) > RING_REACH:
		_missed = true
		sound("pier_creak_2", seat.view.global_position - global_position, -14.0, 1.3)
		Captions.say(self, "Too soon." if past < 0.0 else "Too late.", 1.2)
		return
	_missed = true
	_ring_there = false
	var brass := is_brass()
	if brass:
		rings += 1
		_show_trophies()
		sound("pier_carousel_brass", RING_PLACE, 0.0)
	sound("pier_carousel_grab", RING_PLACE, -2.0)
	Pier.pay(self, "brass_ring", 5 if brass else 1)
	_ring.reparent(seat.view)
	var held := create_tween()
	held.tween_property(_ring, ^"position", Vector3(0.12, -0.1, -0.42), 0.25).set_trans(Tween.TRANS_QUAD)
	held.parallel().tween_property(_ring, ^"rotation", Vector3(1.2, 0.6, 0), 0.25)
	held.tween_interval(1.1)
	held.tween_property(_ring, ^"position", Vector3(0.2, -0.5, -0.3), 0.3)
	held.tween_callback(_put_ring_back)


func _put_ring_back() -> void:
	_ring.reparent(self)
	_ring.visible = false


# --- Something odd

## The gray horse in the inner row is never quite where it was.
func _behind_back() -> void:
	var pier := Pier.of(self)
	if not parked or pier == null or (seat.in_use() and chosen == GRAY) or randf() > 0.35:
		return
	var place := _mounts[GRAY].global_position
	for up: float in [-0.5, 0.0, 0.6]:
		if pier.is_watched(place + Vector3.UP * up):
			return
	var crank := THROW * cos(angle * 4.0 + int(ANIMALS[GRAY][1]) * 2.4 + PI)
	_gray_lift = ([-THROW, 0.0, THROW] as Array[float]).pick_random() - crank
	_pose(0.0)


func _count() -> void: #TEMP
	await get_tree().create_timer(8.0).timeout #TEMP
	var all: Array[Node3D] = [self, get_parent().get_node(^"CarouselOrgan") as Node3D, get_parent().get_node(^"CarouselAirships") as Node3D] #TEMP
	for show_it: bool in [true, false, true]: #TEMP
		for one: Node3D in all: one.visible = show_it #TEMP
		for i: int in 3: await RenderingServer.frame_post_draw #TEMP
		print("shot stats ", show_it, " ", get_viewport().get_camera_3d().global_position, " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)) #TEMP
