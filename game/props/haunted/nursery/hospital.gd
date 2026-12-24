class_name HauntedDollHospital
extends HauntedNursery
## The bench at the dolls' hospital. The patient needs an arm, an eye and hair.
## When she is whole she sits up, though not while you watch. The bench is the
## prop's boxes, 0.8 high.

const TOP := 0.82
const WIGS: Array[String] = ["ringlets", "braids", "bun", "fringe", "bob"]
const COLORS: Array[String] = ["8a4422", "c8a050", "241a16"]
const GLASS: Array[String] = ["blue", "brown", "green", "gray"]

var fitted := {"arm": false, "eye": "", "wig": -1}
var is_well := false

var _patient: HauntedDoll
var _card: Label3D
var _spares: Node3D


func _ready() -> void:
	remember()
	rounded(Vector3(0.56, 0.05, 0.26), 0.02, Vector3(0.05, TOP + 0.02, 0.1), "#d8cfba r0.95")
	rounded(Vector3(0.14, 0.035, 0.2), 0.016, Vector3(0.26, TOP + 0.055, 0.1), "#e6dfce r0.95")
	_patient = HauntedDoll.make(self, Vector3.ZERO, _look())
	_lay_out()
	handle("Fit an arm", Vector3(0.3, 0.12, 0.16), Vector3(-0.56, TOP + 0.06, 0.12), func(_by: Player) -> void:
		if fitted.arm:
			say("She has two. Best not to start her thinking.")
			return
		fitted.arm = true
		_work("Left arm, size four. It takes hold of your finger, and lets go."))
	handle("Fit a glass eye", Vector3(0.2, 0.1, 0.14), Vector3(0.58, TOP + 0.05, 0.16), func(_by: Player) -> void:
		var now := GLASS.find(String(fitted.eye))
		fitted.eye = GLASS[(now + 1) % GLASS.size()]
		_work("One %s eye. It looks round the room first." % fitted.eye))
	handle("Try a wig", Vector3(0.36, 0.26, 0.16), Vector3(0.5, TOP + 0.2, -0.12), func(_by: Player) -> void:
		fitted.wig = (int(fitted.wig) + 1) % (WIGS.size() * COLORS.size())
		_work("That suits her." if int(fitted.wig) % 2 == 0 else "She would rather have the last one."))
	handle("Look at the patient", Vector3(0.5, 0.16, 0.2), Vector3(0.05, TOP + 0.12, 0.1), func(_by: Player) -> void:
		if is_well:
			sound(N + "mama", Vector3(0, TOP + 0.2, 0.1), -10.0)
			say("Discharged. She is only waiting for someone to fetch her.")
		else:
			say(_needs()))
	_card = words("", 0.022, Vector3(-0.12, TOP + 0.42, -0.2), Color("2a2230"), "hand")
	HauntedHouse.behind_back(self, 4.0, Vector3(0.05, TOP + 0.1, 0.1), func() -> void:
		if not is_well and fitted.arm and not String(fitted.eye).is_empty() and int(fitted.wig) >= 0:
			is_well = true
			_show()
			sound(N + "mama", Vector3(0, TOP + 0.2, 0.1), -8.0)
			fact("haunted_doll_mended"))
	_show()


func more() -> Variant:
	return {"fitted": fitted, "well": is_well}


func restore_more(saved: Variant) -> void:
	fitted = (saved.fitted as Dictionary).duplicate()
	is_well = bool(saved.well)
	_show()


func _process(_delta: float) -> void:
	if not is_well or away() > 8.0 or is_watched(Vector3(0.05, TOP + 0.3, 0.1)):
		return
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		_patient.look_toward(camera.global_position)


func _work(line: String) -> void:
	sound(N + "clunk", Vector3(0, TOP, 0.1), -14.0, 1.5)
	_show()
	say(line)


func _needs() -> String:
	var wants := PackedStringArray()
	if not fitted.arm:
		wants.append("an arm")
	if String(fitted.eye).is_empty():
		wants.append("an eye")
	if int(fitted.wig) < 0:
		wants.append("some hair")
	return "She needs %s." % " and ".join(wants) if not wants.is_empty() else "She is whole. Give her a moment to herself."


func _look() -> Dictionary:
	var wig := int(fitted.wig)
	var look := {"face": "crack", "eyes": "blue", "dress": "d8c4c4", "print": "sprig", "sash": "7a2f3c", "arms": "wide", "sits": is_well,
			"one_arm": not fitted.arm, "blind": String(fitted.eye).is_empty(), "bald": wig < 0}
	if wig >= 0:
		look.hair = WIGS[wig % WIGS.size()]
		look.hair_color = COLORS[wig % COLORS.size()]
	if not String(fitted.eye).is_empty():
		look.eyes = fitted.eye
		look.other_eye = "blue"
	return look


func _show() -> void:
	_patient.look = _look()
	_patient.build()
	if is_well:
		_patient.transform = Transform3D(Basis(Vector3.UP, 0.15), Vector3(0.05, TOP + 0.045, 0.06))
	else: # On her back, her head on the pillow.
		_patient.transform = Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3(-0.2, TOP + 0.09, 0.1))
		_patient.close_eyes(0.0)
	_card.text = "DISCHARGED" if is_well else "PATIENT 14"


## Arms in a rack, eyes in a tray, wigs on stands and tools.
func _lay_out() -> void:
	var root := pivot(Vector3.ZERO)
	var bisque := "#ecceBc r0.32"
	rounded(Vector3(0.3, 0.014, 0.16), 0.004, Vector3(-0.56, TOP + 0.007, 0.12), "haunted_wood", root)
	for i: int in 6:
		var x := -0.67 + i * 0.044
		part(loft([Vector3(x, TOP + 0.024, 0.18), Vector3(x, TOP + 0.024, 0.12), Vector3(x + 0.004, TOP + 0.024, 0.085), Vector3(x + 0.004, TOP + 0.024, 0.066)], [Vector2(0.01, 0.01), Vector2(0.0085, 0.0085), Vector2(0.01, 0.006), Vector2(0.004, 0.003)], Blocks.material(bisque), 10), Vector3.ZERO, root)
	rounded(Vector3(0.2, 0.012, 0.13), 0.004, Vector3(0.58, TOP + 0.006, 0.16), "haunted_velvet_black", root)
	for i: int in 4: # Wig stands.
		var at := Vector3(0.36 + (i % 4) * 0.105, TOP, -0.14)
		lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.034, 0.008), Vector2(0.008, 0.016), Vector2(0.007, 0.14), Vector2(0, 0.14)], at, "haunted_wood", root)
	for i: int in 3: # A needle case, thread and glue.
		cylinder(0.014, 0.03, Vector3(-0.32 + i * 0.036, TOP + 0.015, 0.24), ["#7a2622 r0.8", "#24506a r0.8", "#e0d0b0 r0.8"][i], root)
	lathe([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.028, 0.05), Vector2(0.012, 0.065), Vector2(0.012, 0.08), Vector2(0, 0.08)], Vector3(-0.36, TOP, -0.1), "#6a4a1c r0.15 a0.85", root)
	tube([Vector3(-0.2, TOP + 0.005, 0.27), Vector3(-0.06, TOP + 0.005, 0.255)], 0.003, "haunted_silver", root)
	tube([Vector3(-0.2, TOP + 0.005, 0.25), Vector3(-0.06, TOP + 0.005, 0.27)], 0.003, "haunted_silver", root)
	# The card on its stand.
	rounded(Vector3(0.2, 0.13, 0.004), 0.002, Vector3(-0.12, TOP + 0.42, -0.204), "#efe6d0 r0.8", root)
	tube([Vector3(-0.12, TOP, -0.21), Vector3(-0.12, TOP + 0.36, -0.208)], 0.004, "haunted_brass", root)
	# Shelves of heads behind, not yet painted.
	for i: int in 5:
		var head := pivot(Vector3(-0.62 + i * 0.13, TOP + 0.5, -0.19), root)
		head.scale = Vector3.ONE * 0.1
		head.rotation.y = sin(i * 4.0) * 0.4
		var blank := part(HauntedDoll._head_mesh(), Vector3.ZERO, head)
		blank.material_override = Blocks.material("#e8dfd2 r0.35")
	fuse(root)
	for i: int in 8: # Glass eyes, all looking at you.
		var one := part(HauntedDoll._eye_mesh(), Vector3(0.51 + (i % 4) * 0.046, TOP + 0.02, 0.13 + (i / 4) * 0.05))
		one.scale = Vector3.ONE * 0.012
		one.rotation.x = -0.75
		one.material_override = pictured("eye_%s.png" % GLASS[i % 4], Color.WHITE, 0.06)
	for i: int in 4:
		var wig := part(HauntedDoll._hair_mesh(WIGS[i]), Vector3(0.36 + i * 0.105, TOP + 0.19, -0.14))
		wig.scale = Vector3.ONE * 0.105
		wig.material_override = pictured("hair.png", Color(COLORS[i % 3]), 0.55)
