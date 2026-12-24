class_name PierFunHouseBarrel
extends PierFunHousePart
## The turning barrel, which lies along X. It carries whoever walks in it a little way up
## its side and tips their head over. The way through never closes.

const RADIUS := 1.15
const MIDDLE := 1.2
const LONG := 2.7
const SPEED := 0.55 # Radians a second.
const PULL := 0.62 # Metres a second at the bottom.
const STAVES := 28

var speed := SPEED

var _wanted := SPEED
var _drum: Node3D
var _rumble: AudioStreamPlayer3D
var _levers: Array[Node3D] = []


func build() -> void:
	_drum = pivot(Vector3(0, MIDDLE, 0))
	_make_staves()
	for x: float in [-1.0, 1.0]: # A lever by each mouth turns it the other way.
		var arm := pivot(Vector3(x * (LONG / 2.0 + 0.14), 1.19, 1.06))
		cylinder(0.014, 0.24, Vector3(x * 0.02, 0.1, 0), "#a8874a r0.6 m0.55", arm)
		ball(0.032, Vector3(x * 0.02, 0.23, 0), "#a8503f r0.75", arm)
		_levers.append(arm)
		handle("Turn the barrel the other way", Vector3(0.22, 0.5, 0.3), arm.position + Vector3(x * 0.05, 0.06, 0), _reverse)
		var label := words("THIS WAY\nTHAT WAY", 0.028, Vector3(x * (LONG / 2.0 + 0.137), 1.08, 1.06), Color("d8c79a"), "sign_light")
		label.rotation.y = PI / 2.0 * x
	_rumble = loop("loop_pier_fun_house_barrel", Vector3(0, 0.6, 0), -5.0, 11.0)


func _reverse(_player: Player) -> void:
	_wanted = -_wanted
	sound("pier_creak_1", Vector3.UP, -5.0)
	for arm: Node3D in _levers:
		create_tween().set_trans(Tween.TRANS_BACK).tween_property(arm, "rotation:x", 0.5 * signf(_wanted), 0.4)


func woke() -> void:
	_rumble.playing = awake
	if not awake and guide() != null:
		guide().lean(&"barrel")


func _process(delta: float) -> void:
	speed = move_toward(speed, _wanted, delta * 0.7)
	_drum.rotate_x(speed * delta)
	_rumble.pitch_scale = 0.7 + 0.3 * absf(speed) / SPEED


func _physics_process(delta: float) -> void:
	var at := visitor_at()
	var player := visitor()
	var inside := absf(at.x) < LONG / 2.0 and absf(at.z) < RADIUS and absf(at.y) < 0.8 and player.seat == null
	if inside and player.is_on_floor() and not player.frozen and player.station == null:
		# Carried up the side until their weight brings them back.
		var push := Vector3(0, 0, PULL * -speed / SPEED - at.z * 1.5) * delta
		if not player.test_move(player.global_transform, push):
			player.carry(push)
	if guide() != null:
		var tip := -at.z * 0.55 - 0.1 * speed / SPEED * -1.0 if inside else 0.0
		guide().lean(&"barrel", Quaternion(Vector3.RIGHT, tip * PierFunHouseGuide.strength()), 3.0)


## Staves in two colors that run round in a spiral, with iron hoops.
func _make_staves() -> void:
	const RINGS := 14
	var tools: Array[SurfaceTool] = []
	for id: String in ["pier_car_coral", "pier_car_cream"]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(id))
		tools.append(tool)
	var wide := TAU / STAVES
	for i: int in STAVES:
		var sunk := 0.014 if i % 2 == 0 else 0.0 # Every other stave stands a little proud.
		var next_sunk := 0.0 if i % 2 == 0 else 0.014
		for ring: int in RINGS:
			var x0 := -LONG / 2.0 + LONG * ring / RINGS
			var x1 := x0 + LONG / RINGS
			var tool := tools[posmod(i + ring * 2, STAVES) / 7 % 2]
			var a := _on_drum(i * wide, sunk)
			var b := _on_drum((i + 1) * wide, sunk)
			var c := _on_drum((i + 1) * wide, next_sunk)
			var inward := -_on_drum((i + 0.5) * wide, 0.0).normalized()
			_quad(tool, x0, x1, a, b, inward)
			_quad(tool, x0, x1, b, c, (a - b).normalized() * (1.0 if next_sunk > sunk else -1.0) * -1.0)
	for tool: SurfaceTool in tools:
		part(tool.commit(), Vector3.ZERO, _drum)
	for x: float in [-1.0, 0.0, 1.0]:
		var hoop: Array[Vector3] = []
		for i: int in 41:
			hoop.append(Vector3(x * LONG * 0.36, sin(TAU * i / 40.0) * (RADIUS + 0.004), cos(TAU * i / 40.0) * (RADIUS + 0.004)))
		tube(hoop, 0.018, "#3a3a3a r0.8 m0.4", _drum)


func _on_drum(angle: float, sunk: float) -> Vector3:
	return Vector3(0, sin(angle), cos(angle)) * (RADIUS + sunk)


func _quad(tool: SurfaceTool, x0: float, x1: float, a: Vector3, b: Vector3, normal: Vector3) -> void:
	var corners: Array[Vector3] = [a + Vector3.RIGHT * x0, b + Vector3.RIGHT * x0, b + Vector3.RIGHT * x1, a + Vector3.RIGHT * x1]
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0.0:
		order = [0, 2, 1, 0, 3, 2] # Godot's front faces wind clockwise.
	for i: int in order:
		tool.set_normal(normal)
		tool.add_vertex(corners[i])
