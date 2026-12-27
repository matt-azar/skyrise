extends Prop
## A porcelain and leather barber's chair. Its lever pumps it up, and then lets
## it down. Whoever sits in it goes along.

const HIGH := 0.18

var raised := 0.0

var _top: Node3D
var _seat: Seat
var _lever: Node3D


func _ready() -> void:
	part(SubwayModels.mesh("barber_chair", "Base"), Vector3.ZERO)
	_top = pivot(Vector3.ZERO)
	part(SubwayModels.mesh("barber_chair", "Top"), Vector3.ZERO, _top)
	_seat = Seat.new()
	_seat.position = Vector3(0, 0.63, 0)
	_seat.size = Vector3(0.7, 1.5, 0.6)
	_top.add_child(_seat)
	_lever = pivot(Vector3(0.2, 0.2, 0.0))
	part(SubwayModels.mesh("barber_chair", "Lever"), Vector3.ZERO, _lever)
	_lever.rotation.z = -0.5
	handle("Pump the chair", Vector3(0.18, 0.5, 0.3), Vector3(0.45, 0.42, 0.06), func(_player: Player) -> void: _pump())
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
