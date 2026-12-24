class_name HospitalFrontChute
extends Prop
## The laundry chute in the passage. It takes whatever is carried, and what isn't
## laundry comes out in the lost property at the front desk.

const EMPTY: Array[String] = ["Dark, and warm air, and soap.", "A long way down, somebody is folding.", "It says \"laundry\" back, a little later."]

var _flap: Node3D
var _tween: Tween
var _listened := 0


func _ready() -> void:
	_flap = pivot(Vector3(0, 1.06, 0.052))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.5, 0.5, 0.018), 0.008, Vector3(0, 0.25, 0), HospitalFront.STEEL)
	made.tube([Vector3(-0.11, 0.43, 0.008), Vector3(-0.11, 0.43, 0.04), Vector3(0.11, 0.43, 0.04), Vector3(0.11, 0.43, 0.008)], 0.008, HospitalFront.STEEL)
	for x: float in [-0.225, 0.225]:
		for y: float in [0.03, 0.47]:
			made.ball(Vector3(0.018, 0.018, 0.01), Vector3(x, y, 0.01), HospitalFront.STEEL, Vector3.ZERO, 8)
	HospitalFront.still(_flap, made)
	words("LAUNDRY", 0.05, Vector3(0, 1.7175, 0.0205), Color("ece9de"), "sign")
	handle("Laundry chute", Vector3(0.54, 0.54, 0.14), Vector3(0, 1.31, 0.08), _use)
	Hospital.listen_to(self, "", "A long way down, somebody is humming in time with the machines.")


func _use(player: Player) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_flap, "rotation:x", 0.95, 0.22)
	_tween.tween_interval(0.5)
	_tween.tween_property(_flap, "rotation:x", 0.0, 0.25)
	sound("hotel_hatch", _flap.position, -10.0, 1.2)
	var hands := Hands.of(player)
	if hands.item == null:
		Captions.say(self, EMPTY[_listened % EMPTY.size()])
		_listened += 1
		return
	var held := hands.give()
	sound("hotel_chute", _flap.position, -6.0)
	if String(held.id).begins_with("hospital_front_sheet"):
		held.queue_free()
		Captions.say(self, "Down it goes. It will be back, folded.")
		return
	Captions.say(self, "That was not laundry. Lost property has it by now.")
	var lost := get_tree().get_first_node_in_group(HospitalFrontLost.GROUP) as HospitalFrontLost
	if lost != null:
		lost.receive(held)
	else:
		held.queue_free()
