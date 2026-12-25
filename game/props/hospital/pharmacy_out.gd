class_name HospitalPharmacyOut
extends Prop
## Ten pigeonholes beside the hatch, one for each bed. A finished medicine stands in
## its patient's until the morning.

const WIDE := 0.21
const HIGH := 0.27
const LOW := 1.02

## Bed number, as text, to the medicine that stands there.
var out: Dictionary = {}

var _handles: Array[Interactable] = []
var _stood: Dictionary[String, Node3D] = {}
var _hospital: Hospital


func _ready() -> void:
	for bed: int in range(1, 11):
		var made := handle("", Vector3(WIDE - 0.01, HIGH - 0.01, 0.12), hole(bed) + Vector3(0, HIGH / 2.0, 0.06), _use.bind(bed))
		made.name = "Bed%d" % bed
		made.set_meta(&"bed", bed)
		_handles.append(made)
		var label := pivot(hole(bed) + Vector3(0, -0.012, 0.114))
		HospitalPharmacy.write_label(label, "BED %d" % bed, 0.012)
	FloorManager.when_complete(func() -> void:
		_hospital = Hospital.of(self)
		if _hospital != null:
			_hospital.restored.connect(_recall)
			_recall())


static func hole(bed: int) -> Vector3:
	return Vector3(((bed - 1) % 5 - 2) * 0.21, 1.02 + (0.3 if bed <= 5 else 0.0), 0.0)


func _recall() -> void:
	var kept: Dictionary = _hospital.memory.get("pharmacy_out", {})
	out = kept.duplicate()
	for bed: String in _stood.keys():
		_stood[bed].queue_free()
	_stood.clear()
	for bed: String in out:
		_stand(int(bed), String(out[bed]))


func _stand(bed: int, id: String) -> void:
	var made := HospitalThings.make("hospital_medicine:" + id)
	add_child(made)
	made.position = hole(bed) + Vector3(0, 0.004, 0.03)
	made.scale = Vector3.ONE * 1.15
	Blocks.light_from_probes(made)
	_stood[str(bed)] = made


func _wants(bed: int) -> String:
	if bed == 7 and _hospital != null:
		return HospitalPharmacy.visitors_own(_hospital)
	return String(Hospital.patient(Hospital.in_bed(bed)).get("medicine", ""))


func _use(player: Player, bed: int) -> void:
	var held := Hands.of(player).item
	var id := HospitalThings.carried(self, "hospital_medicine")
	if out.has(str(bed)):
		if held != null:
			Captions.say(self, "The medicine for bed %d is already here." % bed)
			return
		var back := HospitalThings.make("hospital_medicine:" + String(out[str(bed)]))
		Hands.of(player).take(back)
		_stood[str(bed)].queue_free()
		_stood.erase(str(bed))
		out.erase(str(bed))
		_keep()
		return
	if bed == 9:
		Captions.say(self, "Nothing is ordered for bed 9.")
		return
	if id.is_empty():
		Captions.say(self, "%s: %s. It has not been made up." % [Hospital.patient(Hospital.in_bed(bed)).name, String(Hospital.medicine(_wants(bed)).name).to_lower()])
		return
	if _wants(bed) != id:
		Captions.say(self, "That is not the medicine ordered for bed %d." % bed)
		return
	Hands.of(player).discard()
	out[str(bed)] = id
	_stand(bed, id)
	_keep()
	sound("hospital_pharmacy_set", hole(bed), -4.0)
	sound("desk_bell", Vector3(0, 1.1, 0), -14.0, 1.25)
	if _full():
		Captions.say(self, "All the ward's prescriptions are filled.")
		if _hospital != null:
			_hospital.remark("Filled all the ward's prescriptions.")
			_hospital.page("hospital_pharmacy/all_out")
	else:
		Captions.say(self, "Bed %d. %s" % [bed, Hospital.medicine(id).directions])


func _full() -> bool:
	for bed: int in range(1, 11):
		if bed != 7 and bed != 9 and not out.has(str(bed)):
			return false
	return true


func _keep() -> void:
	if _hospital != null:
		_hospital.memory["pharmacy_out"] = out.duplicate()


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.target == null or player.target.get_parent() != self:
		return
	var bed := int(player.target.get_meta(&"bed"))
	var id := HospitalThings.carried(self, "hospital_medicine")
	if out.has(str(bed)):
		player.target.prompt = "Take back the " + String(Hospital.medicine(String(out[str(bed)])).name).to_lower()
	elif not id.is_empty() and _wants(bed) == id:
		player.target.prompt = "Leave it for bed %d" % bed
	else:
		player.target.prompt = "Bed %d" % bed
