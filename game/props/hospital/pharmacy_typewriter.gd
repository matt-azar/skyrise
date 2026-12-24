class_name HospitalPharmacyTypewriter
extends Prop
## The label machine. With an unlabeled medicine in hand it types that medicine's
## label, one letter for any key. Otherwise it types whatever the visitor likes, and
## the label can be stuck on anything. The typist sits at +Z.

const STRIKE := Vector3(0, 0.178, -0.03)
const WIDE := 18
const LINES := 4
const MOST_STUCK := 40
const LETTER := 0.0078

var text := ""
## Labels the visitor has put up: [text, its transform as twelve numbers], the oldest first.
var stuck: Array = []

var _station: PropStation
var _carriage: Node3D
var _paper: MeshInstance3D
var _print: Label3D
var _keys: MultiMesh
var _homes: Array[Transform3D] = []
var _slide: Tween
var _press: Tween
var _job := "" # The medicine being labeled.
var _wanted := ""
var _up: Array[Node3D] = []


func _ready() -> void:
	remember()
	add_to_group(&"hospital_pharmacy_labels")
	_carriage = pivot(Vector3.ZERO)
	var platen := cylinder(0.019, 0.3, STRIKE + Vector3(0, 0.0, -0.021), "#15161a r0.7", _carriage)
	platen.rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		var knob := cylinder(0.02, 0.022, STRIKE + Vector3(side * 0.165, 0.0, -0.021), "#1c1a19 r0.4", _carriage)
		knob.rotation.z = PI / 2.0
	rounded(Vector3(0.33, 0.014, 0.05), 0.005, STRIKE + Vector3(0, -0.028, -0.032), "#b9bcbc r0.28 m0.85", _carriage)
	tube([STRIKE + Vector3(-0.16, 0.0, 0.0), STRIKE + Vector3(-0.185, 0.012, 0.03), STRIKE + Vector3(-0.205, 0.02, 0.07)], 0.004, "#b9bcbc r0.28 m0.85", _carriage)
	_paper = box(Vector3(0.17, 0.1, 0.0008), STRIKE + Vector3(0, 0.05, -0.004), "#f0e8d0 r0.9", _carriage)
	_print = words("", LETTER, STRIKE + Vector3(-0.075, 0.004, -0.0032), Color("3a2a5c"), "typed", _carriage)
	_print.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_print.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_print.line_spacing = -4.0
	_make_keys()
	_station = station("Type a label", "", Vector3(0.38, 0.24, 0.4), Vector3(0, 0.12, 0.02), Vector3(0, 0.42, 0.3), Vector3(0, 0.2, -0.04))
	_station.field_of_view = 52.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_station.finished.connect(func() -> void:
		_job = ""
		_wanted = ""
		_show())
	_show()


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.target == _station:
		_station.prompt = "Type its label" if not HospitalThings.carried(self, "hospital_pharmacy_plain").is_empty() else "Type a label"


func capture() -> Dictionary:
	return {"text": text if _job.is_empty() else "", "stuck": stuck}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	text = String(saved.get("text", ""))
	stuck = (saved.get("stuck", []) as Array).duplicate(true)
	for old: Node3D in _up:
		if is_instance_valid(old):
			old.queue_free()
	_up.clear()
	var kept := stuck
	stuck = []
	for each: Array in kept:
		var n: Array = each[1]
		put_up(String(each[0]), Transform3D(Basis(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]), Vector3(n[6], n[7], n[8])), Vector3(n[9], n[10], n[11])))
	_show()


func _on_began() -> void:
	_job = HospitalThings.carried(self, "hospital_pharmacy_plain")
	if not _job.is_empty():
		var about := Hospital.medicine(_job)
		_wanted = String(about.name).to_upper() + "\n" + wrapped(about.directions)
		text = ""
		_station.say_hint("Press any keys. The machine knows what it wants to say.")
	else:
		_station.say_hint("Type a label     [Enter]  New line     [Tab]  Take it out")
	_show()


static func wrapped(line: String) -> String:
	var out := ""
	var wide := 0
	for word: String in line.split(" "):
		if wide > 0 and wide + 1 + word.length() > 18:
			out += "\n"
			wide = 0
		elif wide > 0:
			out += " "
			wide += 1
		out += word
		wide += word.length()
	return out


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not _job.is_empty():
		if (key != null and key.pressed) or (event is InputEventJoypadButton and event.is_pressed()):
			type_next()
		return
	if key == null or not key.pressed:
		return
	if key.keycode == KEY_TAB:
		take_label()
	elif key.keycode == KEY_BACKSPACE:
		text = text.left(-1)
		_struck("")
	elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		type("\n")
	elif key.unicode >= 32 and key.unicode < 0x250:
		type(char(key.unicode))


## One more letter of a medicine's label.
func type_next() -> void:
	if text.length() < _wanted.length():
		type(_wanted[text.length()])
	if text == _wanted:
		_label_it()


func type(letter: String) -> void:
	var lines := text.split("\n")
	if letter == "\n":
		if lines.size() >= LINES:
			return
	elif lines[-1].length() >= WIDE and _job.is_empty():
		if lines.size() >= LINES:
			sound("radio_type_bell", STRIKE, -8.0)
			return
		text += "\n"
	text += letter.to_upper() if _job.is_empty() else letter
	_struck(letter)


func _struck(letter: String) -> void:
	if letter == "\n":
		sound("radio_type_return", STRIKE, -8.0)
	else:
		sound("radio_type_key", STRIKE, -8.0, randf_range(0.94, 1.06))
		var which := randi_range(0, _homes.size() - 1) if letter.is_empty() else absi(letter.hash()) % _homes.size()
		if _press != null and _press.is_running():
			_press.custom_step(1.0)
		_press = create_tween()
		_press.tween_method(func(down: float) -> void: _keys.set_instance_transform(which, _homes[which].translated(Vector3(0, -down, 0))), 0.007, 0.0, 0.12)
	_show()


## The medicine is finished: named, labeled and in the player's hands.
func _label_it() -> void:
	var player := _station.player
	var id := _job
	var plain := Hands.of(player).give()
	var off := String(plain.data.get("off", ""))
	var own := bool(plain.data.get("visitor", false))
	plain.queue_free()
	text = ""
	_station.leave()
	var made := HospitalThings.make("hospital_medicine:" + id)
	if own:
		HospitalPharmacy.make_visitors(made, id)
		made.title = "Your " + String(Hospital.medicine(id).name).to_lower()
	Hands.of(player).take(made)
	sound("radio_type_bell", STRIKE, -4.0)
	sound("hospital_pharmacy_chord", STRIKE, -10.0)
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.tell(&"filled", {"medicine": id})
		if own:
			hospital.record("medicine", "%s. %s" % [Hospital.medicine(id).name, (HospitalPharmacy.data().wonders as Dictionary)[id].chart])
		var count := int(hospital.memory.get("pharmacy_made", 0)) + 1
		hospital.memory["pharmacy_made"] = count
	if not off.is_empty():
		Captions.say(self, "There is a second label under yours. \"%s SO AM I, SOME DAYS. L.\"" % off, 6.0)
	elif own:
		Captions.say(self, "Labeled, and yours. It is on your chart.")
	else:
		Captions.say(self, "Labeled. It goes out by the hatch, or up to the bedside.")


## The typed label, to be stuck on something.
func take_label() -> void:
	if text.strip_edges().is_empty():
		return
	var player := _station.player
	_station.leave()
	var said := text.strip_edges()
	text = ""
	_show()
	sound("hospital_pharmacy_card", STRIKE, -4.0)
	Hands.of(player).take(carry_label(said))


func carry_label(said: String) -> Held:
	var held := Held.new(&"hospital_pharmacy_label", "Label", Vector3(0.12, 0.02, 0.06))
	held.verb = "Stick it there"
	held.data["text"] = said
	HospitalPharmacy.write_label(held, said, 0.0125)
	held.pose = Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0.13, -0.13, -0.36))
	held.on_use = stick
	return held


func stick(player: Player) -> void:
	var from := player.camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - player.camera.global_basis.z * Player.REACH, 1, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		Captions.say(self, "Nothing there to label but air. He has tried.")
		return
	var out: Vector3 = hit.normal
	var up := Vector3.UP
	if absf(out.y) > 0.7: # On a table it is read from where the player stands.
		up = -player.camera.global_basis.z
		up = (up - out * up.dot(out)).normalized()
	var side := up.cross(out).normalized()
	var basis_there := Basis(side, out.cross(side), out).rotated(out, randf_range(-0.05, 0.05))
	var said := String(Hands.of(player).item.data.text)
	Hands.of(player).discard()
	put_up(said, global_transform.affine_inverse() * Transform3D(basis_there, (hit.position as Vector3) + out * 0.001))
	Sounds.play(player, "hospital_pharmacy_stick", Vector3(0, 1.4, -0.6), -4.0)


## Puts a label up at a place counted from this machine, so it is there next time.
func put_up(said: String, where: Transform3D) -> void:
	while stuck.size() >= MOST_STUCK:
		stuck.pop_front()
		(_up.pop_front() as Node3D).queue_free()
	var n: Array = []
	for axis: Vector3 in [where.basis.x, where.basis.y, where.basis.z, where.origin]:
		n.append_array([axis.x, axis.y, axis.z])
	var record := [said, n]
	stuck.append(record)
	var node := pivot(Vector3.ZERO)
	node.transform = where
	var size := HospitalPharmacy.write_label(node, said, 0.0125)
	_up.append(node)
	handle("Peel off the label", Vector3(size.x, size.y, 0.02), Vector3(0, 0, 0.008), func(player: Player) -> void:
		_up.erase(node)
		stuck.erase(record)
		node.queue_free()
		Hands.of(player).take(carry_label(said)), node)
	if is_inside_tree():
		Blocks.light_from_probes(node)


func _show() -> void:
	var lines := text.split("\n")
	_print.text = text + "|" if _station != null and _station.in_use() and _job.is_empty() else text
	_paper.position.y = STRIKE.y + 0.028 + 0.0095 * lines.size()
	var off := 0.075 - lines[-1].length() * LETTER * 0.6
	if _station == null or not _station.in_use():
		off = 0.0
	if _slide != null:
		_slide.kill()
	_slide = create_tween()
	_slide.tween_property(_carriage, "position:x", off, 0.05 if absf(_carriage.position.x - off) < 0.03 else 0.22)


func _make_keys() -> void:
	var cap := HospitalPharmacy.joined({
		"#ece9de r0.3": [[Blocks.cylinder_mesh(Vector3(0.0135, 0.003, 0.0135), "#ece9de r0.3"), Vector3(0, 0.0015, 0)]],
		"#1c1a19 r0.4": [[Blocks.cylinder_mesh(Vector3(0.0165, 0.003, 0.0165), "#1c1a19 r0.4"), Vector3.ZERO], [Blocks.box_mesh(Vector3(0.003, 0.02, 0.003), "#1c1a19 r0.4"), Vector3(0, -0.011, 0)]],
	})
	for row: int in 4:
		for i: int in 11 - (row % 2):
			_homes.append(Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3((i - 5.0) * 0.0225 + row * 0.006, 0.119 - row * 0.012, 0.075 + row * 0.024)))
	_keys = MultiMesh.new()
	_keys.transform_format = MultiMesh.TRANSFORM_3D
	_keys.mesh = cap
	_keys.instance_count = _homes.size()
	for i: int in _homes.size():
		_keys.set_instance_transform(i, _homes[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = _keys
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	rounded(Vector3(0.15, 0.006, 0.013), 0.003, Vector3(0, 0.05, 0.172), "#1c1a19 r0.4")
