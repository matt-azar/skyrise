class_name DinerYardSwings
extends Prop
## Two swings that must be pumped: lean back going forward and forward going back.
## Space jumps off, and the farthest jump is chalked on the frame. The frame stands
## along X, and riders face -Z.

const HOOK := 2.34
const SEAT := 0.5
const LONG := HOOK - SEAT
const PULL := 9.8
const PUMP := 0.95
const HIGHEST := 1.12 # Radians, where the chains go slack.
const FARTHEST := 2.1 # Meters, as there is a merry-go-round.

var angles: Array[float] = [0.0, 0.0]
var speeds: Array[float] = [0.0, 0.0]
var best := 0.0 # Feet.
var seats: Array[PierSeat] = []

var _hung: Array[Node3D] = []
var _chalk: Label3D


func _ready() -> void:
	remember()
	process_priority = -2
	for i: int in 2:
		var x := -0.6 + 1.2 * i
		var hung := pivot(Vector3(x, HOOK, 0))
		var made := BowlingAssembly.new()
		for side: float in [-1.0, 1.0]:
			for link: int in 23: # Chain: every other link lies across.
				var at := Vector3(side * 0.215, -0.04 - link * 0.0745, 0)
				made.rounded(Vector3(0.017, 0.082, 0.007) if link % 2 == 0 else Vector3(0.007, 0.082, 0.017), 0.003, at, "#8d9294 r0.4 m0.8")
			made.tube([Vector3(side * 0.215, -LONG + 0.09, 0), Vector3(side * 0.22, -LONG + 0.02, 0)], 0.007, DinerYard.RUST, 6)
		made.rounded(Vector3(0.48, 0.028, 0.19), 0.012, Vector3(0, -LONG, 0), "#7c5a3a r0.75")
		made.rounded(Vector3(0.3, 0.003, 0.15), 0.001, Vector3(0, -LONG + 0.014, 0), "#a08058 r0.55")
		part(made.build(), Vector3.ZERO, hung)
		_hung.append(hung)
		var seat := PierSeat.add(self, "Sit on the swing", "[W] [S]  Pump      [Space]  Jump off      [Esc]  Get off", Vector3(0.62, 1.1, 0.5), Vector3(x, 0.62, 0), hung, Vector3(0, -LONG + 0.76, -0.02))
		seat.name = "Swing%d" % (i + 1)
		seat.began.connect(func() -> void:
			speeds[i] += 0.35
			set_process(true))
		seat.pressed.connect(func(event: InputEvent) -> void:
			if event.is_action_pressed(&"fire") and not event.is_echo():
				jump(i))
		seats.append(seat)
	_chalk = words("", 0.09, Vector3(1.605, 1.32, -0.21), Color(0.94, 0.94, 0.9, 0.85), "hand")
	_chalk.rotation = Vector3(-0.36, PI / 2.0, 0)
	set_process(false)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	best = float(state)
	_write()


## Lets go of the chains. The faster it moves forward, the farther.
func jump(i: int) -> void:
	var rider := seats[i].player
	if rider == null:
		return
	var fast := speeds[i] * LONG
	if fast < 0.7:
		seats[i].leave()
		return
	var high := LONG * (1.0 - cos(angles[i])) + SEAT
	var up := fast * sin(maxf(angles[i], 0.0))
	var air := (up + sqrt(up * up + 2.0 * PULL * high)) / PULL
	var far := maxf(LONG * sin(angles[i]) + fast * cos(angles[i]) * air, 0.5)
	seats[i].leave()
	var land := to_global(Vector3(seats[i].position.x, 0.02, -minf(far, FARTHEST)))
	rider.place(land, global_rotation.y, rider.pitch)
	sound("diner_yard_sand", to_local(land), -6.0, 0.7)
	var feet := snappedf(far * 3.281, 0.1)
	if feet > best:
		best = feet
		_write()
		Captions.say(self, "%.1f feet. That goes on the post." % feet)
	else:
		Captions.say(self, "%.1f feet." % feet)
	fact("diner_swing_jump")


func _write() -> void:
	_chalk.text = "%.1f FT" % best if best > 0.0 else ""


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var is_moving := false
	for i: int in 2:
		var sitter := seats[i].player
		var before := speeds[i]
		speeds[i] -= PULL / LONG * sin(angles[i]) * delta
		if sitter != null:
			var lean := -seats[i].stick().y
			speeds[i] += lean * PUMP * delta * (0.35 + 0.65 * minf(absf(speeds[i]), 1.0))
			seats[i].view.position.z = lerpf(seats[i].view.position.z, -0.02 + 0.1 * lean, 1.0 - exp(-5.0 * delta))
		speeds[i] *= exp(-(0.06 if sitter != null else 0.22) * delta)
		angles[i] += speeds[i] * delta
		if absf(angles[i]) > HIGHEST: # The chains go slack, and catch.
			angles[i] = signf(angles[i]) * HIGHEST
			speeds[i] *= -0.35
			sound("diner_yard_seesaw", _hung[i].position, -16.0, 1.7)
		if signf(before) != signf(speeds[i]) and absf(angles[i]) > 0.09:
			sound("diner_yard_swing", _hung[i].position, -24.0 + 14.0 * minf(absf(angles[i]), 1.0), 0.93 + 0.13 * i)
		if sitter == null and absf(angles[i]) < 0.004 and absf(speeds[i]) < 0.006:
			angles[i] = 0.0
			speeds[i] = 0.0
		else:
			is_moving = true
		_hung[i].rotation.x = angles[i]
	if not is_moving:
		set_process(false)
