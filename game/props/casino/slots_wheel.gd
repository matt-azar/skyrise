class_name CasinoSlotsWheel
extends Prop
## The Big Six: a wheel two metres across with 54 stops, a peg between each two, and a leather
## flapper that rides over the pegs.
##
## Nothing decides the result beforehand. The flapper is a weak spring that every peg has to
## push past, which costs the wheel a little speed and makes the click, until a peg can't get
## by and the wheel rocks back between two of them.

enum Phase { BET, WINDING, SPINNING }

const HUB := Vector3(0, 1.98, -0.3)
const RADIUS := 1.0
const STOPS := 54
const TABLE := 0.93
const SPOT := 0.246 # Metres between the spots on the cloth.
const CHIP := 5
const LIMIT := 100
# In stops, seconds and springs with a mass of one.
const SPRING := 74.0
const REACH := 0.35 # How much of a stop the flapper is against a peg for.
const DRAG := 0.25

var phase := Phase.BET
var bets: Array[int] = [0, 0, 0, 0, 0, 0, 0]
var chosen := 0
var turned := 0.0 # Stops that have gone by under the flapper.
var speed := 0.0 # Stops a second.
var power := 0.0

var _data: Dictionary
var _station: PropStation
var _wheel: Node3D
var _flapper: Node3D
var _frame: MeshInstance3D
var _gauge: MeshInstance3D
var _stacks: Array[HotelChipStack] = []
var _voice: Voice
var _free := false # The flapper has just let go of a peg and is not yet against the next.
var _quiet := 0.0 # Seconds until another click may sound.
var _still := 0.0
var _bulbs: CasinoBulbs
# The player leans in to watch the flapper while the wheel turns.
var _far: Transform3D
var _near: Transform3D
var _lean := 0.0


func _ready() -> void:
	_data = CasinoSlots.read("wheel")
	_make_wheel()
	for spot: int in 7:
		var stack := HotelChipStack.new()
		stack.position = _spot(spot) + Vector3(0, 0.002, 0.12)
		add_child(stack)
		_stacks.append(stack)
	_frame = part(_ring_mesh(), _spot(0))
	_frame.visible = false
	_gauge = box(Vector3(1.0, 0.012, 0.02), Vector3(0, TABLE + 0.004, 0.0), "#ff7a3c g2")
	_gauge.visible = false
	_station = station("Play the big wheel", "", Vector3(1.8, 0.4, 0.5), Vector3(0, 1.02, 0.36), Vector3(0, 1.78, 1.98), Vector3(0, 1.69, -0.3))
	_station.field_of_view = 64.0
	_far = _station.view.transform
	_near = Transform3D(Basis.looking_at(Vector3(0, 0.12, -1.0)), Vector3(0, 2.42, 0.95) - _station.position)
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_leave)
	remember()
	set_process(false)
	_show()
	FloorManager.when_complete(func() -> void:
		var casino := Casino.of(self)
		if casino != null:
			casino.news.connect(func(what: StringName, _about: Dictionary) -> void:
				if what == &"comet":
					_bulbs.chase(14.0)))


## The kind of stop under the flapper.
func result() -> int:
	return int(_data.stops[posmod(roundi(turned), STOPS)])


func total() -> int:
	return bets.reduce(func(sum: int, bet: int) -> int: return sum + bet, 0)


func put(spot: int, chips: int) -> void:
	if phase != Phase.BET:
		return
	var room := mini(LIMIT - bets[spot], Casino.chips(self) - total())
	var change := clampi(chips, -bets[spot], maxi(room, 0))
	if change == 0:
		return
	bets[spot] += change
	sound("hotel_chips", _spot(spot), -10.0, randf_range(0.95, 1.08))
	_show()


func spin(strength: float) -> void:
	phase = Phase.SPINNING
	speed = lerpf(38.0, 115.0, clampf(strength, 0.0, 1.0)) * randf_range(0.96, 1.04)
	_still = 0.0
	_gauge.visible = false
	_frame.visible = false
	sound("casino_slots_whoosh", HUB, -6.0, 0.8 + strength * 0.3)
	_station.say_hint("Around it goes")
	set_process(true)


func _process(delta: float) -> void:
	if phase != Phase.SPINNING and _lean > 0.0:
		_lean = maxf(_lean - delta * 0.9, 0.0)
		if _lean <= 0.0 and phase == Phase.BET:
			set_process(false)
	_station.view.transform = _far.interpolate_with(_near, smoothstep(0.0, 1.0, _lean))
	if phase == Phase.WINDING:
		if _station.is_held():
			power = pingpong(power + delta * 0.8, 1.0) if power < 1.0 else 1.0
			_gauge.scale.x = maxf(power, 0.02)
			_wheel.rotation.z = _angle() - power * 0.16 # Drawn back a little by hand.
		else:
			spin(power)
	elif phase == Phase.SPINNING:
		_quiet -= delta
		_move(delta)
		_lean = minf(_lean + delta * 0.7, 1.0)
		_wheel.rotation.z = _angle()


func _move(delta: float) -> void:
	var before := floorf(turned)
	if speed > 24.0:
		# Too fast to follow the flapper: take what the pegs cost on average.
		var next := turned + speed * delta
		speed -= (SPRING * REACH * REACH / 2.0 + DRAG * speed) * delta
		turned = next
		_free = true
		_flapper.rotation.z = -0.38 + randf() * 0.1
	else:
		var steps := ceili(delta * 960.0)
		var step := delta / steps
		for i: int in steps:
			var old := floorf(turned + 0.5)
			var place := turned + 0.5 - old # Pegs stand halfway between stops: 0 and 1 are pegs.
			var push := 0.0
			if place > 1.0 - REACH and not (_free and speed < 0.0):
				push = -SPRING * (place - 1.0 + REACH)
			elif place < REACH and not (_free and speed > 0.0):
				push = SPRING * (REACH - place)
			else:
				_free = _free and (place < REACH or place > 1.0 - REACH)
			speed += (push - DRAG * speed - signf(speed) * (0.6 if absf(speed) > 0.05 else 0.0)) * step
			if absf(speed) < 6.0:
				speed -= speed * 1.6 * step # The leather soaks up the last rocking.
			turned += speed * step
			if floorf(turned + 0.5) != old:
				_free = true
		var here := turned + 0.5 - floorf(turned + 0.5)
		_flapper.rotation.z = 0.0 if _free else -maxf(here - 1.0 + REACH, 0.0) * 1.3 + maxf(REACH - here, 0.0) * 1.3
	if floorf(turned + 0.5) != floorf(before + 0.5) or floorf(turned) != before:
		if _quiet <= 0.0:
			_quiet = 0.05
			sound("casino_slots_flap", HUB + Vector3(0, RADIUS, 0.1), clampf(-14.0 + absf(speed) * 0.12, -14.0, -4.0), randf_range(0.94, 1.06))
	_still = _still + delta if absf(speed) < 0.12 else 0.0
	if _still > 0.45:
		_settle()


func _settle() -> void:
	phase = Phase.BET
	speed = 0.0
	var spot := result()
	var pays := int(_data.spots[spot].pays)
	var staked := total()
	var change := bets[spot] * (pays + 1) - staked
	turned = fposmod(turned, STOPS)
	if _voice == null:
		_voice = Voice.add_to(self, Vector3(0, 1.0, 0.5), -2.0)
	_voice.speak("casino_slots/wheel_%s" % _data.spots[spot].name)
	fact("casino_slots_wheel")
	bets.fill(0)
	Casino.pay(self, change)
	if staked > 0:
		var said := Voice.text_of("casino_slots/wheel_%s" % _data.spots[spot].name)
		if change > 0:
			sound("hotel_chips", _spot(spot), -4.0)
			Captions.say(self, "%s  You win %d." % [said, change], 4.5)
			Casino.win(self, "wheel", change)
		else:
			Captions.say(self, "%s  %s" % [said, "You come out even." if change == 0 else "You lose %d." % -change], 4.0)
	Casino.stake(self)
	_show()


func _on_pressed(event: InputEvent) -> void:
	if phase != Phase.BET:
		return
	var pick := Captions.picked(event)
	if pick >= 0 and pick < 7:
		chosen = pick
		put(pick, CHIP)
	elif event.is_action_pressed(&"right"):
		chosen = posmod(chosen + 1, 7)
	elif event.is_action_pressed(&"left"):
		chosen = posmod(chosen - 1, 7)
	elif event.is_action_pressed(&"forward"):
		put(chosen, CHIP)
	elif event.is_action_pressed(&"back"):
		put(chosen, -CHIP)
	elif event.is_action_pressed(&"fire"):
		if total() == 0:
			Captions.say(self, "Put something down first. The wheel likes to be asked.", 3.0)
			return
		phase = Phase.WINDING
		power = 0.0
		_gauge.scale.x = 0.02
		_gauge.visible = true
		_station.say_hint("Let go to spin")
		set_process(true)
		return
	_show()


func _begin() -> void:
	Casino.stake(self)
	_show()


## The chips come back if the player walks off before the wheel stops.
func _leave() -> void:
	if phase != Phase.BET:
		phase = Phase.BET
		speed = 0.0
		turned = roundf(turned)
		_wheel.rotation.z = _angle()
		_flapper.rotation.z = 0.0
	bets.fill(0)
	_lean = 0.0
	_station.view.transform = _far
	set_process(false)
	_show()


func _show() -> void:
	for spot: int in 7:
		_stacks[spot].show_amount(bets[spot])
	_gauge.visible = false
	_frame.visible = _station.in_use() and phase == Phase.BET
	_frame.position = _spot(chosen)
	if _station.in_use():
		var spot: Dictionary = _data.spots[chosen]
		_station.say_hint("Chips %d      %s pays %d      [A] [D]  Choose      [W] [S]  Bet: %d      Hold [Space]  Spin" % [
				Casino.chips(self) - total(), _title(chosen), spot.pays, bets[chosen]])


func _title(spot: int) -> String:
	return ["The moon", "The star", "The saucer", "The planet", "The sun", "The comet", "Pete"][spot]


func _spot(spot: int) -> Vector3:
	return Vector3((spot - 3) * SPOT, TABLE + 0.002, 0.36)


## Stop 0 is on top when `turned` is 0, and the stops go by from right to left.
func _angle() -> float:
	return fposmod(turned, STOPS) * TAU / STOPS


func _make_wheel() -> void:
	_wheel = pivot(HUB)
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	face.set_normal(Vector3.BACK)
	for i: int in 72:
		for corner: Vector2 in [Vector2.ZERO, Vector2.from_angle(-TAU * i / 72.0), Vector2.from_angle(-TAU * (i + 1) / 72.0)]:
			face.set_uv(Vector2(0.5 + corner.x * 0.493, 0.5 - corner.y * 0.493))
			face.add_vertex(Vector3(corner.x * RADIUS, corner.y * RADIUS, 0.031))
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(CasinoSlots.ART + "wheel.png")
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paint.roughness = 0.4
	paint.emission_enabled = true # Lit by its own row of bulbs.
	paint.emission_texture = paint.albedo_texture
	paint.emission_energy_multiplier = 0.2
	face.set_material(paint)
	part(face.commit(), Vector3.ZERO, _wheel)
	var rim: Array[Vector2] = [Vector2(0.0001, -0.03), Vector2(RADIUS + 0.03, -0.03), Vector2(RADIUS + 0.03, 0.035), Vector2(RADIUS - 0.01, 0.035), Vector2(RADIUS - 0.01, 0.02)]
	var hoop := part(Shapes.lathe(PackedVector2Array(rim), Blocks.material("#6a3a1e r0.35"), 72), Vector3.ZERO, _wheel)
	hoop.rotation.x = PI / 2.0
	var cap := lathe([Vector2(0.12, 0), Vector2(0.11, 0.03), Vector2(0.05, 0.06), Vector2(0.0001, 0.07)], Vector3(0, 0, 0.03), "pent_brass", _wheel)
	cap.rotation.x = PI / 2.0
	var pegs := MultiMeshInstance3D.new()
	pegs.multimesh = MultiMesh.new()
	pegs.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	pegs.multimesh.mesh = Shapes.tube(PackedVector3Array([Vector3(0, 0, 0.03), Vector3(0, 0, 0.085)]), 0.008, Blocks.material("pent_brass"), 6)
	pegs.multimesh.instance_count = STOPS
	for i: int in STOPS:
		var way := Vector2.from_angle(TAU * i / STOPS) * (RADIUS + 0.008)
		pegs.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(way.x, way.y, 0)))
	pegs.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_wheel.add_child(pegs)
	# The flapper hangs from the bracket on top, its tip between two pegs.
	_flapper = pivot(HUB + Vector3(0, RADIUS + 0.17, 0.06))
	box(Vector3(0.012, 0.18, 0.034), Vector3(0, -0.09, 0), "#6b3a1c r0.7", _flapper)
	cylinder(0.018, 0.05, Vector3.ZERO, "pent_brass", _flapper).rotation.x = PI / 2.0
	var ring := PackedVector3Array()
	for i: int in 64:
		var way := Vector2.from_angle(TAU * i / 64.0) * (RADIUS + 0.085)
		if absf(way.x) > 0.09 or way.y < 0.0:
			ring.append(HUB + Vector3(way.x, way.y, 0.02))
	_bulbs = CasinoBulbs.at(self, ring, CasinoBulbs.AMBER, 3.0, 0.018)
	_bulbs.visibility_range_end = 0.0
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	CasinoSlots.pane(cloth, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, TABLE + 0.002, 0.36)), Vector2(1.75, 0.375), Rect2(0, 0, 1, 1))
	var felt := StandardMaterial3D.new()
	felt.albedo_texture = load(CasinoSlots.ART + "wheel_cloth.png")
	felt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	felt.roughness = 0.9
	felt.emission_enabled = true
	felt.emission_texture = felt.albedo_texture
	felt.emission_energy_multiplier = 0.12
	cloth.set_material(felt)
	part(cloth.commit(), Vector3.ZERO)
	_wheel.rotation.z = _angle()


func _ring_mesh() -> Mesh:
	var half := Vector2(0.117, 0.166)
	return Shapes.tube(PackedVector3Array([Vector3(-half.x, 0, -half.y), Vector3(half.x, 0, -half.y), Vector3(half.x, 0, half.y), Vector3(-half.x, 0, half.y), Vector3(-half.x, 0, -half.y)]), 0.004, Blocks.material("#ffd070 g2.5"), 5)


func capture() -> Dictionary:
	return {"turned": fposmod(roundf(turned), STOPS), "chosen": chosen}


func restore(state: Dictionary) -> void:
	turned = fposmod(float(state.get("turned", 0.0)), STOPS)
	chosen = clampi(int(state.get("chosen", 0)), 0, 6)
	_wheel.rotation.z = _angle()
	_show()
