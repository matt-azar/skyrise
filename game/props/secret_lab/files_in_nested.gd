extends LabFilesInside
## A maker's sample set: five packing crates, one inside another.

const SIZES: Array[float] = [0.5, 0.34, 0.22, 0.13, 0.07]
const NUMBERS: Array[String] = ["SIZE 1", "SIZE 2", "SIZE 3", "SIZE 4", "SIZE 5"]
const MEASURES: Array[String] = ["20 X 16 X 16 IN", "13 X 11 X 11 IN", "9 X 7 X 7 IN", "5 X 4 X 4 IN", "3 X 2 X 2 IN"]

var depth := 0
var is_taken := false
var _boxes: Array[Node3D] = []
var _hinges: Array[Node3D] = []
var _next: Interactable


func fill() -> void:
	straw(26, 0.03)
	var parent: Node3D = self
	var at := Vector3(0, 0.03, 0.04)
	for i: int in SIZES.size():
		var box := crate.pivot(at, parent)
		var s := SIZES[i]
		var thick := s * 0.035
		var art := LabFilesArt.new()
		var wood: String = [LabFilesCrate.TRIM, LabFilesCrate.WOOD][i % 2]
		var trim: String = [LabFilesCrate.WOOD, LabFilesCrate.TRIM][i % 2]
		art.box(Vector3(s, s * 0.8, thick), Vector3(0, s * 0.4, -s * 0.4), wood)
		for y: float in [thick / 2, s * 0.8 - thick / 2]:
			art.box(Vector3(s, thick, s * 0.8), Vector3(0, y, 0), wood)
		for side: float in [-1.0, 1.0]:
			art.box(Vector3(thick, s * 0.8, s * 0.8), Vector3(side * (s / 2 - thick / 2), s * 0.4, 0), wood)
		crate.part(art.build(), Vector3.ZERO, box).visibility_range_end = 0
		var hinge := crate.pivot(Vector3(0, 0, s * 0.4), box)
		var front := LabFilesArt.new()
		front.box(Vector3(s, s * 0.8, thick), Vector3(0, s * 0.4, 0), wood)
		for y: float in [s * 0.05, s * 0.75]:
			front.box(Vector3(s, s * 0.1, thick), Vector3(0, y, thick * 0.8), trim)
		for side: float in [-1.0, 1.0]:
			front.box(Vector3(s * 0.1, s * 0.6, thick), Vector3(side * s * 0.45, s * 0.4, thick * 0.8), trim)
		crate.part(front.build(), Vector3.ZERO, hinge).visibility_range_end = 0
		crate.words(NUMBERS[i], s * 0.13, Vector3(0, s * 0.46, thick * 0.6), Color("2a231d"), "sign", hinge)
		crate.words(MEASURES[i], s * 0.08, Vector3(0, s * 0.3, thick * 0.6), Color("2a231d"), "sign", hinge)
		_boxes.append(box)
		_hinges.append(hinge)
		parent = box
		at = Vector3(0, thick, s * 0.03)
	_next = use("", Vector3.ONE * 0.5, Vector3.ZERO, _open)
	_next.name = "Next"
	_show()


func _open(player: Player) -> void:
	if depth < SIZES.size() - 1:
		if not Hands.has(self, LabFilesCrowbar.ID):
			hear("freight_knock_wood", -10.0, 1.0 + depth * 0.2)
			tell("The crate is nailed shut. Use a crowbar.")
			return
		hear("lab_files_pry", -8.0 - depth * 2.0, 1.15 + depth * 0.25)
		depth += 1
		create_tween().tween_property(_hinges[depth - 1], "rotation:x", deg_to_rad(96.0), 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_show(false)
		return
	if is_taken:
		if Hands.has(self, "lab_files_tiny_crate"):
			Hands.of(player).discard()
		is_taken = false
		_show(false)
		return
	is_taken = true
	var art := LabFilesArt.new()
	art.rounded(Vector3(0.07, 0.056, 0.056), 0.003, Vector3(0, 0.028, 0), "#c49a62 r0.8")
	for y: float in [0.005, 0.051]:
		art.box(Vector3(0.0715, 0.007, 0.0575), Vector3(0, y, 0), "#8a663a r0.8")
	art.text("SIZE 5", 0.009, Vector3(0, 0.032, 0.029), "#2a231d r0.8", "sign")
	art.text("3 X 2 X 2 IN", 0.0055, Vector3(0, 0.021, 0.029), "#2a231d r0.8", "sign")
	var held := LabFilesKit.held(&"lab_files_tiny_crate", "Sample crate, size 5", art, Vector3(0.07, 0.056, 0.056))
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.09, -0.1, -0.26))
	Hands.of(player).take(held)
	_show(false)


func _show(instant := true) -> void:
	for i: int in SIZES.size():
		if instant:
			_hinges[i].rotation.x = deg_to_rad(96.0) if i < depth else 0.0
		_boxes[i].visible = i <= depth
	_boxes[-1].visible = depth == SIZES.size() - 1 and not is_taken
	var s := SIZES[depth]
	var at := to_local(_boxes[depth].global_position) if is_inside_tree() else Vector3.ZERO
	_next.position = at + Vector3(0, s * 0.4, s * 0.1)
	var shape := (_next.get_node(^"Shape") as CollisionShape3D).shape as BoxShape3D
	shape.size = Vector3(s, s * 0.8, s * 0.8)
	_next.prompt = "Pry open " + NUMBERS[depth].to_lower() if depth < SIZES.size() - 1 else "Put the crate back" if is_taken else "Take the crate"


func capture() -> Variant:
	return depth


func restore(state: Variant) -> void:
	depth = clampi(int(state), 0, SIZES.size() - 1)
	_show()
