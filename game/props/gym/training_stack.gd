class_name GymStack
extends GymLift
## A machine with a weight stack: the pin says how many plates come along. `press`
## makes it the leg press, and otherwise it is the pulldown.

@export var press := false

const PLATE := 0.042
const WIDE := 0.24

var pinned := 4

var _plates: Array[MeshInstance3D] = []
var _pin: MeshInstance3D
var _bar: Node3D
var _cable: MeshInstance3D
var _rod: MeshInstance3D
var _pedals: Node3D


func count() -> int:
	return 15 if press else 14


func step() -> int:
	return 20 if press else 10


## The bottom middle of the stack.
func base() -> Vector3:
	return Vector3(-0.62, 0.3, -0.42) if press else Vector3(0, 0.3, -0.62)


func _ready() -> void:
	remember()
	for i: int in count():
		var node := part(_plate_mesh(i), Vector3.ZERO)
		_plates.append(node)
	_rod = cylinder(0.009, 1.0, Vector3.ZERO, "#cfd2d6 r0.26 m0.5")
	_pin = part(_pin_mesh(), Vector3.ZERO)
	if press:
		hardest = 380.0
		out_seconds = 1.0
		_pedals = pivot(Vector3(0, 0.62, -0.5))
		var shoe := BowlingAssembly.new()
		for side: float in [-1.0, 1.0]:
			shoe.rounded(Vector3(0.17, 0.3, 0.03), 0.012, Vector3(side * 0.13, 0.06, 0), "#1d1f24 r0.8", Vector3(-14, 0, 0))
			for i: int in 5:
				shoe.box(Vector3(0.14, 0.008, 0.006), Vector3(side * 0.13, -0.03 + i * 0.045, 0.02 - i * 0.012 + 0.012), "#f2b632 r0.6", Vector3(-14, 0, 0))
		shoe.cylinder(0.02, 0.44, Vector3(0, 0.04, -0.03), "#cfd2d6 r0.26 m0.5", Vector3(0, 0, 90))
		for side: float in [-1.0, 1.0]:
			shoe.tube([Vector3(side * 0.2, 0.04, -0.03), Vector3(side * 0.2, -0.36, 0.1)] as Array[Vector3], 0.016, "#cfd2d6 r0.26 m0.5")
		part(shoe.build(), Vector3.ZERO, _pedals)
		build_lift("Sit and press", "Hold [Space] to push, let go when your legs are straight      [Esc]  Stand up", Vector3(0.5, 1.0, 0.7), Vector3(0, 0.6, 0.55))
	else:
		hardest = 260.0
		_bar = pivot(Vector3(0, 1.86, 0.02))
		var pull := BowlingAssembly.new()
		pull.tube([Vector3(-0.56, -0.1, 0.02), Vector3(-0.46, -0.02, 0), Vector3(-0.3, 0, 0), Vector3(0.3, 0, 0), Vector3(0.46, -0.02, 0), Vector3(0.56, -0.1, 0.02)] as Array[Vector3], 0.014, "#cfd2d6 r0.26 m0.5", 12)
		for side: float in [-1.0, 1.0]:
			pull.cylinder(0.019, 0.13, Vector3(side * 0.51, -0.06, 0.012), "#1d1f24 r0.8", Vector3(0, 0, side * 39.0))
		pull.cylinder(0.012, 0.09, Vector3(0, 0.045, 0), "#cfd2d6 r0.26 m0.5")
		part(pull.build(), Vector3.ZERO, _bar)
		_cable = cylinder(0.0035, 1.0, Vector3.ZERO, "#1d1f24 r0.5")
		build_lift("Sit and pull down", "Hold [Space] to pull, let go at the chest      [Esc]  Stand up", Vector3(0.6, 0.9, 0.5), Vector3(0, 0.75, 0.22))
	var tall := count() * PLATE
	GymOffer.add(self, Vector3(WIDE + 0.06, tall, 0.2), base() + Vector3(0, tall / 2.0, 0.08), _ask, _set_pin)
	show_part(0.0, 0.0)


func capture() -> Variant:
	return pinned


func restore(state: Variant) -> void:
	pinned = clampi(int(state), 1, count())
	show_part(0.0, 0.0)


func pounds() -> float:
	return pinned * step()


func _ask() -> String:
	return "" if lift.in_use() else "Move the pin (%d lb)" % int(pounds())


## The pin goes into the plate the player looks at.
func _set_pin(player: Player) -> void:
	var from := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	var hit := from + way * ((base().z + 0.13 - from.z) / minf(way.z, -0.01))
	var number := clampi(count() - floori((hit.y - base().y) / PLATE), 1, count())
	pinned = number if number != pinned else pinned % count() + 1
	sound("gym_training_pin", base() + Vector3(0, 0.3, 0.1), -7.0)
	show_part(0.0, 0.0)


func show_part(share: float, _speed: float) -> void:
	var lifted := share * (0.42 if not press else 0.3)
	var tall := count() * PLATE
	for i: int in count():
		var y := tall - (i + 0.5) * PLATE
		_plates[i].position = base() + Vector3(0, y + (lifted if i < pinned else 0.0), 0)
	_pin.position = base() + Vector3(0, tall - (pinned - 0.5) * PLATE + lifted, 0.085)
	var top := 2.04 - base().y
	_rod.scale.y = maxf(top - tall - lifted, 0.01)
	_rod.position = base() + Vector3(0, (top + tall + lifted) / 2.0, 0)
	if press:
		_pedals.position = Vector3(0, 0.62, -0.42 - share * 0.24)
		return
	_bar.position = Vector3(0, 1.86 - share * 0.72, 0.02 + share * 0.12)
	var from := Vector3(0, 2.1, -0.02)
	var to := _bar.position + Vector3(0, 0.085, 0)
	_cable.position = (from + to) / 2.0
	_cable.basis = Basis(Quaternion(Vector3.UP, (from - to).normalized())).scaled_local(Vector3(1, from.distance_to(to), 1))


func eye(share: float) -> Transform3D:
	if press:
		return looking(Vector3(0, 1.15, 0.5 + share * 0.03), Vector3(0, 0.62, -0.7))
	return looking(Vector3(0, 1.28 - share * 0.02, 0.34), Vector3(0, 1.62 - share * 0.34, -0.7))


func landed(_good: bool) -> void:
	sound("gym_training_stack", base() + Vector3(0, 0.4, 0), -7.0, 1.0 - pounds() / hardest * 0.2)


func _plate_mesh(i: int) -> Mesh:
	var made := BowlingAssembly.new()
	made.rounded(Vector3(WIDE, PLATE - 0.004, 0.13), 0.005, Vector3.ZERO, "#1c2b4a r0.45" if i > 0 else "#f2b632 r0.45")
	made.cylinder(0.007, 0.002, Vector3(0, 0, 0.0655), "#050608 r0.9", Vector3(90, 0, 0), 10)
	made.text(str((i + 1) * step()), 0.022, Vector3(-0.07, 0, 0.0662), "#f1ece0 r0.6" if i > 0 else "#1c2b4a r0.6", "bold")
	return made.build()


func _pin_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.cylinder(0.0055, 0.05, Vector3(0, 0, 0), "#cfd2d6 r0.26 m0.5", Vector3(90, 0, 0), 10)
	made.ball(Vector3.ONE * 0.028, Vector3(0, 0, 0.03), "#e4572e r0.35")
	return made.build()
