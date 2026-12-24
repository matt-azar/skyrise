class_name HospitalPharmacyCounter
extends Prop
## The moving parts of the dispensary counter in the hatch: a bell, a cash drawer, the
## spike with prescriptions waiting, and the clip that keeps the visitor's own. The
## pharmacy is at +Z and the lobby at -Z.

const TOP := 1.04
const BELL := Vector3(0.62, TOP, -0.18)
const SPIKE := Vector3(-0.42, TOP, 0.08)
const CLIP := Vector3(-0.72, TOP, 0.1)
const TILL := Vector3(0.45, 0.93, 0.16)

var taken := 0 ## How many slips have come off the spike.

var _spiked: Interactable
var _clip: Interactable
var _papers: Array[MeshInstance3D] = []
var _bell_top: MeshInstance3D
var _till: Node3D
var _till_handle: Interactable
var _is_open := false
var _rings := 0


func _ready() -> void:
	remember()
	# The bell
	part(HospitalPharmacy.joined({"#23211f r0.55 m0.3": [[Blocks.cylinder_mesh(Vector3(0.1, 0.014, 0.1), "#23211f r0.55 m0.3"), Vector3(0, 0.007, 0)]], HospitalPharmacy.BRASS: [[Shapes.lathe(PackedVector2Array([Vector2(0.044, 0), Vector2(0.042, 0.014), Vector2(0.028, 0.032), Vector2(0, 0.04)]), null, 24), Vector3(0, 0.016, 0)]]}), BELL)
	_bell_top = cylinder(0.006, 0.016, BELL + Vector3(0, 0.062, 0), HospitalPharmacy.BRASS)
	handle("Ring the bell", Vector3(0.14, 0.14, 0.14), BELL + Vector3(0, 0.06, 0), _ring).name = "Bell"
	# The spike
	cylinder(0.045, 0.014, SPIKE + Vector3(0, 0.007, 0), "#23211f r0.55 m0.3")
	cylinder(0.0018, 0.17, SPIKE + Vector3(0, 0.095, 0), "#b9bcbc r0.28 m0.85")
	for i: int in 6:
		var slip := box(Vector3(0.1, 0.0012, 0.13), SPIKE + Vector3(0.004 * sin(i * 2.0), 0.03 + i * 0.012, 0.004 * cos(i * 3.0)), "#ece4cc r0.9")
		slip.rotation = Vector3(0.05 * sin(i * 4.0), i * 0.5, 0.05 * cos(i * 5.0))
		_papers.append(slip)
	_spiked = handle("Take a prescription from the spike", Vector3(0.18, 0.22, 0.2), SPIKE + Vector3(0, 0.1, 0), _take)
	_spiked.name = "Spike"
	# The visitor's own
	var stand := pivot(CLIP)
	box(Vector3(0.13, 0.008, 0.05), Vector3(0, 0.004, 0), HospitalPharmacy.BRASS, stand)
	var card := pivot(Vector3(0, 0.095, 0), stand)
	card.rotation.x = -0.18
	box(Vector3(0.115, 0.17, 0.002), Vector3.ZERO, "#ece4cc r0.9", card)
	box(Vector3(0.05, 0.016, 0.01), Vector3(0, 0.085, 0.002), HospitalPharmacy.BRASS, card)
	words("Rx", 0.028, Vector3(-0.035, 0.05, 0.002), HospitalPharmacy.INK, "serif_italic", card)
	words("BED 7", 0.02, Vector3(0.012, 0.015, 0.002), Color("17307f"), "typed", card)
	words("for you", 0.022, Vector3(0, -0.035, 0.002), Color("25356b"), "hand", card)
	_clip = handle("Take your own prescription", Vector3(0.16, 0.24, 0.12), CLIP + Vector3(0, 0.11, 0.01), _take_own)
	_clip.name = "Clip"
	# The cash drawer
	_till = pivot(TILL)
	part(HospitalPharmacyContents.tray(Vector3(0.38, 0.07, 0.3)), Vector3(0, -0.035, 0), _till)
	rounded(Vector3(0.42, 0.1, 0.018), 0.005, Vector3(0, 0, 0.155), HospitalPharmacy.WOOD, _till)
	ball(0.014, Vector3(0, 0, 0.176), HospitalPharmacy.BRASS, _till)
	var label := pivot(Vector3(0, 0.03, 0.165), _till)
	HospitalPharmacy.write_label(label, "MONEY (SOME)", 0.011)
	var coins: Array = []
	var notes: Array = []
	for i: int in 16:
		coins.append([Blocks.cylinder_mesh(Vector3(0.022, 0.003, 0.022), HospitalPharmacy.BRASS), Vector3(-0.13 + (i % 4) * 0.033 + 0.004 * sin(i * 5.0), -0.03 + i / 8 * 0.0032, 0.06 + i / 4 % 2 * 0.035)])
	for i: int in 3:
		notes.append([Blocks.box_mesh(Vector3(0.07, 0.003, 0.15), "#8a9474 r0.9"), Transform3D(Basis(Vector3.UP, 0.05 * i), Vector3(0.05, -0.028 + i * 0.003, -0.02))])
	part(HospitalPharmacy.joined({"#a8763a r0.35 m0.8": coins, "#8a9474 r0.9": notes}), Vector3.ZERO, _till)
	var debt := box(Vector3(0.08, 0.001, 0.06), Vector3(0.13, -0.027, 0.07), "#f1e9a8 r0.9", _till)
	words("I.O.U. 15c\nCass", 0.015, Vector3(0, 0.001, 0), Color("25356b"), "hand", debt).rotation.x = -PI / 2.0
	_till_handle = handle("Open the cash drawer", Vector3(0.42, 0.11, 0.06), Vector3(0, 0, 0.17), _slide, _till)
	_till_handle.name = "Till"
	FloorManager.when_complete(_describe)


func capture() -> Dictionary:
	return {"taken": taken}


func restore(state: Variant) -> void:
	taken = int((state as Dictionary).get("taken", 0)) if state is Dictionary else 0


## What waits on top of the spike: everybody on the ward in turn, those not yet
## filled first.
func next_medicine() -> String:
	var all: Array = Hospital.data().medicines.keys()
	var hospital := Hospital.of(self)
	var sent: Dictionary = hospital.memory.get("pharmacy_out", {}) if hospital != null else {}
	for i: int in all.size():
		var id := String(all[(taken + i) % all.size()])
		if not sent.values().has(id):
			return id
	return String(all[taken % all.size()])


func _take(player: Player) -> void:
	var id := next_medicine()
	taken = Hospital.data().medicines.keys().find(id) + 1
	Hands.of(player).take(HospitalThings.make("hospital_rx:" + id))
	sound("paper_crumple", SPIKE, -14.0, 1.5)
	_papers[5].hide() # The next one slides up when they look away.
	get_tree().create_timer(3.0, false).timeout.connect(func() -> void: _papers[5].show())
	Captions.say(self, "%s. Pin it up at the bench by the windows." % Hospital.medicine(id).name)


func _take_own(player: Player) -> void:
	var hospital := Hospital.of(self)
	var id := HospitalPharmacy.visitors_own(hospital)
	var slip := HospitalThings.make("hospital_rx:" + id)
	slip.title = "Your prescription"
	slip.data["visitor"] = true
	Hands.of(player).take(slip)
	sound("paper_crumple", CLIP, -14.0, 1.6)
	Captions.say(self, "%s, for bed 7. %s" % [Hospital.medicine(id).name, (HospitalPharmacy.data().wonders as Dictionary)[id].when], 6.0)


func _ring(_player: Player) -> void:
	sound("desk_bell", BELL, -4.0)
	var tween := create_tween()
	tween.tween_property(_bell_top, "position:y", BELL.y + 0.055, 0.04)
	tween.tween_property(_bell_top, "position:y", BELL.y + 0.062, 0.12)
	_rings += 1
	var hospital := Hospital.of(self)
	if hospital != null and _rings % 4 == 1:
		hospital.page("hospital_pharmacy/bell_%d" % [_rings / 4 % 3])


func _slide(_player: Player) -> void:
	_is_open = not _is_open
	_describe()
	sound("mall_till" if _is_open else "hospital_pharmacy_drawer_shut", TILL, -8.0)
	create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(_till, "position:z", TILL.z + (0.22 if _is_open else 0.0), 0.3)
	if _is_open:
		Captions.say(self, "Four dollars and eleven cents, a button, and a note about fifteen cents.")


func _describe() -> void:
	_till_handle.prompt = "Shut the cash drawer" if _is_open else "Open the cash drawer"
