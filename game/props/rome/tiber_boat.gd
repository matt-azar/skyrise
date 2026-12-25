extends Prop
## A boat tied to the quay. It rocks, more when somebody steps in, and an oar can be dipped
## from the seat.

const HULL := "res://art/models/rome_tiber_boat/rome_tiber_boat.glb"

var hull: Node3D
var seat: Seat
var dips := 0

var _oar: Node3D
var _time := 0.0
var _rock := 0.0
var _dip := 0.0


func _ready() -> void:
	hull = pivot(Vector3.ZERO)
	var shell := (load(HULL) as PackedScene).instantiate() as Node3D
	hull.add_child(shell)
	Blocks.light_from_probes(shell)
	seat = Seat.new()
	seat.name = "Bench"
	seat.position = Vector3(0, 0.17, 0.83)
	seat.rotation.y = PI # Toward the bow.
	seat.size = Vector3(1.1, 0.8, 1.9)
	hull.add_child(seat)
	seat.used.connect(func(_player: Player) -> void:
		_rock = 1.0
		sound("rome_tiber_wade", Vector3.ZERO, -4.0, 0.7)
		set_process(true))
	# An oar in its thong, a lantern on the stem, a net, and somebody's supper.
	_oar = pivot(Vector3(0.56, 0.36, 0.10), hull)
	var shaft := pivot(Vector3.ZERO, _oar)
	shaft.rotation = Vector3(0, 0.25, -0.42)
	cylinder(0.018, 1.9, Vector3(0.28, 0, 0), "#6b4a2f r0.75", shaft).rotation.z = PI / 2.0
	rounded(Vector3(0.48, 0.02, 0.13), 0.008, Vector3(1.36, 0, 0), "#7a5836 r0.75", shaft)
	cylinder(0.026, 0.05, Vector3.ZERO, "#2a211a r1", _oar)
	var ways: Array[Vector3] = [Vector3(0, 0.70, -1.55), Vector3(0, 0.82, -1.62), Vector3(0, 0.78, -1.72)]
	tube(ways, 0.008, "#34322f r0.6 m0.6", hull)
	lathe([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.055, 0.02), Vector2(0.05, 0.03)], Vector3(0, 0.60, -1.72), "#7a5a30 r0.42 m0.85", hull)
	lathe([Vector2(0.06, 0.0), Vector2(0.035, 0.05), Vector2(0.0, 0.06)], Vector3(0, 0.74, -1.72), "#7a5a30 r0.42 m0.85", hull)
	for i: int in 3:
		var a := TAU * i / 3.0
		cylinder(0.004, 0.13, Vector3(cos(a) * 0.05, 0.68, -1.72 + sin(a) * 0.05), "#7a5a30 r0.42 m0.85", hull)
	RomeFlame.add(hull, Vector3(0, 0.625, -1.72), 0.085)
	lamp(Vector3(0, 0.75, -1.72), Color("ffb066"), 0.7, 4.0, hull)
	for i: int in 5:
		var loop_ways: Array[Vector3] = []
		for k: int in 13:
			var a := TAU * k / 12.0
			loop_ways.append(Vector3(cos(a) * (0.17 + 0.03 * sin(k * 2.1 + i)) + 0.03 * i, -0.04 + 0.022 * i, -0.42 + sin(a) * (0.15 + 0.02 * cos(k * 1.7 + i * 2))))
		tube(loop_ways, 0.013, "#7d6b4c r1", hull)
	rounded(Vector3(0.22, 0.05, 0.13), 0.02, Vector3(-0.28, 0.20, -0.05), "#8a5c30 r0.95", hull) # Bread
	handle("Dip the oar", Vector3(0.5, 0.35, 0.7), Vector3(0.72, 0.30, 0.0), func(_player: Player) -> void: _row(), hull)


func _row() -> void:
	dips += 1
	_dip = 1.0
	_rock = maxf(_rock, 0.5)
	set_process(true)
	sound("rome_tiber_stroke_1", Vector3(1.6, 0, -0.2), -6.0, 0.8)
	var river := RomeTiberRiver.of(self)
	if river != null:
		river.ring(to_global(Vector3(1.7, 0, -0.4)), 1.0)
	if dips % 6 == 0:
		Captions.say(self, "The rope holds the boat at the bank.")


func _process(delta: float) -> void:
	_time += delta
	_rock = move_toward(_rock, 0.25, delta * 0.22)
	_dip = move_toward(_dip, 0.0, delta * 0.9)
	var river := RomeTiberRiver.of(self)
	var lift := river.level - RomeTiberRiver.LOW if river != null else 0.0
	hull.position.y = lift + sin(_time * 0.9) * 0.012
	hull.rotation = Vector3(sin(_time * 0.8) * 0.016, sin(_time * 0.31) * 0.03, sin(_time * 1.25) * 0.075 * _rock)
	_oar.rotation = Vector3(0, sin(_dip * PI) * 0.7, -sin(_dip * PI) * 0.18)
