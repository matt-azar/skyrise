extends Prop
## A hamster's cage and the pipes that lead from it along the wall. The wheel
## turns until someone watches it.

const Stock := preload("res://game/props/mall/east16/stock.gd")
const FULL_SPEED := 6.5

## Corners of the pipes, from the cage to the far nest.
@export var path: Array = []
@export var wheel := Vector3(0, 1.3, 0)
@export var cup := Vector3(0.3, 1.0, 0.1)

## Radians a second.
var speed := FULL_SPEED
## How far along the pipes whoever it is has got, from 0 to 1.
var along := 0.0

var _wheel: Node3D
var _squeal: AudioStreamPlayer3D
var _points: Array[Vector3] = []
var _length := 0.0
var _flaps: Array[Node3D] = []
var _at: Array[float] = []
var _swing: Array[float] = []
var _running := 0.0 # Which way, while in the pipes.
var _rest := 5.0
var _step := 0.0
var _seeds: Node3D
var _full := false


func _ready() -> void:
	_wheel = pivot(wheel)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#d86c9c r0.35"))
	for z: float in [-0.045, 0.045]:
		var ring := PackedVector3Array()
		for i: int in 33:
			ring.append(Vector3(cos(TAU * i / 32.0), sin(TAU * i / 32.0), 0) * 0.15 + Vector3(0, 0, z))
		tool.append_from(Shapes.loose(Shapes.tube(ring, 0.006, null, 6)), 0, Transform3D.IDENTITY)
	for i: int in 24:
		tool.append_from(Shapes.loose(Stock.block(Vector3(0.012, 0.006, 0.09))), 0, Transform3D(Basis(Vector3.BACK, TAU * i / 24.0 + PI / 2), Vector3(cos(TAU * i / 24.0), sin(TAU * i / 24.0), 0) * 0.15))
	for i: int in 3:
		tool.append_from(Shapes.loose(Stock.block(Vector3(0.3, 0.012, 0.008))), 0, Transform3D(Basis(Vector3.BACK, PI * i / 3.0), Vector3(0, 0, -0.045)))
	part(tool.commit(), Vector3.ZERO, _wheel)
	_squeal = loop("loop_mall_wheel", wheel, -12.0, 11.0)
	for corner: Array in path:
		_points.append(Vector3(corner[0], corner[1], corner[2]))
	for i: int in range(1, _points.size()):
		_length += _points[i].distance_to(_points[i - 1])
	for i: int in 5: # Little doors in the pipes that swing as something goes by.
		var share := 0.12 + i * 0.19
		var flap := pivot(_place(share))
		cylinder(0.046, 0.004, Vector3(0, -0.046, 0), "#f0b040 r0.3 a0.85", flap).rotation.z = PI / 2
		flap.position.y += 0.046
		flap.rotation.y = PI / 2 if absf((_place(share + 0.01) - _place(share)).z) > 0.01 else 0.0
		_flaps.append(flap)
		_at.append(share)
		_swing.append(0.0)
	handle("Tap the pipe", Vector3(1.6, 0.3, 0.2), _place(0.5) + Vector3(0, 0, 0.06), func(_player: Player) -> void:
		sound("museum_glass_tap", _place(0.5), -8.0, 1.3)
		scurry())
	_seeds = pivot(cup)
	for i: int in 9:
		ball(0.008, Vector3(cos(i * 2.4) * 0.003 * i, 0.004 + (i % 3) * 0.004, sin(i * 2.4) * 0.003 * i), "#8a6a3a r0.8" if i % 2 else "#2a2420 r0.6", _seeds)
	_seeds.visible = false
	handle("Fill the seed cup", Vector3(0.14, 0.12, 0.14), cup, func(_player: Player) -> void:
		sound("mall_kibble", cup, -12.0, 1.5)
		_full = true
		_seeds.visible = true)


## Runs to the other end, wherever it is now.
func scurry() -> void:
	_running = 1.0 if along < 0.5 else -1.0


func _process(delta: float) -> void:
	if not Stock.near(self, 12.0):
		if _squeal.playing:
			_squeal.stop()
		return
	var spot := to_global(wheel)
	# The wheel is empty while something is in the pipes.
	var wanted := 0.0 if Stock.watched(self, spot, 17.0, 6.0) or along > 0.02 else FULL_SPEED
	speed = move_toward(speed, wanted, delta * (4.0 if wanted == 0.0 else 1.6))
	_wheel.rotate_z(-speed * delta)
	if speed > 0.4:
		if not _squeal.playing:
			_squeal.play()
		_squeal.pitch_scale = clampf(speed / FULL_SPEED, 0.35, 1.1)
		_squeal.volume_db = -14.0 + linear_to_db(clampf(speed / FULL_SPEED, 0.05, 1.0))
	elif _squeal.playing:
		_squeal.stop()
	if _full and not Stock.watched(self, to_global(cup), 25.0, 6.0):
		_rest -= delta * 2.0
		if _rest < 0.0 and along < 0.02:
			_full = false
			_seeds.visible = false
			sound("crunch", cup, -20.0, 1.8)
			_rest = 6.0
	if _running == 0.0:
		_rest -= delta
		if _rest < 0.0:
			_rest = randf_range(9.0, 18.0)
			scurry()
	else:
		var before := along
		along = clampf(along + _running * delta * 0.75 / _length, 0.0, 1.0)
		_step -= delta
		if _step < 0.0:
			_step = randf_range(0.28, 0.5)
			sound("mall_rustle_%d" % (randi() % 3), _place(along), -11.0, randf_range(1.0, 1.3))
		for i: int in _flaps.size():
			if (before - _at[i]) * (along - _at[i]) <= 0.0:
				_swing[i] = 1.2 * _running
		if along == 0.0 or along == 1.0:
			_running = 0.0
	for i: int in _flaps.size():
		if _swing[i] != 0.0:
			_swing[i] = move_toward(_swing[i], 0.0, delta * 1.1)
			_flaps[i].rotation.z = _swing[i] * cos(_swing[i] * 12.0)


func _place(share: float) -> Vector3:
	var left := clampf(share, 0.0, 1.0) * _length
	for i: int in range(1, _points.size()):
		var piece := _points[i].distance_to(_points[i - 1])
		if left <= piece:
			return _points[i - 1].lerp(_points[i], left / piece)
		left -= piece
	return _points[-1]
