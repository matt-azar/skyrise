class_name LabTalksPendant
extends Prop
## The lamp over the interview table. Its cord hangs in reach of the chair, and the
## other room has a switch for it too. With it out, the glass is not quite one-way.

signal changed(lit: bool)

const GROUP := &"lab_talks_pendant"

var lit := true

var _light: OmniLight3D
var _glow: MeshInstance3D
var _cord: Node3D
var _pull: Interactable


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	part(LabTalksKit.join([[LabTalksKit.lathe([[0.03, 0.17], [0.045, 0.15], [0.05, 0.12], [0.12, 0.09], [0.21, 0.03], [0.225, 0.0]], "#a89a78 r0.4", 28), Vector3.ZERO],
		[LabTalksKit.lathe([[0.222, 0.0], [0.205, 0.028], [0.115, 0.085], [0.0, 0.1]], "#f0ead8 r0.5", 28), Vector3.ZERO],
		[LabTalksKit.pipe(0.05, 0.03, LabTalksKit.BAKELITE), Vector3(0, 0.18, 0)],
		[LabTalksKit.pipe(0.011, 0.66, LabTalksKit.ALUMINUM, 8), Vector3(0, 0.52, 0)], [LabTalksKit.pipe(0.11, 0.025, LabTalksKit.ALUMINUM, 20), Vector3(0, 0.84, 0)]]), Vector3.ZERO).visibility_range_end = 0.0
	_glow = part(LabTalksKit.ball(Vector3(0.07, 0.09, 0.07), "#fff0d0 g3", 14), Vector3(0, 0.045, 0))
	_light = lamp(Vector3(0, -0.03, 0), Color("ffe2b4"), 1.1, 3.2)
	_cord = pivot(Vector3(0.12, 0.06, 0.1))
	part(LabTalksKit.join([[LabTalksKit.pipe(0.0022, 0.3, "#cfc9b4 r0.8", 5), Vector3(0, -0.15, 0)], [LabTalksKit.lathe([[0, -0.335], [0.008, -0.325], [0.005, -0.3], [0, -0.298]], LabTalksKit.IVORY, 10), Vector3.ZERO]]), Vector3.ZERO, _cord)
	_pull = handle("", Vector3(0.12, 0.3, 0.12), Vector3(0.12, -0.16, 0.1), func(_player: Player) -> void: switch(not lit))
	_show()


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = bool(state)
	_show()


func switch(now: bool) -> void:
	lit = now
	sound("lab_talks_switch", _cord.position, -8.0)
	var pull := create_tween()
	pull.tween_property(_cord, "position:y", 0.04, 0.06)
	pull.tween_property(_cord, "position:y", 0.06, 0.12)
	_show()
	var interview := LabTalksInterview.of(self)
	if interview != null:
		interview.lamp_changed(lit)


func _show() -> void:
	_light.visible = lit
	_glow.mesh.surface_set_material(0, Blocks.material("#fff0d0 g3" if lit else "#d8d2c0 r0.3"))
	_pull.prompt = "Put out the lamp" if lit else "Light the lamp"
	changed.emit(lit)
