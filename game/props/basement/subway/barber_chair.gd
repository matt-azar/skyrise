extends Prop
## A porcelain and leather barber's chair. Its lever pumps it up, and the pedal
## lets it down. Whoever sits in it goes along.

const HIGH := 0.26

var raised := 0.0

var _top: Node3D
var _seat: Seat
var _lever: Node3D


func _ready() -> void:
	_top = pivot(Vector3.ZERO)
	rounded(Vector3(0.62, 0.14, 0.58), 0.05, Vector3(0, 0.56, 0), "#5a1c18 r0.35", _top)
	rounded(Vector3(0.58, 0.66, 0.12), 0.05, Vector3(0, 0.98, -0.31), "#5a1c18 r0.35", _top).rotation.x = -0.16
	rounded(Vector3(0.3, 0.16, 0.1), 0.04, Vector3(0, 1.42, -0.4), "#5a1c18 r0.35", _top)
	for x: float in [-0.36, 0.36]:
		rounded(Vector3(0.09, 0.05, 0.5), 0.02, Vector3(x, 0.82, 0.0), "#5a1c18 r0.35", _top)
		rounded(Vector3(0.07, 0.28, 0.44), 0.03, Vector3(x, 0.66, 0.0), "#efe9dc r0.15", _top)
	rounded(Vector3(0.46, 0.03, 0.3), 0.01, Vector3(0, 0.22, 0.56), "#b9b4a8 r0.25 m0.9", _top)
	tube([Vector3(-0.18, 0.5, 0.26), Vector3(-0.18, 0.24, 0.5)], 0.016, "#b9b4a8 r0.25 m0.9", _top)
	tube([Vector3(0.18, 0.5, 0.26), Vector3(0.18, 0.24, 0.5)], 0.016, "#b9b4a8 r0.25 m0.9", _top)
	cylinder(0.097, 0.5, Vector3(0, 0.3, 0), "#b9b4a8 r0.2 m0.9", _top)
	_seat = Seat.new()
	_seat.position = Vector3(0, 0.63, 0)
	_seat.size = Vector3(0.7, 1.5, 0.6)
	_top.add_child(_seat)
	_lever = pivot(Vector3(0.42, 0.3, 0.05))
	tube([Vector3.ZERO, Vector3(0.05, 0.24, 0.04), Vector3(0.06, 0.4, 0.06)], 0.012, "#b9b4a8 r0.25 m0.9", _lever)
	ball(0.026, Vector3(0.06, 0.41, 0.06), "#efe9dc r0.2", _lever)
	handle("Pump the chair", Vector3(0.16, 0.5, 0.3), Vector3(0.48, 0.52, 0.08), func(_player: Player) -> void: _pump())
	Blocks.light_from_probes(self)


func _pump() -> void:
	var down := raised >= HIGH - 0.01
	raised = 0.0 if down else raised + HIGH / 4.0
	sound("subway_air" if down else "subway_ratchet", Vector3(0, 0.4, 0), -14.0 if down else -8.0, 1.3 if down else 1.0)
	var pull := create_tween()
	pull.tween_property(_lever, ^"rotation:x", 0.5, 0.12)
	pull.tween_property(_lever, ^"rotation:x", 0.0, 0.2)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_top, ^"position:y", raised, 0.9 if down else 0.3)
	fact("subway_barber_chair")
