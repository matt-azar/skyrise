class_name LibStacksDesk
extends Prop
## Mr. Pym's desk, with four drawers and what he keeps in them.

const FINDS: Array[String] = [
	"Date stamps, each set to a different day, and none of them wrong yet.",
	"Eleven letters of resignation. Every one says \"unless the comma is restored.\"",
	"Left-hand gloves found between shelves, 1911 to date. No right ones.",
	"A tin of ginger cookies, a spare collar and a very small atlas of Wales.",
]

var _drawers: Array[Node3D] = []
var _open: Array[bool] = [false, false, false, false]
var _holds: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in 4:
		var side := -1.0 if i < 2 else 1.0
		var y := 0.55 if i % 2 == 0 else 0.25
		var drawer := pivot(Vector3(side * 0.52, y, 0))
		var pieces: Array[Array] = [
			[Ironwork.box(Vector3(0.35, 0.25, 0.018), 0.005, "lib_oak_loose"), Vector3(0, 0, 0.328)],
			[Ironwork.box(Vector3(0.3, 0.19, 0.006), 0.0, "lib_oak_dark_loose"), Vector3(0, 0, 0.336)],
			[Ironwork.box(Vector3(0.32, 0.01, 0.56), 0.0, "#8a6238 r0.65"), Vector3(0, -0.1, 0.04)],
			[Ironwork.box(Vector3(0.01, 0.14, 0.56), 0.0, "#8a6238 r0.65"), Vector3(-0.16, -0.04, 0.04)],
			[Ironwork.box(Vector3(0.01, 0.14, 0.56), 0.0, "#8a6238 r0.65"), Vector3(0.16, -0.04, 0.04)],
			[Ironwork.rod(Vector3(-0.045, 0, 0.36), Vector3(0.045, 0, 0.36), 0.006, "lib_brass_loose", 6), Vector3.ZERO],
			[Ironwork.box(Vector3(0.008, 0.012, 0.024), 0.0, "lib_brass_loose"), Vector3(-0.04, 0, 0.349)],
			[Ironwork.box(Vector3(0.008, 0.012, 0.024), 0.0, "lib_brass_loose"), Vector3(0.04, 0, 0.349)],
		]
		_fill(i, pieces)
		part(Ironwork.join(pieces), Vector3.ZERO, drawer)
		_drawers.append(drawer)
		_holds.append(handle("Open the drawer", Vector3(0.35, 0.25, 0.08), Vector3(0, 0, 0.35), _use.bind(i), drawer))


func _fill(which: int, pieces: Array[Array]) -> void:
	match which:
		0:
			for i: int in 6:
				var at := Vector3(-0.1 + 0.1 * (i % 3), -0.095, 0.1 + 0.11 * (i / 3))
				pieces.append([Ironwork.spun([Vector2(0.016, 0), Vector2(0.016, 0.02), Vector2(0.007, 0.03), Vector2(0.012, 0.07), Vector2(0, 0.08)], "#4a3220 r0.5", 10), at])
				pieces.append([Ironwork.box(Vector3(0.04, 0.012, 0.018), 0.0, "#2a2622 r0.6"), at])
		1:
			for i: int in 11:
				pieces.append([Ironwork.box(Vector3(0.2, 0.004, 0.12), 0.0, "#e4d9bd r0.95" if i % 2 == 0 else "#d9c9a0 r0.95"), Transform3D(Basis(Vector3.UP, sin(i * 2.3) * 0.12), Vector3(0, -0.093 + i * 0.006, 0.18))])
		2:
			for i: int in 5:
				var turn := Transform3D(Basis(Vector3.UP, sin(i * 1.9) * 0.6), Vector3(-0.06 + 0.03 * i, -0.085 + 0.012 * i, 0.12 + 0.03 * (i % 3)))
				var cloth := (["#5a2a1f r0.9", "#22355c r0.95", "#2a2622 r0.8", "#8c7350 r0.95", "#6b7f73 r0.95"] as Array[String])[i]
				pieces.append([Ironwork.box(Vector3(0.08, 0.014, 0.1), 0.006, cloth), turn])
				for finger: int in 4:
					pieces.append([Ironwork.box(Vector3(0.016, 0.012, 0.07), 0.005, cloth), turn * Transform3D(Basis.IDENTITY, Vector3(-0.03 + 0.02 * finger, 0, -0.08))])
				pieces.append([Ironwork.box(Vector3(0.018, 0.012, 0.05), 0.005, cloth), turn * Transform3D(Basis(Vector3.UP, -0.8), Vector3(0.052, 0, 0.0))])
		3:
			pieces.append([Ironwork.spun([Vector2(0.075, 0), Vector2(0.075, 0.07), Vector2(0.078, 0.072), Vector2(0.078, 0.09), Vector2(0, 0.092)], "#22355c r0.35 m0.3", 20), Vector3(-0.06, -0.095, 0.17)])
			pieces.append([Ironwork.box(Vector3(0.07, 0.012, 0.1), 0.003, "#6e2a22 r0.7"), Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.08, -0.089, 0.2))])


func _use(_player: Player, which: int) -> void:
	_slide(which, not _open[which], false)
	sound("moby_library_drawer", _drawers[which].position, -8.0, 0.85 if _open[which] else 0.95)
	if _open[which]:
		Captions.say(self, FINDS[which], 4.5)


func _slide(which: int, now: bool, at_once: bool) -> void:
	_open[which] = now
	_holds[which].prompt = "Close the drawer" if now else "Open the drawer"
	var to := 0.3 if now else 0.0
	if at_once:
		_drawers[which].position.z = to
	else:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_drawers[which], "position:z", to, 0.4)


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	var saved := state as Array
	for i: int in mini(saved.size(), 4):
		_slide(i, bool(saved[i]), true)
