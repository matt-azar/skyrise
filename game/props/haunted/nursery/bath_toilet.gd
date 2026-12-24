class_name HauntedToilet
extends HauntedNursery
## The Niagara Improved: a high tank, a chain, a mahogany seat with a lid. The
## pipes go down four floors, and now and then the floors answer.

const TANK := 2.02

var flushes := 0

var _lid: Node3D
var _water: MeshInstance3D
var _pull: Node3D
var _busy := false
var _seat: Seat
var _lift: Interactable
var _up := false
var _voice: Voice


func _ready() -> void:
	remember()
	var china := "#e4e0d4 r0.12"
	var root := pivot(Vector3.ZERO)
	part(loft([Vector3(0, 0.0, -0.06), Vector3(0, 0.05, -0.05), Vector3(0, 0.2, -0.02), Vector3(0, 0.32, 0.03), Vector3(0, 0.395, 0.05), Vector3(0, 0.41, 0.05)], [Vector2(0.13, 0.17), Vector2(0.11, 0.15), Vector2(0.12, 0.16), Vector2(0.17, 0.215), Vector2(0.19, 0.24), Vector2(0.185, 0.235)], Blocks.material(china), 24), Vector3.ZERO, root)
	for i: int in 5: # Blue lilies on the pan.
		part(HauntedShapes.prism(HauntedMobile._lily(), 0.002, Blocks.material("#3a5888 r0.2")), Vector3((i - 2) * 0.055, 0.25, 0.225 - absf(i - 2.0) * 0.022), root).rotation = Vector3(0.24, (i - 2) * 0.33, 0)
	rounded(Vector3(0.5, 0.2, 0.2), 0.01, Vector3(0, TANK + 0.1, -0.02), "haunted_wood", root)
	rounded(Vector3(0.54, 0.025, 0.24), 0.008, Vector3(0, TANK + 0.21, -0.02), "haunted_wood", root)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.18, TANK - 0.16, -0.12), Vector3(side * 0.18, TANK - 0.03, -0.1), Vector3(side * 0.18, TANK - 0.008, 0.06)], 0.008, "haunted_iron", root)
	tube([Vector3(0, TANK, -0.06), Vector3(0, 0.6, -0.06), Vector3(0, 0.42, -0.1), Vector3(0, 0.36, -0.12)], 0.019, "haunted_brass", root)
	box(Vector3(0.2, 0.04, 0.002), Vector3(0, TANK + 0.1, 0.082), "haunted_brass", root)
	fuse(root)
	words("THE NIAGARA IMPROVED", 0.014, Vector3(0, TANK + 0.1, 0.0835), Color("2a1c10"), "serif_bold")
	_water = cylinder(0.11, 0.003, Vector3(0, 0.3, 0.05), "#7a9a98 r0.03")
	var bowl := part(Shapes.lathe(PackedVector2Array([Vector2(0.19, 0.0), Vector2(0.15, -0.004), Vector2(0.13, -0.1), Vector2(0.05, -0.19), Vector2(0, -0.2)]), Blocks.material(china), 24, Vector2(1.0, 1.22)), Vector3(0, 0.413, 0.05))
	bowl.mesh.surface_set_material(0, _both_sides(china))
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.115, 0), Vector2(0.19, 0), Vector2(0.196, 0.012), Vector2(0.185, 0.024), Vector2(0.13, 0.022), Vector2(0.115, 0.01), Vector2(0.115, 0)]), Blocks.material("haunted_wood"), 28, Vector2(1.0, 1.22)), Vector3(0, 0.414, 0.05))
	_lid = pivot(Vector3(0, 0.442, -0.18))
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.192, 0), Vector2(0.197, 0.008), Vector2(0.188, 0.018), Vector2(0, 0.022)]), Blocks.material("haunted_wood"), 28, Vector2(1.0, 1.22)), Vector3(0, 0, 0.23), _lid)
	_pull = pivot(Vector3(0.21, TANK + 0.05, 0.05))
	for i: int in 26:
		ball(0.0045, Vector3(0, -0.02 - i * 0.03, 0), "haunted_brass", _pull)
	lathe([Vector2(0, 0), Vector2(0.012, 0.004), Vector2(0.016, 0.02), Vector2(0.01, 0.05), Vector2(0.014, 0.07), Vector2(0, 0.08)], Vector3(0, -0.88, 0), "#e4e0d4 r0.15", _pull)
	fuse(_pull)
	handle("Pull the chain", Vector3(0.14, 0.4, 0.14), Vector3(0.21, TANK - 0.7, 0.05), func(_by: Player) -> void: flush())
	_lift = handle("", Vector3(0.4, 0.09, 0.46), Vector3(0, 0.45, 0.05), func(_by: Player) -> void: _open(not _up))
	_seat = Seat.new()
	_seat.name = "Seat1"
	_seat.position = Vector3(0, 0.45, 0.02)
	_seat.size = Vector3(0.44, 0.6, 0.5)
	add_child(_seat)
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0.05), -4.0)
	_open(false, true)


func more() -> Variant:
	return _up


func restore_more(saved: Variant) -> void:
	_open(bool(saved), true)


func _open(now: bool, instant := false) -> void:
	_up = now
	_lift.prompt = "Close the lid" if now else "Lift the lid"
	if instant:
		_lid.rotation.x = -1.65 if now else 0.0
		return
	create_tween().tween_property(_lid, ^"rotation:x", -1.65 if now else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	sound(N + "block", _lid.position, -8.0, 0.6)


func flush() -> void:
	if _busy:
		return
	_busy = true
	flushes += 1
	var tug := create_tween()
	tug.tween_property(_pull, ^"position:y", TANK - 0.02, 0.15)
	tug.tween_property(_pull, ^"position:y", TANK + 0.05, 0.4)
	sound("office80_pull_chain", _pull.position, -8.0)
	sound("hotel_flush", Vector3(0, 0.6, 0), -3.0, 0.85)
	var tween := create_tween()
	tween.tween_property(_water, ^"position:y", 0.24, 1.0)
	tween.tween_interval(2.0)
	tween.tween_property(_water, ^"position:y", 0.3, 3.0)
	if not await pause(6.5):
		return
	_busy = false
	if flushes % 2 == 1:
		sound(N + "pipes", Vector3(0, 0.3, 0), -4.0)
		if await pause(1.8):
			_voice.speak("haunted_nursery/pipe_%d" % (1 + (flushes / 2) % 3))


static func _both_sides(paint: String) -> StandardMaterial3D:
	var made := Blocks.paint(paint).duplicate() as StandardMaterial3D
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	return made
