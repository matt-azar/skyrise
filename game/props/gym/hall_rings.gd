class_name GymHallRings
extends GymHallRig
## The still rings, on long cables from the ceiling. Hang and swing, or press up
## above them and hold. Now and then they are not still when somebody comes in.

const TOP := 7.55
const RING_Y := 2.6
const CABLE := TOP - RING_Y
const REACH_DOWN := 0.62 # From the rings to the eyes.
const FARTHEST := 0.42

var angle := 0.0
var speed := 0.0
var lift := 0.0 ## 0 hanging under the rings, 1 held up above them.
var held := 0.0

var _hung: Node3D
var _pushed := 9.0
var _wants_up := false
var _told := false


func _ready() -> void:
	_hung = pivot(Vector3(0, TOP, 0))
	for side: float in [-1.0, 1.0]:
		var x := side * 0.25
		cylinder(0.005, CABLE - 0.75, Vector3(x, -(CABLE - 0.75) / 2.0, 0), "chrome", _hung).visibility_range_end = 0.0
		cylinder(0.014, 0.05, Vector3(x, -CABLE + 0.74, 0), "chrome", _hung)
		box(Vector3(0.03, 0.62, 0.005), Vector3(x, -CABLE + 0.42, 0), "#f1ece0 r0.8", _hung)
		var hoop: Array[Vector3] = []
		for i: int in 25:
			hoop.append(Vector3(0, sin(TAU * i / 24.0), cos(TAU * i / 24.0)) * 0.105 + Vector3(x, -CABLE, 0))
		tube(hoop, 0.014, "maple", _hung).rotation.y = 0.0
	open_desk("Take the rings", "[Space]  Swing     [W]  Press up     [Q]  Let go", Vector3(0.9, 0.9, 0.6), Vector3(0, 1.95, 0.05),
			Vector3(0, 2.0, 0), Vector3(0, 2.0, -1))
	desk.prompt = "Take the rings"
	if randf() < 0.6: # Nobody is here. Somebody was.
		speed = 0.11
		set_process(true)


func is_restless() -> bool:
	return absf(angle) > 0.0015 or absf(speed) > 0.002


func _mount() -> void:
	lift = 0.0
	held = 0.0
	_wants_up = false
	sound("gym_hall_grab", Vector3(0, RING_Y, 0), -8.0)


func _key(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		var at := eyes().origin
		sound("gym_hall_mat", Vector3(at.x, 0, at.z), -8.0)
		if held > 3.0 or absf(angle) > 0.2:
			judged(6.0 + minf(held, 10.0) * 0.3 + absf(angle) * 2.0)
		set_down(Vector3(0, 0.05, at.z), Vector3.FORWARD)
		speed *= 0.6
		desk.leave()
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		push()
	elif event.is_action_pressed(&"forward"):
		_wants_up = true
		held = 0.0
		sound("gym_hall_strap", Vector3(0, RING_Y, 0), -10.0)
	elif event.is_action_pressed(&"back"):
		_wants_up = false


func push() -> void:
	if _pushed < 0.6:
		return
	_pushed = 0.0
	var share := clampf(1.2 - absf(angle) / FARTHEST, 0.0, 1.0)
	speed += (1.0 if speed >= 0.0 else -1.0) * 0.17 * share
	sound("gym_hall_whoosh", eyes().origin, -20.0 + 8.0 * share, 0.7)


func _ride(delta: float) -> void:
	_pushed += delta
	var before := speed
	speed += (-9.8 / (CABLE + 0.7) * sin(angle) - speed * (0.05 if riding() else 0.012)) * delta
	angle += speed * delta
	if absf(angle) > FARTHEST:
		angle = clampf(angle, -FARTHEST, FARTHEST)
		speed = 0.0
	_hung.rotation.x = angle
	if signf(before) != signf(speed) and absf(angle) > 0.02:
		sound("gym_hall_strap", Vector3(0, TOP, 0), -26.0 + 30.0 * absf(angle), 0.75 if angle > 0.0 else 0.82)
	if riding():
		lift = move_toward(lift, 1.0 if _wants_up else 0.0, delta / 0.9)
		if lift >= 1.0:
			var was := floori(held)
			held += delta
			if floori(held) > was and floori(held) in [3, 5, 10, 20, 30]:
				desk.say_hint("Held %d seconds" % floori(held))
				if held >= 10.0:
					fact("gym_rings_held")
			if held > 34.0:
				_wants_up = false
		var shake := Vector3(sin(held * 27.0), sin(held * 33.0), 0) * 0.0006 * minf(held, 20.0) * lift
		var down := CABLE + lerpf(REACH_DOWN, -0.52, smoothstep(0.0, 1.0, lift))
		var eye := Vector3(0, TOP, 0) + Vector3(0, -cos(angle), -sin(angle)) * down + Vector3(0, 0, 0.22 * sin(lift * PI))
		see(eye + shake, Basis(Vector3.RIGHT, angle * 1.2 - 0.25 * sin(lift * PI)))
	elif not is_restless():
		set_process(false)
