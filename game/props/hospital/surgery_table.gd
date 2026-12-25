class_name HospitalSurgeryTable
extends Prop
## The operating table: three leather cushions on a chrome pillar. A crank at its foot
## raises it, a wheel at its side tips it, and it can be lain on, looking up into the
## great lamp. The head is at -z.

const LOW := 0.78
const RISE := 0.2

var height := 0.0 ## 0 to 1
var tip := 0 ## -1 head down, 0 level, 1 head up

var seat: Seat

var _top: Node3D
var _pillar: Node3D
var _crank: Node3D
var _wheel: Node3D
var _blanket: Node3D


func _ready() -> void:
	_pillar = pivot(Vector3(0, 0.3, 0))
	cylinder(0.07, 0.62, Vector3.ZERO, HospitalSurgery.STEEL, _pillar)
	_top = pivot(Vector3(0, LOW, 0))
	var still := pivot(Vector3.ZERO, _top)
	rounded(Vector3(0.5, 0.05, 1.7), 0.015, Vector3(0, 0.0, 0), HospitalSurgery.STEEL, still)
	for part_of: Array in [[0.44, -0.72], [0.8, -0.085], [0.66, 0.66]]:
		rounded(Vector3(0.56, 0.075, part_of[0]), 0.028, Vector3(0, 0.062, part_of[1]), HospitalSurgery.LEATHER, still)
	for side: float in [-1.0, 1.0]:
		HospitalSurgery.bar(still, [Vector3(side * 0.305, 0.0, -0.8), Vector3(side * 0.305, 0.0, 0.92)], 0.011, HospitalSurgery.STEEL, 8)
		for spot: float in [-0.7, 0.0, 0.8]:
			HospitalSurgery.bar(still, [Vector3(side * 0.24, 0.0, spot), Vector3(side * 0.305, 0.0, spot)], 0.008, HospitalSurgery.STEEL, 6)
		rounded(Vector3(0.012, 0.004, 0.76), 0.0015, Vector3(side * 0.274, 0.1, -0.085), "#3a100c r0.6", still)
	rounded(Vector3(0.4, 0.085, 0.27), 0.04, Vector3(0, 0.135, -0.77), HospitalSurgery.LINEN, still)
	HospitalSurgery.weld(still)
	_blanket = pivot(Vector3.ZERO, _top)
	for i: int in 9:
		rounded(Vector3(0.6, 0.022, 0.128), 0.008, Vector3(0, 0.112, -0.22 + i * 0.125), HospitalSurgery.COBALT_CLOTH if i in [1, 7] else HospitalSurgery.LINEN, _blanket)
		for side: float in [-1.0, 1.0]:
			rounded(Vector3(0.012, 0.13, 0.128), 0.004, Vector3(side * 0.302, 0.052, -0.22 + i * 0.125), HospitalSurgery.COBALT_CLOTH if i in [1, 7] else HospitalSurgery.LINEN, _blanket)
	HospitalSurgery.weld(_blanket)
	_blanket.hide()
	_crank = pivot(Vector3(0, 0.55, 0.62))
	HospitalSurgery.bar(_crank, [Vector3(0, 0, -0.5), Vector3(0, 0, 0.1), Vector3(0.09, 0, 0.1), Vector3(0.09, 0, 0.18)], 0.009, HospitalSurgery.STEEL)
	HospitalSurgery.bar(_crank, [Vector3(0.09, 0, 0.13), Vector3(0.09, 0, 0.21)], 0.016, HospitalSurgery.WOOD, 12)
	_wheel = pivot(Vector3(0.36, 0.6, 0.12))
	HospitalSurgery.bar(_wheel, [Vector3(-0.3, 0, 0), Vector3(0.03, 0, 0)], 0.011, HospitalSurgery.STEEL)
	var rim := pivot(Vector3(0.02, 0, 0), _wheel)
	rim.rotation.y = PI / 2
	HospitalSurgery.bar(rim, HospitalSurgery.hoop(0.085, 28), 0.01, HospitalSurgery.ENAMEL)
	for i: int in 3:
		HospitalSurgery.bar(rim, [Vector3.ZERO, Vector3(cos(TAU * i / 3.0), sin(TAU * i / 3.0), 0) * 0.08], 0.006, HospitalSurgery.STEEL, 6)
	handle("Crank the table", Vector3(0.3, 0.3, 0.22), Vector3(0, 0.55, 0.8), func(_player: Player) -> void: crank())
	handle("Tip the table", Vector3(0.14, 0.24, 0.24), Vector3(0.38, 0.6, 0.12), func(_player: Player) -> void: tilt_over())
	seat = Seat.new()
	seat.name = "Seat1"
	seat.size = Vector3(0.6, 0.5, 1.8)
	seat.position = Vector3(0, LOW + 0.27 - Seat.EYE.y, -0.78 - Seat.EYE.z)
	add_child(seat)
	seat.prompt = "Lie down"
	var space := seat.get_node(^"Shape") as CollisionShape3D # The whole table, and not only its head.
	space.position = Vector3(0, LOW + 0.12 - seat.position.y, -seat.position.z)
	seat.used.connect(func(player: Player) -> void: _look_up.call_deferred(player))
	remember()
	_place(true)


func capture() -> Variant:
	return {"height": height, "tip": tip, "blanket": _blanket.visible}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	height = float(saved.get("height", 0.0))
	tip = int(saved.get("tip", 0))
	_blanket.visible = bool(saved.get("blanket", false))
	_place(true)


func crank() -> void:
	height = height + 0.34 if height < 0.95 else 0.0
	height = minf(height, 1.0)
	sound("hospital_surgery_crank", _crank.position, -8.0)
	create_tween().tween_property(_crank, "rotation:z", _crank.rotation.z + TAU, 0.8).set_trans(Tween.TRANS_SINE)
	_place(false)


func tilt_over() -> void:
	tip = tip + 1 if tip < 1 else -1
	sound("hospital_surgery_crank", _wheel.position, -10.0, 0.8)
	create_tween().tween_property(_wheel, "rotation:x", _wheel.rotation.x + PI, 0.8).set_trans(Tween.TRANS_SINE)
	_place(false)


func set_blanket(now: bool) -> void:
	_blanket.visible = now


## Lays the visitor down, as the anesthetist does.
func lay_down(player: Player) -> void:
	seat.use(player)


func _look_up(player: Player) -> void:
	sound("museum_cloth", Vector3(0, 0.9, 0), -12.0)
	if player.seat == seat:
		player.pitch = 1.2
		await get_tree().create_timer(0.1, false).timeout
		var lamp := HospitalSurgery.other(self, "Lamp") as HospitalSurgeryLamp
		if lamp != null and lamp.turn > 0.0 and player.seat == seat and is_inside_tree():
			lamp.swing_over()


func _place(at_once: bool) -> void:
	var up := LOW + height * RISE
	var lean := -tip * 0.14
	# Eyes stay above the pillow however the table leans.
	var eyes := Basis(Vector3.RIGHT, lean) * Vector3(0, 0.27, -0.78)
	var lie := Vector3(0, up - Seat.EYE.y, -Seat.EYE.z) + eyes
	if at_once:
		_top.position.y = up
		_top.rotation.x = lean
		_pillar.position.y = up - 0.33
		seat.position = lie
		return
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_top, "position:y", up, 0.9)
	tween.tween_property(_top, "rotation:x", lean, 0.9)
	tween.tween_property(_pillar, "position:y", up - 0.33, 0.9)
	tween.tween_property(seat, "position", lie, 0.9)
