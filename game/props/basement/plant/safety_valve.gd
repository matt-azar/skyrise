class_name PlantSafetyValve
extends Prop
## The safety valve of one boiler, and the stand on the catwalk where it is set.
##
## A test cock lets more steam into this boiler alone until the valve lifts, and the
## wheel tightens or loosens its spring through a long rod. It has to lift at 170
## pounds, and then it gets a seal. Whenever the boilers are fired so hard that the
## pressure of the whole hall gets there, the valves lift by themselves.

const FULL_SCALE := 200.0 # Pounds at the end of the gauge.
const RIGHT := 170.0
const CLOSE_TO := 1.0 # Pounds that still count as right.
const LOOSEST := 150.0
const TIGHTEST := 196.0
const DROP := 12.0 # The valve shuts this far below where it lifted.
const RAISING := 9.0 # Pounds a second.
const TURNING := 3.5
const TEST_MOST := 90.0
const VENT := Vector3(0, 2.5, -3.95)
const GAUGE := Vector3(0, 1.58, 0.05)
const WHEEL := Vector3(0, 1.16, 0.2)
const LEVER := Vector3(0.3, 1.16, 0.06)

static var _puff: Mesh

@export var number := 1
## Pounds at which the spring lets go.
@export var lifts_at := 180.0

var sealed := false
var blowing := false
## Pounds in this boiler above what the others have.
var extra := 0.0
## Where it last lifted while somebody was testing it, or 0.
var lifted := 0.0

var _works: PlantWorks
var _station: PropStation
var _gauge: PlantDial
var _last: Node3D
var _wheel: Node3D
var _rod: Node3D
var _lever: Node3D
var _spindle: Node3D
var _seal: Node3D
var _plume: CPUParticles3D
var _wisp: CPUParticles3D
var _roar: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _late := 0.0 # Seconds until a valve that lifts by itself does so.
var _since := 0.0
var _clicked := 0


func _ready() -> void:
	remember()
	_works = PlantWorks.of(self)
	_build_stand()
	_build_valve()
	_station = station("Set the safety valve", "[Space]  Hold to raise the pressure      [A] [D]  Turn the spring      [Esc]  Step back", Vector3(0.62, 0.95, 0.3), Vector3(0.04, 1.32, 0.1), Vector3(0.42, 1.74, 1.02), Vector3(-0.1, 1.5, -1.6))
	_station.began.connect(_on_began)
	_show_seal()


func capture() -> Variant:
	return {"lifts_at": lifts_at, "sealed": sealed}


func restore(state: Variant) -> void:
	lifts_at = float(state.get("lifts_at", lifts_at))
	sealed = bool(state.get("sealed", sealed))
	_wheel.rotation.z = -lifts_at * 0.7
	_show_seal()


## Pounds in this boiler now.
func pounds() -> float:
	return _works.pressure * FULL_SCALE + extra


func _build_stand() -> void:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 0.05), Vector2(0.17, 0.08), Vector2(0.1, 0.13), Vector2(0.065, 0.3), Vector2(0.055, 0.85), Vector2(0.09, 0.93), Vector2(0.09, 0.98), Vector2(0, 0.98)], Vector3.ZERO, PlantKit.GREEN, Vector3.ZERO, 24)
	for i: int in 4:
		var a := PI / 4.0 + i * PI / 2.0
		made.cylinder(0.018, 0.03, Vector3(sin(a) * 0.15, 0.09, cos(a) * 0.15), PlantKit.STEEL, Vector3.ZERO, 6)
	# The gearbox, and the post that holds the gauge.
	made.rounded(Vector3(0.24, 0.26, 0.2), 0.05, Vector3(0, 1.1, 0), PlantKit.GREEN)
	made.lathe([Vector2(0.08, 0), Vector2(0.08, 0.03), Vector2(0.045, 0.05), Vector2(0.045, 0.1)], Vector3(0, 1.16, 0.14), PlantKit.BRASS, Vector3(90, 0, 0), 18)
	made.cylinder(0.022, 0.3, Vector3(0, 1.32, 0), PlantKit.BRASS)
	made.cylinder(0.175, 0.05, GAUGE - Vector3(0, 0, 0.03), PlantKit.BLACK, Vector3(90, 0, 0), 28)
	# The test cock, with its pipe down through the walk.
	made.tube([Vector3(0.12, 1.16, 0), Vector3(0.3, 1.16, 0), Vector3(0.3, 0.02, 0)], 0.018, "#9a5a35 r0.35 m0.7", 10)
	made.cylinder(0.04, 0.09, Vector3(0.3, 1.16, 0.0), PlantKit.BRASS, Vector3(90, 0, 0), 14)
	made.cylinder(0.045, 0.03, Vector3(0.3, 0.02, 0), PlantKit.BRASS, Vector3.ZERO, 14)
	# Its plate.
	made.rounded(Vector3(0.36, 0.2, 0.016), 0.006, Vector3(0, 0.78, 0.075), PlantKit.BRASS)
	made.box(Vector3(0.33, 0.17, 0.004), Vector3(0, 0.78, 0.0845), PlantKit.BLACK)
	made.text("SAFETY VALVE No. %d" % number, 0.034, Vector3(0, 0.82, 0.088), "#e2c98c r0.5", "deco")
	made.text("SET TO LIFT AT 170 LB", 0.026, Vector3(0, 0.76, 0.088), "#e2c98c r0.5", "sign")
	made.text("SEAL WHEN SET", 0.02, Vector3(0, 0.72, 0.088), "#e2c98c r0.5", "sign")
	part(made.build(), Vector3.ZERO)
	_gauge = PlantKit.dial(self, GAUGE, 0.17, "BOILER %d" % number, [0, 50, 100, 150, 200])
	# The red line at 170, and a loose red hand that stays where the valve lifted.
	var turn := PlantDial.SWEEP * (1.0 - 2.0 * RIGHT / FULL_SCALE)
	var mark := BowlingAssembly.new()
	mark.box(Vector3(0.007, 0.05, 0.002), Vector3(0, 0.148, 0.0455), "#b3201a r0.5")
	part(mark.build(), GAUGE).rotation.z = turn
	_last = pivot(GAUGE)
	var hand := BowlingAssembly.new()
	hand.box(Vector3(0.004, 0.1, 0.002), Vector3(0, 0.055, 0.0515), "#b3201a r0.5")
	hand.box(Vector3(0.018, 0.01, 0.002), Vector3(0, 0.1, 0.0515), "#b3201a r0.5")
	part(hand.build(), Vector3.ZERO, _last)
	_turn_last(0.0)
	_wheel = pivot(WHEEL)
	var rim := BowlingAssembly.new()
	var ring: Array[Vector3] = []
	for i: int in 25:
		ring.append(Vector3(cos(TAU * i / 24.0), sin(TAU * i / 24.0), 0) * 0.15)
	rim.tube(ring, 0.013, "#8c1d14 r0.35")
	for i: int in 3:
		rim.box(Vector3(0.29, 0.02, 0.013), Vector3.ZERO, "#8c1d14 r0.35", Vector3(0, 0, i * 60))
	rim.cylinder(0.03, 0.05, Vector3.ZERO, PlantKit.BRASS, Vector3(90, 0, 0), 14)
	rim.cylinder(0.012, 0.07, Vector3(0, 0.15, 0.035), PlantKit.BLACK, Vector3(90, 0, 0), 10)
	part(rim.build(), Vector3.ZERO, _wheel)
	_lever = pivot(LEVER)
	var bar := BowlingAssembly.new()
	bar.tube([Vector3(0, 0, 0), Vector3(0, 0.05, 0.03), Vector3(0, 0.18, 0.03)], 0.009, PlantKit.STEEL)
	bar.ball(Vector3(0.034, 0.06, 0.034), Vector3(0, 0.2, 0.03), PlantKit.BLACK)
	part(bar.build(), Vector3.ZERO, _lever)
	_seal = pivot(Vector3(-0.1, 1.05, 0.12))
	var tag := BowlingAssembly.new()
	tag.tube([Vector3(0.05, 0.05, 0.0), Vector3(0.02, -0.02, 0.02), Vector3(0, -0.06, 0.012), Vector3(-0.02, 0.0, 0.015), Vector3(0.05, 0.05, 0.0)], 0.0025, "#8b8e8e r0.4 m0.6", 5)
	tag.cylinder(0.024, 0.012, Vector3(0, -0.075, 0.012), "#8d9296 r0.45 m0.6", Vector3(90, 0, 0), 16)
	tag.text("OK", 0.018, Vector3(0, -0.075, 0.019), "#2e3132 r0.6", "sign")
	part(tag.build(), Vector3.ZERO, _seal)


## The valve itself stands on the boiler, out over the well.
func _build_valve() -> void:
	var made := BowlingAssembly.new()
	var at := Vector3(0, 0.4, -3.48)
	made.lathe([Vector2(0, 0), Vector2(0.21, 0), Vector2(0.21, 0.1), Vector2(0.12, 0.13), Vector2(0.12, 0.2), Vector2(0.18, 0.26), Vector2(0.19, 0.44), Vector2(0.15, 0.5), Vector2(0, 0.5)], at, PlantKit.BRASS, Vector3.ZERO, 26)
	for i: int in 8:
		made.cylinder(0.018, 0.03, at + Vector3(sin(TAU * i / 8.0) * 0.17, 0.115, cos(TAU * i / 8.0) * 0.17), PlantKit.STEEL, Vector3.ZERO, 6)
	# Two pillars and a bridge hold the spring down.
	for x: float in [-0.13, 0.13]:
		made.cylinder(0.018, 0.36, at + Vector3(x, 0.66, 0), PlantKit.STEEL, Vector3.ZERO, 10)
	made.rounded(Vector3(0.36, 0.09, 0.14), 0.03, at + Vector3(0, 0.78, 0), PlantKit.GREEN)
	var coil: Array[Vector3] = []
	for i: int in 61:
		var a := TAU * i / 12.0
		coil.append(at + Vector3(cos(a) * 0.075, 0.51 + 0.22 * i / 60.0, sin(a) * 0.075))
	made.tube(coil, 0.013, "#c9ccca r0.25 m0.8", 6)
	# The escape pipe. All the steam leaves here.
	made.tube([at + Vector3(0, 0.35, -0.15), at + Vector3(0, 0.35, -0.38), at + Vector3(0, 0.44, -0.47), VENT - Vector3(0, 0.1, 0)], 0.1, "#9a5a35 r0.35 m0.7", 16)
	made.cylinder(0.14, 0.04, at + Vector3(0, 0.35, -0.24), PlantKit.BRASS, Vector3(90, 0, 0), 18)
	made.lathe([Vector2(0.09, 0), Vector2(0.115, 0), Vector2(0.115, 0.05), Vector2(0.15, 0.14), Vector2(0.14, 0.14), Vector2(0.09, 0.02)], VENT - Vector3(0, 0.14, 0), PlantKit.BRASS)
	# Bearings for the long rod, by the railing.
	made.box(Vector3(0.05, 0.12, 0.04), Vector3(0, 1.12, -0.28), PlantKit.BLACK)
	made.cylinder(0.034, 0.06, Vector3(0, 1.16, -0.28), PlantKit.BRASS, Vector3(90, 0, 0), 12)
	part(made.build(), Vector3.ZERO)
	_rod = pivot(Vector3(0, 1.16, 0))
	var rod := BowlingAssembly.new()
	rod.cylinder(0.014, 3.3, Vector3(0, 0, -1.72), PlantKit.STEEL, Vector3(90, 0, 0), 10)
	rod.cylinder(0.03, 0.12, Vector3(0, 0, -1.7), PlantKit.BRASS, Vector3(90, 0, 0), 6)
	part(rod.build(), Vector3.ZERO, _rod)
	_spindle = pivot(Vector3(0, 1.14, -3.48))
	var top := BowlingAssembly.new()
	top.cylinder(0.02, 0.2, Vector3(0, 0.1, 0), PlantKit.STEEL)
	top.lathe([Vector2(0.05, 0), Vector2(0.06, 0.02), Vector2(0.05, 0.06), Vector2(0, 0.075)], Vector3(0, 0.16, 0), "#b3201a r0.4", Vector3.ZERO, 16)
	part(top.build(), Vector3.ZERO, _spindle)
	_plume = PlantKit.steam(self, VENT, Vector3.UP, 110, 9.0)
	_plume.mesh = _great_puff(_plume.mesh)
	_plume.lifetime = 1.5
	_plume.spread = 7.0
	_plume.damping_min = 2.0
	_plume.damping_max = 5.0
	_plume.scale_amount_min = 4.0
	_plume.scale_amount_max = 9.5
	_plume.color = Color(1, 1, 1, 0.75)
	_plume.visibility_range_end = 0.0
	_wisp = PlantKit.steam(self, VENT, Vector3.UP, 14, 1.2)
	_roar = loop("loop_plant_blowoff", VENT, 0.0, 80.0)
	_roar.unit_size = 7.0
	_hiss = loop("loop_plant_steam", VENT, -20.0, 20.0)


## The puff that all steam here is made of, but one that can grow.
static func _great_puff(small: Mesh) -> Mesh:
	if _puff == null:
		_puff = small.duplicate() as Mesh
		var look := (_puff as QuadMesh).material.duplicate() as StandardMaterial3D
		look.billboard_keep_scale = true
		(_puff as QuadMesh).material = look
	return _puff


func _on_began() -> void:
	lifted = 0.0
	_turn_last(0.0)


func _turn_last(value: float) -> void:
	_last.rotation.z = PlantDial.SWEEP * (1.0 - 2.0 * value / FULL_SCALE)


func _process(delta: float) -> void:
	if not _station.in_use() and not blowing and extra == 0.0 and pounds() < lifts_at - 6.0 and not PlantKit.is_near(self, 30.0):
		return
	_test(delta)
	_blow(delta)
	_gauge.follow(pounds() / FULL_SCALE, delta * 3.0, 0.002 if not blowing else 0.006)
	_spindle.position.y = lerpf(_spindle.position.y, 1.2 if blowing else 1.14, 1.0 - exp(-20.0 * delta))
	# Just before it lifts, a valve lets a little steam by. It can be heard.
	var near := 0.0 if blowing else clampf(1.0 - (lifts_at - pounds()) / 5.0, 0.0, 1.0)
	_wisp.emitting = near > 0.05
	if (near > 0.05) != _hiss.playing:
		_hiss.playing = near > 0.05
	_hiss.volume_db = lerpf(-26.0, -7.0, near)
	_hiss.pitch_scale = 0.8 + 0.4 * near


func _test(delta: float) -> void:
	var raising := _station.is_held() and not blowing
	_lever.rotation.x = lerpf(_lever.rotation.x, 1.1 if _station.is_held() else 0.0, 1.0 - exp(-12.0 * delta))
	if raising:
		extra = minf(extra + RAISING * delta, TEST_MOST)
	else:
		extra = maxf(extra - (13.0 if blowing else 5.0) * delta, 0.0)
	if not _station.in_use():
		return
	var way := _station.stick().x
	if absf(way) < 0.2:
		return
	var before := lifts_at
	lifts_at = clampf(lifts_at + way * TURNING * delta, LOOSEST, TIGHTEST)
	_wheel.rotation.z -= (lifts_at - before) * 0.7
	_rod.rotation.z = _wheel.rotation.z
	if sealed and lifts_at != before:
		sealed = false
		_show_seal()
	if roundi(lifts_at) != _clicked:
		_clicked = roundi(lifts_at)
		sound("plant_tick", WHEEL, -8.0, 0.7 + (lifts_at - LOOSEST) * 0.008)


func _blow(delta: float) -> void:
	if not blowing:
		if pounds() < lifts_at:
			_late = -1.0
			return
		if not _station.in_use():
			# Five valves set alike go one after another along the hall.
			_late = 0.28 * number if _late < 0.0 else _late - delta
			if _late > 0.0:
				return
		_lift()
		return
	_since += delta
	_lift_loose_things(delta)
	if not _station.in_use() and _since > 1.6:
		_works.pressure = maxf(_works.pressure - delta * 0.02, 0.0)
	if pounds() < lifts_at - DROP or (_station.in_use() and extra <= 0.0 and _since > 1.6):
		blowing = false
		_plume.emitting = false
		_roar.stop()
		sound("plant_reseat", VENT, 2.0, randf_range(0.95, 1.05))


func _lift() -> void:
	blowing = true
	_since = 0.0
	_plume.emitting = true
	_roar.pitch_scale = 0.9 + 0.05 * number
	_roar.play(randf() * 3.0)
	sound("plant_pop", VENT, 5.0, 0.9 + 0.05 * number)
	fact("plant_safety_valve")
	if not _station.in_use():
		return
	lifted = pounds()
	_turn_last(lifted)
	if absf(lifted - RIGHT) <= CLOSE_TO:
		if not sealed:
			sealed = true
			_show_seal()
			sound("plant_punch", WHEEL, -4.0)
			fact("plant_safety_sealed")
		_station.say_hint("It lifted at %d pounds. The valve is set and sealed.      [Esc]  Step back" % roundi(lifted))
	else:
		_station.say_hint("It lifted at %d pounds. It should lift at 170.      [A]  Looser   [D]  Tighter" % roundi(lifted))


## Whatever is thrown into the steam goes up with it.
func _lift_loose_things(delta: float) -> void:
	var mouth := to_global(VENT)
	for node: Node in get_tree().get_nodes_in_group(&"loose_things"):
		var thing := node as RigidBody3D
		var gap := thing.global_position - mouth
		if gap.y > -0.6 and gap.y < 4.2 and Vector2(gap.x, gap.z).length() < 0.5:
			thing.sleeping = false
			thing.linear_velocity += Vector3(-gap.x * 6.0, 34.0 * (1.0 - gap.y / 6.0), -gap.z * 6.0) * delta
			thing.angular_velocity += Vector3(3, 5, 2) * delta


func _show_seal() -> void:
	_seal.visible = sealed
