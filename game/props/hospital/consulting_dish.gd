class_name HospitalConsultingDish
extends HospitalConsultingProp
## A brass dish engraved SPECTACLES. It is empty until somebody finds them.

var _lying: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	made.text("SPECTACLES", 0.0145, Vector3(0, 0.0215, -0.0415), INK, "sign")
	part(made.build(), Vector3.ZERO)
	_lying = part(HospitalConsultingGlasses.shape(), Vector3(0, 0.036, 0.022))
	_lying.hide()
	_handle = handle("Look in the dish", Vector3(0.22, 0.08, 0.14), Vector3(0, 0.03, 0), func(player: Player) -> void:
		if Hands.has(self, String(HospitalConsultingGlasses.ID)):
			Hands.of(player).discard()
			put_back()
		elif _lying.visible:
			Captions.say(self, "They are his. He will only need to be told where.")
		else:
			Captions.say(self, "A dish for spectacles. No spectacles."))
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.timeout.connect(func() -> void:
		_handle.prompt = "Put the glasses in the dish" if Hands.has(self, String(HospitalConsultingGlasses.ID)) else "Look in the dish")
	add_child(timer)
	timer.start()


func put_back() -> void:
	_lying.show()
	keep("glasses", "back")
	sound("hospital_consulting_poise", Vector3.ZERO, -8.0, 0.8)
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.remark("Found Dr. Farrow's glasses. Behind the liver.")
		hospital.tell(&"consulting_glasses")


func capture() -> Variant:
	return _lying.visible


func restore(state: Variant) -> void:
	_lying.visible = bool(state)
