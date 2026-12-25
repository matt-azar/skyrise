class_name LabPhysicsGenerator
extends Prop
## The spark generator. A belt carries charge up to the dome until the air between it
## and the grounded ball gives way, at about 30,000 volts for each centimeter. A wide
## gap means fewer and larger sparks.

const DOME := Vector3(0, 1.86, 0)
const DOME_SIZE := 0.37
const BALL := 0.09
const MOST := 400.0 # Kilovolts.
const AIR := 30.0 # Kilovolts for each centimeter.
const GAP := Vector2(2.0, 13.0) # Centimeters.
const STRIPS := 9

var motor := 0.0 # The switch, 0 to 1.
var charge := 0.0 # Kilovolts.
var gap := 5.0
var sparks := 0

var _station: PropStation
var _needle: Node3D
var _amps: Node3D
var _arm: Node3D
var _ball_at := Vector3.ZERO
var _arc: HauntedArc
var _flash: OmniLight3D
var _belt: AudioStreamPlayer3D
var _strips: Array[Node3D] = []
var _tube: StandardMaterial3D
var _wanted := 150.0
var _arc_left := 0.0
var _droop := 0.0
var _clock := 0.0
var _lever: Node3D


func _ready() -> void:
	remember()
	_arm = pivot(Vector3.ZERO) # Slides out along +X.
	ball(BALL, Vector3(0, DOME.y, 0), "#b9bcbd r0.12 m1", _arm)
	cylinder(0.016, 0.36, Vector3(0.24, DOME.y, 0), "#7f8486 r0.3 m0.9", _arm).rotation.z = PI / 2.0
	_arc = HauntedArc.add_to(self, DOME, DOME + Vector3.RIGHT, 0.011)
	_arc.wander = 0.16
	_flash = lamp(DOME + Vector3(0.6, 0.2, 0.3), Color("b8ccff"), 0.0, 7.0)
	_flash.visible = false
	for i: int in STRIPS: # Paper strips that would like to be further from one another.
		var a := TAU * i / STRIPS
		var root := pivot(DOME + Vector3(cos(a) * 0.05, DOME_SIZE * 0.99, sin(a) * 0.05))
		root.rotation.y = -a
		var strip := pivot(Vector3.ZERO, root)
		var paper := box(Vector3(0.2, 0.001, 0.012), Vector3(0.1, 0, 0), "#e6dfc9 r0.9", strip)
		paper.visibility_range_end = 9.0
		_strips.append(strip)
	# A lamp tube leaning on the rail with no wires. It lights when the dome is charged.
	_tube = StandardMaterial3D.new()
	_tube.albedo_color = Color("dfe3dc")
	_tube.roughness = 0.2
	_tube.emission_enabled = true
	_tube.emission = Color("c8dcff")
	_tube.emission_energy_multiplier = 0.0
	var glass := cylinder(0.019, 0.88, Vector3(-0.62, 0.62, 0.56), "#dfe3dc r0.2")
	glass.material_override = _tube
	glass.rotation = Vector3(0.12, 0, 0.1)
	var panel := pivot(Vector3(0, 1.0, 1.0))
	panel.rotation.x = -0.75
	_needle = LabPhysicsKit.dial(self, "kilovolts", 0.09, Vector3(-0.13, 0.0, 0.028), panel)
	_amps = LabPhysicsKit.dial(self, "volts", 0.06, Vector3(0.05, 0.02, 0.028), panel)
	_lever = pivot(Vector3(0.17, -0.02, 0.03), panel)
	box(Vector3(0.016, 0.075, 0.016), Vector3(0, 0.035, 0), "#17130f r0.3", _lever)
	LabPhysicsKit.label(self, "BELT", 0.018, Vector3(0.17, -0.065, 0.029), panel)
	_station = station("Run the spark generator", "[W] [S]  Belt speed      [A] [D]  Move the ball      [Esc]  Step back",
			Vector3(0.62, 0.55, 0.3), Vector3(0, 1.0, 1.06), Vector3(-0.1, 1.72, 1.62), DOME + Vector3(0.2, -0.22, 0))
	_station.began.connect(func() -> void: set_process(true))
	_belt = loop("loop_lab_physics_belt", Vector3(0, 0.8, 0), -60.0, 16.0)
	_show()
	set_process(false)


func capture() -> Variant:
	return {"gap": gap, "sparks": sparks}


func restore(state: Variant) -> void:
	gap = clampf(float((state as Dictionary).get("gap", gap)), GAP.x, GAP.y)
	sparks = int((state as Dictionary).get("sparks", 0))
	_show()


func _process(delta: float) -> void:
	_clock += delta
	if _station.in_use():
		var stick := _station.stick()
		if stick.y != 0.0:
			motor = clampf(motor - stick.y * delta * 0.7, 0.0, 1.0)
		if stick.x != 0.0:
			gap = clampf(gap + stick.x * delta * 4.0, GAP.x, GAP.y)
	elif motor > 0.0 and not LabPhysicsKit.is_near(self, 8.0):
		motor = 0.0
	# The belt brings charge steadily, and the damp air takes more away the more there is.
	charge = maxf(charge + (motor * 190.0 - charge * 0.42 - 3.0) * delta, 0.0)
	if charge >= _wanted:
		_spark()
	_arc_left -= delta
	_arc.on = _arc_left > 0.0
	_flash.light_energy = maxf(_flash.light_energy - delta * 26.0, 0.0)
	_flash.visible = _flash.light_energy > 0.0
	_show()
	var turning := motor > 0.02
	if turning and not _belt.playing:
		_belt.play()
	_belt.volume_db = lerpf(-32.0, -10.0, sqrt(motor))
	_belt.pitch_scale = 0.5 + 0.6 * motor
	if not turning:
		_belt.stop()
		if charge == 0.0 and _arc_left <= 0.0 and not _station.in_use():
			set_process(false)


## For pictures: a spark that lasts.
func demo() -> void:
	motor = 0.55
	gap = 9.0
	charge = 260.0
	set_process(true)
	_spark()
	_arc_left = 60.0
	charge = 220.0


func _spark() -> void:
	sparks += 1
	var strong := clampf(charge / MOST, 0.1, 1.0)
	charge *= 0.06
	_wanted = gap * AIR * randf_range(0.92, 1.06)
	_arc.width = 0.006 + 0.012 * strong
	_arc.draw_now()
	_arc_left = 0.05 + 0.09 * strong
	_flash.visible = true
	_flash.light_energy = 0.8 + 3.0 * strong
	if strong > 0.3:
		sound("lab_physics_spark", DOME, -16.0 + 14.0 * strong, 1.25 - 0.4 * strong)
	else:
		sound("lab_physics_spark_small", DOME, -14.0, randf_range(0.9, 1.15))


func _show() -> void:
	_ball_at = DOME + Vector3(DOME_SIZE + gap / 100.0 + BALL, 0, 0)
	_arm.position.x = _ball_at.x
	_arc.from = DOME + Vector3(DOME_SIZE * 0.995, 0.01, 0)
	_arc.to = _ball_at - Vector3(BALL, 0, 0)
	_wanted = clampf(_wanted, gap * AIR * 0.92, gap * AIR * 1.06)
	var part_of := charge / MOST
	LabPhysicsKit.point(_needle, part_of)
	LabPhysicsKit.point(_amps, motor * 0.8)
	_lever.rotation.x = lerpf(-0.5, 0.5, motor)
	_droop = lerpf(_droop, clampf(part_of * 1.9, 0.0, 1.0), 0.15)
	for i: int in STRIPS:
		_strips[i].rotation.z = lerpf(-1.25, 0.95, _droop) + (0.05 * sin(_clock * 9.0 + i * 2.0) * _droop)
	_tube.emission_energy_multiplier = 1.8 * clampf(part_of * 1.6 - 0.12, 0.0, 1.0) * (0.85 + 0.15 * sin(_clock * 47.0))
