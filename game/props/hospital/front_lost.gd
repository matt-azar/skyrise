class_name HospitalFrontLost
extends Prop
## Lost property, behind the desk. What goes down the laundry chute turns up here,
## and so does whatever was left in the elevator.

const GROUP := &"hospital_front_lost"
const FOUND: Array[Array] = [
	["One mitten", "Child's, left. The right one was handed in on 14.", "#17307f r1", Vector3(0.09, 0.03, 0.13)],
	["Room key", "2508. No room here has that many numbers.", "#b58a3e r0.32 m0.85", Vector3(0.03, 0.006, 0.08)],
	["Harmonica", "In B flat. Bed 6 has asked after it.", "#b9bcbc r0.28 m0.85", Vector3(0.11, 0.024, 0.028)],
	["Alarm clock", "Set for five. It has never gone off.", "#5a1a14 r0.3", Vector3(0.08, 0.09, 0.04)],
]
const BRASS_LETTERS := "#e2b65a r0.4"

var _lid: Node3D
var _tween: Tween
var _kept: Array[Held] = []
var _next := 0


func _ready() -> void:
	add_to_group(GROUP)
	_lid = pivot(Vector3(-0.29, 0.21, 0.245))
	rounded(Vector3(0.58, 0.38, 0.018), 0.005, Vector3(0.29, 0, 0), HospitalFront.BIRCH, _lid)
	rounded(Vector3(0.34, 0.06, 0.004), 0.002, Vector3(0.29, 0.08, 0.011), HospitalFront.COBALT, _lid)
	words("LOST PROPERTY", 0.03, Vector3(0.29, 0.08, 0.0135), Color("ece9de"), "sign", _lid)
	ball(0.012, Vector3(0.54, 0, 0.018), HospitalFront.STEEL, _lid)
	handle("Look in lost property", Vector3(0.6, 0.4, 0.1), Vector3(0, 0.21, 0.22), _use)


## Something fell down the chute.
func receive(held: Held) -> void:
	_kept.append(held)


func _use(player: Player) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_lid, "rotation:y", -1.9, 0.35)
	_tween.tween_interval(1.6)
	_tween.tween_property(_lid, "rotation:y", 0.0, 0.4)
	sound("cupboard_open", Vector3(0, 0.2, 0.2), -10.0)
	var hands := Hands.of(player)
	if hands.item != null and String(hands.item.id).begins_with("hospital_front_lost"):
		hands.discard()
		Captions.say(self, "Lost again, but tidily.")
		return
	if not _kept.is_empty():
		var held: Held = _kept.pop_front()
		hands.take(held)
		Captions.say(self, "It came down the chute. This is where the chute goes.")
		return
	hands.take(_thing(FOUND[_next % FOUND.size()], _next % FOUND.size()))
	Captions.say(self, FOUND[_next % FOUND.size()][1])
	_next += 1


func _thing(about: Array, i: int) -> Held:
	var size: Vector3 = about[3]
	var held := Held.new(StringName("hospital_front_lost:%d" % i), about[0], size)
	var made := BowlingAssembly.new()
	var paint: String = about[2]
	match i:
		0:
			made.rounded(size, 0.014, Vector3(0, 0.016, 0), paint)
			made.rounded(Vector3(0.035, 0.026, 0.06), 0.012, Vector3(0.055, 0.016, 0.015), paint, Vector3(0, -30, 0))
			made.rounded(Vector3(0.094, 0.034, 0.03), 0.012, Vector3(0, 0.017, 0.06), "#ece9de r1")
		1:
			made.tube([Vector3(0, 0.004, 0.035), Vector3(0, 0.004, -0.035)], 0.003, paint)
			made.box(Vector3(0.014, 0.004, 0.006), Vector3(0.007, 0.004, -0.032), paint)
			made.box(Vector3(0.01, 0.004, 0.005), Vector3(0.006, 0.004, -0.022), paint)
			made.rounded(Vector3(0.036, 0.005, 0.05), 0.002, Vector3(0, 0.004, 0.055), HospitalFront.LEATHER)
			made.text("2508", 0.013, Vector3(0, 0.0072, 0.055), BRASS_LETTERS, "sign", Vector3(-90, 0, 0))
		2:
			made.rounded(size, 0.005, Vector3(0, 0.012, 0), paint)
			for hole: int in 10:
				made.box(Vector3(0.006, 0.008, 0.002), Vector3(-0.045 + hole * 0.01, 0.012, 0.0142), HospitalFront.BLACK)
		_:
			made.cylinder(0.038, 0.034, Vector3(0, 0.045, 0), paint, Vector3(90, 0, 0), 24)
			made.cylinder(0.033, 0.002, Vector3(0, 0.045, 0.0175), "#f2eee0 r0.5", Vector3(90, 0, 0), 24)
			made.box(Vector3(0.002, 0.026, 0.001), Vector3(0, 0.055, 0.0195), HospitalFront.BLACK)
			made.box(Vector3(0.002, 0.018, 0.001), Vector3(-0.006, 0.0385, 0.0195), HospitalFront.BLACK, Vector3(0, 0, -36))
			for side: float in [-1.0, 1.0]:
				made.ball(Vector3.ONE * 0.024, Vector3(side * 0.02, 0.084, 0), HospitalFront.STEEL)
				made.tube([Vector3(side * 0.022, 0.012, 0), Vector3(side * 0.03, 0, 0)], 0.003, HospitalFront.STEEL)
	HospitalFront.still(held, made)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.7, 0.3, 0)), Vector3(0.17, -0.2, -0.4))
	return held


func _exit_tree() -> void:
	for held: Held in _kept:
		held.queue_free()
	_kept.clear()
