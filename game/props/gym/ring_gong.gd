extends GymRingProp
## A steel gong in a white frame. Hit again soon and it gets louder.
##
## The origin is on the floor, and the gong faces +Z.

const TOP := 1.72
const SIZE := 0.42

var _plate: Node3D
var _swing := 0.0
var _speed := 0.0
var _heat := 0.0
var _mallet: Node3D


func _ready() -> void:
	_plate = pivot(Vector3(0, TOP, 0))
	var face := lathe([Vector2(0, 0.006), Vector2(0.39, -0.004), Vector2(SIZE - 0.006, -0.05), Vector2(SIZE, -0.05), Vector2(0.4, 0), Vector2(0.36, 0.006), Vector2(0.2, 0.014), Vector2(0.09, 0.012), Vector2(0.07, 0.028), Vector2(0, 0.03)],
			Vector3(0, -0.6, 0), "#a9b0b8 r0.36 m1", _plate)
	face.rotation.x = PI / 2.0
	for i: int in 3: # Rings from the hammering.
		var ring_mesh := lathe([Vector2(0.156 + i * 0.075, 0.0), Vector2(0.153 + i * 0.075, 0.0015), Vector2(0.15 + i * 0.075, 0.0)], Vector3(0, -0.6, 0.0135 - i * 0.0025), "#7f8790 r0.4 m1", _plate)
		ring_mesh.rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.24, 0, -0.02), Vector3(side * 0.2, -0.26, -0.03)], 0.004, "#e4572e r0.8", _plate)
	_mallet = pivot(Vector3(0.62, 0.95, 0.06))
	cylinder(0.011, 0.36, Vector3(0, -0.14, 0), "maple", _mallet)
	lathe([Vector2(0, -0.045), Vector2(0.03, -0.045), Vector2(0.045, -0.02), Vector2(0.045, 0.02), Vector2(0.03, 0.045), Vector2(0, 0.045)], Vector3(0, 0.07, 0), "#f1ece0 r0.95", _mallet).rotation.x = PI / 2.0
	handle("Strike the gong", Vector3(0.86, 0.86, 0.14), Vector3(0, TOP - 0.6, 0), func(_by: Player) -> void: strike())
	set_process(false)


func strike() -> void:
	_heat = minf(_heat + 0.34, 1.0)
	_speed -= 0.7 + _heat
	sound(S + "gong", Vector3(0, TOP - 0.6, 0), -9.0 + _heat * 10.0, 1.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_mallet, "position", Vector3(0.12, TOP - 0.72, 0.16), 0.1)
	tween.tween_property(_mallet, "position", Vector3(0.62, 0.95, 0.06), 0.5)
	set_process(true)
	if _heat > 0.95:
		tell("Every bowl in the room is humming.", 2.5)
	GymClub.tell(self, &"gong")
	fact("gym_ring_gong")


func _process(delta: float) -> void:
	_heat = maxf(_heat - delta * 0.12, 0.0)
	_speed += (-_swing * 14.0 - _speed * 0.8) * delta
	_swing = clampf(_swing + _speed * delta, -0.35, 0.35)
	_plate.rotation.x = -_swing
	if absf(_swing) + absf(_speed) < 0.004 and _heat <= 0.0:
		_plate.rotation.x = 0.0
		set_process(false)
