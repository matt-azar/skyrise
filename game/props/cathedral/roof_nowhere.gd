class_name CathedralRoofNowhere
extends Prop
## A door in the transept attic's outer wall. The wall behind it has never been taken out, but the
## stones there are numbered, and the sea can be heard through them. The front is +Z.

const WIDE := 0.94
const HIGH := 2.02

var is_open := false

var _hinge: Node3D
var _handle: Interactable
var _sea: AudioStreamPlayer3D
var _listened := false


func _ready() -> void:
	_hinge = pivot(Vector3(-WIDE / 2.0, 0.03, 0.12))
	var leaf := BowlingAssembly.new()
	for i: int in 5:
		leaf.box(Vector3(WIDE / 5.0 - 0.006, HIGH, 0.04), Vector3(WIDE * (i + 0.5) / 5.0, HIGH / 2.0, 0), CathedralRoof.OAK)
	for y: float in [0.35, 1.65]:
		leaf.box(Vector3(WIDE * 0.86, 0.06, 0.012), Vector3(WIDE * 0.44, y, 0.026), CathedralRoof.IRON)
		leaf.box(Vector3(WIDE * 0.9, 0.12, 0.03), Vector3(WIDE * 0.5, y, -0.032), CathedralRoof.OAK)
	leaf.tube([Vector3(WIDE - 0.12, 1.07, 0.03), Vector3(WIDE - 0.12, 1.06, 0.07), Vector3(WIDE - 0.12, 0.94, 0.07), Vector3(WIDE - 0.12, 0.93, 0.03)], 0.009, CathedralRoof.IRON, 7)
	part(leaf.build(), Vector3.ZERO, _hinge)
	var wall_ := BowlingAssembly.new()
	for row: int in 7: # The stones behind, each with its number.
		for k: int in 2:
			var wide := 0.6 if (row + k) % 2 == 0 else 0.36
			var x := -0.49 + (0.3 if (row % 2 == 0) == (k == 0) and k == 0 else 0.18 if k == 0 else 0.78 if wide < 0.5 else 0.66)
			wall_.rounded(Vector3(wide - 0.008, 0.282, 0.06), 0.008, Vector3(x, 0.17 + row * 0.29, 0.04), CathedralRoof.STONE)
			wall_.text(str(8801 + row * 2 + k), 0.055, Vector3(x, 0.17 + row * 0.29, 0.0706), "#5a2620 r0.95", "round", Vector3(0, 0, 180 if row == 3 and k == 1 else 0))
	wall_.box(Vector3(0.98, 2.06, 0.02), Vector3(0, 1.03, 0.004), "#14110f r1")
	part(wall_.build(), Vector3.ZERO)
	_sea = loop("loop_cathedral_roof_sea", Vector3(0, 1.3, 0), -7.0, 7.0)
	_handle = handle("Open the door", Vector3(WIDE, HIGH, 0.1), Vector3(WIDE / 2.0, HIGH / 2.0, 0), func(_player: Player) -> void: _swing(not is_open), _hinge)
	handle("Listen", Vector3(0.9, 1.6, 0.04), Vector3(0, 1.1, 0.08), func(_player: Player) -> void:
		Captions.say(self, "The numbers run on to stones that are not here. Behind them, waves." if not _listened else "It is coming in, by the sound of it.", 4.0)
		_listened = true)


func _swing(now: bool) -> void:
	is_open = now
	_handle.prompt = "Close the door" if now else "Open the door"
	sound("cathedral_roof_door", Vector3(0, 1, 0), -6.0, 1.0 if now else 0.88)
	create_tween().tween_property(_hinge, "rotation:y", -1.75 if now else 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	if now:
		_sea.play()
	else:
		_sea.stop()
