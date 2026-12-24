class_name HospitalSurgeryViewer
extends Prop
## A light box for two films. The left one is Mr. Pemberton's, and shows whatever is
## still in him. Any film can be clipped up on the right. The origin is on the wall
## behind its middle.

const SPOT := Vector3(0.24, 0, 0.0)
const BONE := "#cfe0ea r0.9 g0.55"
const FAINT := "#7f97a8 r0.9 g0.22"
const BRIGHT := "#f4fbff r0.9 g1.1"

var lit := true
var film := "" ## The id of the one on the right.

var _glass: Array[MeshInstance3D] = []
var _inside: Dictionary[String, Node3D] = {}
var _shown: Node3D
var _slot: Interactable
var _switch: Interactable


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		_glass.append(part(null, SPOT * Vector3(side, 1, 1) + Vector3(0, 0, 0.082)))
	_draw_patient()
	_slot = handle("Clip up a film", Vector3(0.42, 0.52, 0.08), SPOT + Vector3(0, 0, 0.1), func(player: Player) -> void: _use_slot(player))
	handle("Mr. Pemberton's film", Vector3(0.42, 0.52, 0.08), SPOT * Vector3(-1, 1, 1) + Vector3(0, 0, 0.1), func(_player: Player) -> void:
		Captions.say(self, _reading()))
	_switch = handle("Switch the light box off", Vector3(0.14, 0.07, 0.08), Vector3(0, -0.345, 0.1), func(_player: Player) -> void:
		lit = not lit
		sound("hospital_surgery_switch", Vector3(0, -0.34, 0.1), -10.0)
		_show())
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(_look_inside)
	add_child(timer)
	timer.start()
	remember()
	_show()


func capture() -> Variant:
	return {"lit": lit, "film": film}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	lit = bool(saved.get("lit", true))
	film = String(saved.get("film", ""))
	_show()


func _use_slot(player: Player) -> void:
	var about := HospitalThings.carried(self, "hospital_film")
	if film.is_empty() and about.is_empty():
		Captions.say(self, "Nothing on this side. X-ray keeps the films.")
		return
	var old := film
	film = about
	if not about.is_empty():
		Hands.of(player).discard()
	if not old.is_empty():
		Hands.of(player).take(HospitalThings.make("hospital_film:" + old))
	sound("hotel_card", SPOT, -8.0)
	_show()


func _process(_delta: float) -> void:
	_slot.prompt = "Clip up the film" if Hands.has(self, "hospital_film") else "Clip up a film" if film.is_empty() else "Take the film down"


func _show() -> void:
	for pane: MeshInstance3D in _glass:
		pane.mesh = Blocks.rounded_mesh(Vector3(0.43, 0.53, 0.012), 0.004, "#f3f7fa r0.4 g1.25" if lit else "#c4ccd0 r0.4")
	_switch.prompt = "Switch the light box %s" % ("off" if lit else "on")
	if _shown != null:
		_shown.queue_free()
		_shown = null
	if not film.is_empty():
		_shown = pivot(SPOT + Vector3(0, -0.02, 0.092))
		var sheet := HospitalThings.make("hospital_film:" + film)
		sheet.rotation.x = PI / 2
		sheet.scale = Vector3.ONE * 1.25
		_shown.add_child(sheet)
		var name_on := String(Hospital.patient(film).get("name", ""))
		if not name_on.is_empty():
			words(name_on, 0.014, Vector3(0, -0.2, 0.006), Color("dfeaf0"), "typed", _shown)
	_look_inside()


## Things that were lifted out are gone from the film too.
func _look_inside() -> void:
	var patient := HospitalSurgery.other(self, "Pemberton") as HospitalSurgeryPemberton
	if patient == null:
		return
	for item: String in _inside:
		var belongs: String = {"frog": "throat", "spoon": "stomach", "butterfly": "stomach", "key": "knee", "wheel": "heart"}[item]
		_inside[item].visible = patient.done.has(belongs) == (item == "wheel")


func _reading() -> String:
	var left := PackedStringArray()
	for item: String in ["frog", "spoon", "butterfly", "key"]:
		if _inside[item].visible:
			left.append({"frog": "one frog", "spoon": "one teaspoon", "butterfly": "butterflies", "key": "one small key"}[item])
	if left.is_empty():
		return "Nothing in there but works. Beautiful."
	return "It says: " + ", ".join(left) + "."


func _draw_patient() -> void:
	var sheet := pivot(SPOT * Vector3(-1, 1, 1) + Vector3(0, 0, 0.091))
	var still := pivot(Vector3.ZERO, sheet)
	rounded(Vector3(0.36, 0.45, 0.003), 0.001, Vector3.ZERO, "#101a24 r0.25", still)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.05, 0.02, 0.008), Vector3(side * 0.1, 0.226, 0.002), HospitalSurgery.STEEL, still)
	HospitalSurgery.add(still, Shapes.sphere(Vector3(0.078, 0.1, 0.002), Blocks.material(FAINT), 22), Vector3(0, 0.155, 0.002)) # Head
	for side: float in [-1.0, 1.0]:
		HospitalSurgery.add(still, Shapes.sphere(Vector3(0.018, 0.016, 0.002), Blocks.material("#101a24 r0.25"), 12), Vector3(side * 0.016, 0.158, 0.0032))
	HospitalSurgery.bar(still, [Vector3(0, 0.105, 0.002), Vector3(0, -0.13, 0.002)], 0.0042, BONE, 6)
	for i: int in 6: # Barrel hoops, where anybody else has ribs
		var wide := 0.075 + 0.02 * sin(i * 0.55)
		var hoop: Array[Vector3] = []
		for j: int in 13:
			var t := lerpf(-1.0, 1.0, j / 12.0)
			hoop.append(Vector3(t * wide, 0.075 - i * 0.024 - t * t * 0.018, 0.002))
		HospitalSurgery.bar(still, hoop, 0.0024, FAINT, 5)
	HospitalSurgery.cut(still, [Vector2(-0.07, -0.125), Vector2(0.07, -0.125), Vector2(0.055, -0.155), Vector2(-0.055, -0.155)], 0.002, FAINT, Vector3(0, 0, 0.002))
	for side: float in [-1.0, 1.0]:
		HospitalSurgery.bar(still, [Vector3(side * 0.035, -0.15, 0.002), Vector3(side * 0.04, -0.212, 0.002)], 0.0075, FAINT, 6)
		HospitalSurgery.bar(still, [Vector3(side * 0.095, 0.075, 0.002), Vector3(side * 0.12, -0.03, 0.002), Vector3(side * 0.115, -0.12, 0.002)], 0.005, FAINT, 6)
		HospitalSurgery.add(still, Blocks.cylinder_mesh(Vector3(0.02, 0.003, 0.02), BONE), Vector3(side * 0.12, -0.03, 0.002), Vector3(PI / 2, 0, 0))
	HospitalSurgery.gear(still, 0.017, 13, 0.002, BRIGHT, Vector3(0.032, 0.03, 0.004))
	HospitalSurgery.gear(still, 0.011, 9, 0.002, BRIGHT, Vector3(0.056, 0.012, 0.004))
	HospitalSurgery.weld(still)
	for item: Array in [["frog", Vector3(0, 0.103, 0.006), 1.5], ["spoon", Vector3(-0.02, -0.045, 0.006), 1.8], ["butterfly", Vector3(0.036, -0.055, 0.006), 1.9], ["key", Vector3(0.036, -0.195, 0.008), 1.6]]:
		var spot := pivot(item[1], sheet)
		var model := HospitalSurgeryOpLift.thing(item[0])
		model.scale = Vector3(float(item[2]), float(item[2]), 0.15)
		spot.add_child(model)
		for piece: Node in model.find_children("*", "MeshInstance3D", true, false):
			(piece as MeshInstance3D).material_override = Blocks.material(BRIGHT)
		_inside[item[0]] = spot
	_inside["wheel"] = HospitalSurgery.gear(sheet, 0.0125, 11, 0.002, BRIGHT, Vector3(0.052, 0.045, 0.004))
	words("PEMBERTON, C.    MAPLE    LEFT IS LEFT", 0.0115, Vector3(0, -0.215, 0.003), Color("dfeaf0"), "typed", sheet)
