class_name HospitalThings
## The small things carried from one part of the hospital to another. Any area can
## make one from its id, so a tray or a rack can remember what lies on it.
##   hospital_rx:iron        a prescription, written in consulting or found
##   hospital_medicine:iron  a filled bottle, from the pharmacy, for a bed on the ward
##   hospital_film:quill     a developed X-ray, for any light box
##   hospital_sample:quill   a tube of blood, for the laboratory

const GLASS := "#1b3fb0 r0.08 a0.8"
const LABEL := "#ece4cc r0.9"


static func make(id: String) -> Held:
	var about := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"hospital_rx":
			return _rx(id, about)
		"hospital_medicine":
			return _medicine(id, about)
		"hospital_film":
			return _film(id, about)
		"hospital_sample":
			return _sample(id, about)
	push_error("No hospital thing called " + id)
	return Held.new(id, id)


## The part after the colon of what the player carries, if it is of this kind, or "".
static func carried(from: Node, kind: String) -> String:
	var item := Hands.carried(from)
	return String(item.id).get_slice(":", 1) if item != null and String(item.id).begins_with(kind + ":") else ""


static func _rx(id: String, about: String) -> Held:
	var name := String(Hospital.medicine(about).get("name", "Prescription"))
	var held := Held.new(id, "Prescription, " + name.to_lower(), Vector3(0.1, 0.01, 0.14))
	_add(held, Blocks.box_mesh(Vector3(0.1, 0.002, 0.14), LABEL), Vector3(0, 0.001, 0))
	_words(held, "Rx", 0.022, Vector3(-0.032, 0.0025, -0.048), "serif_italic")
	_words(held, name.replace(" ", "\n"), 0.013, Vector3(0, 0.0025, 0.0), "hand")
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0.16, -0.2, -0.42))
	return held


static func _medicine(id: String, about: String) -> Held:
	var data := Hospital.medicine(about)
	var name := String(data.get("name", "Medicine"))
	var held := Held.new(id, name, Vector3(0.07, 0.15, 0.07))
	var tall := 0.06 if data.get("form", "") in ["ointment", "lozenges", "powders"] else 0.1
	_add(held, Blocks.cylinder_mesh(Vector3(0.062, tall, 0.062), GLASS), Vector3(0, tall / 2.0, 0))
	_add(held, Blocks.cylinder_mesh(Vector3(0.063, 0.012, 0.063), String(data.get("color", "#884422")) + " r0.4"), Vector3(0, 0.008, 0))
	_add(held, Blocks.cylinder_mesh(Vector3(0.034, 0.03, 0.034), "#e9e4d4 r0.4"), Vector3(0, tall + 0.014, 0))
	_add(held, Blocks.box_mesh(Vector3(0.05, 0.036, 0.002), LABEL), Vector3(0, tall * 0.55, 0.0315))
	_words(held, name.replace(" ", "\n"), 0.0095, Vector3(0, tall * 0.55, 0.033), "typed", false)
	return held


static func _film(id: String, about: String) -> Held:
	var who := String(Hospital.patient(about).get("name", ""))
	var held := Held.new(id, "X-ray" + (", " + who if not who.is_empty() else ""), Vector3(0.28, 0.01, 0.35))
	_add(held, Blocks.box_mesh(Vector3(0.28, 0.002, 0.35), "#0c1016 r0.2"), Vector3(0, 0.001, 0))
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.2, -0.24, -0.55))
	return held


static func _sample(id: String, about: String) -> Held:
	var who := String(Hospital.patient(about).get("name", ""))
	var held := Held.new(id, "Blood sample" + (", " + who if not who.is_empty() else ""), Vector3(0.02, 0.1, 0.02))
	_add(held, Blocks.cylinder_mesh(Vector3(0.016, 0.085, 0.016), "glass"), Vector3(0, 0.0425, 0))
	_add(held, Blocks.cylinder_mesh(Vector3(0.0135, 0.05, 0.0135), "#4a0a0a r0.25"), Vector3(0, 0.026, 0))
	_add(held, Blocks.cylinder_mesh(Vector3(0.018, 0.014, 0.018), "#6a4a30 r0.9"), Vector3(0, 0.09, 0))
	return held


static func _add(held: Held, mesh: Mesh, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	held.add_child(node)


static func _words(held: Held, text: String, height: float, at: Vector3, font: String, lies := true) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font(font)
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.line_spacing = -14.0
	label.outline_size = 0
	label.modulate = Color("2a2622")
	label.position = at
	if lies:
		label.rotation.x = -PI / 2.0
	held.add_child(label)
