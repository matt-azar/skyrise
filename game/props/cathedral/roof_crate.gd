class_name CathedralRoofCrate
extends Prop
## One of the 11,214 crates, with its lid only resting on it. Straw, and what the straw was for.

const HIGH := 0.56

var is_open := false

var _lid: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var straw := BowlingAssembly.new()
	for i: int in 46:
		var a := i * 2.4
		straw.box(Vector3(0.2, 0.006, 0.008), Vector3(sin(a) * 0.012 * (i % 21), HIGH - 0.16 + 0.03 * sin(i * 1.7), cos(a) * 0.009 * (i % 19)), ["#c4a45c r0.95", "#a98a48 r0.95"][i % 2] as String, Vector3(8.0 * sin(i * 3.0), i * 67.0, 9.0 * cos(i * 2.0)))
	part(straw.build(), Vector3.ZERO)
	var gull := part(CathedralRoof.mesh("boss_wave"), Vector3(0.02, HIGH - 0.3, 0))
	gull.scale = Vector3.ONE * 0.62
	gull.rotation = Vector3(0.2, 0.4, 0.05)
	_lid = pivot(Vector3(0, HIGH, 0))
	var boards := BowlingAssembly.new()
	for i: int in 4:
		boards.box(Vector3(0.79, 0.022, 0.135), Vector3(0, 0.011, -0.21 + 0.14 * i), "#8d6f4a r0.85")
	for x: float in [-0.3, 0.3]:
		boards.box(Vector3(0.07, 0.02, 0.55), Vector3(x, 0.032, 0), "#7a5d3c r0.85")
	boards.text("THIS WAY UP", 0.06, Vector3(0, 0.0235, 0.07), "#231c17 r0.9", "serif_bold", Vector3(-90, 180, 0))
	part(boards.build(), Vector3.ZERO, _lid)
	_handle = handle("", Vector3(0.8, 0.2, 0.6), Vector3(0, HIGH, 0), func(_player: Player) -> void: _shift(not is_open))
	_shift(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_shift(bool(state), true)


func _shift(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Put the lid back" if now else "Lift the lid"
	var to := Transform3D(Basis.from_euler(Vector3(0, 0, 1.33)), Vector3(0.52, 0.41, 0)) if now else Transform3D(Basis.IDENTITY, Vector3(0, HIGH, 0))
	if instant:
		_lid.transform = to
		return
	sound("cathedral_roof_lid", Vector3(0, HIGH, 0), -7.0, 0.9 if now else 0.8)
	create_tween().tween_property(_lid, "transform", to, 0.5).set_trans(Tween.TRANS_SINE)
	if now:
		Captions.say(self, "Waves, packed in Sund straw. It still smells of the sea.", 4.0)
