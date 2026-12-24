class_name GarageWash
extends Prop
## The car wash. Drive in at one end and out at the other, along +X. It starts for a
## car, or for whoever pushes the button, and takes the dust of years off.

const LONG := 24.0
const BRUSH_AT := -1.5
const RINSE_AT := 3.2
const DRY_AT := 8.0
const RUNS := 20.0

var running := 0.0

var _brushes: Array[Node3D] = []
var _roller: Node3D
var _arms: Array[Node3D] = []
var _sprays: Array[GPUParticles3D] = []
var _noise: AudioStreamPlayer3D
var _blower: AudioStreamPlayer3D
var _go: MeshInstance3D
var _stop: MeshInstance3D
var _spin := 0.0
var _speed := 0.0
var _wet := {}


func _ready() -> void:
	for x: float in [-7.5, RINSE_AT]:
		_arch(x)
	for side: float in [-1.0, 1.0]:
		var arm := pivot(Vector3(BRUSH_AT, 0, side * 2.6))
		box(Vector3(0.14, 2.9, 0.14), Vector3(0, 1.45, side * 0.4), "#d9a32e r0.6", arm)
		box(Vector3(0.1, 0.1, 0.5), Vector3(0, 2.7, side * 0.2), "steel", arm)
		var brush := pivot(Vector3.ZERO, arm)
		_bristles(brush, 2.3, 0.42, false)
		_brushes.append(brush)
		_arms.append(arm)
	_roller = pivot(Vector3(BRUSH_AT + 1.6, 2.55, 0))
	var roll := pivot(Vector3.ZERO, _roller)
	_bristles(roll, 3.2, 0.40, true)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.16, 3.3, 0.16), Vector3(BRUSH_AT + 1.6, 1.65, side * 3.1), "#d9a32e r0.6")
		Blocks.add_shape(self, "Leg", Vector3(0.2, 3.3, 0.2), Vector3(BRUSH_AT + 1.6, 1.65, side * 3.1))
		Blocks.add_shape(self, "BrushLeg", Vector3(0.2, 2.9, 0.2), Vector3(BRUSH_AT, 1.45, side * 3.0))
	box(Vector3(0.16, 0.16, 6.3), Vector3(BRUSH_AT + 1.6, 3.35, 0), "#d9a32e r0.6")
	for z: float in [-1.5, 0.0, 1.5]: # Dryers.
		var nozzle := cylinder(0.3, 0.5, Vector3(DRY_AT, 3.0, z), "#5f8f96 r0.5 m0.3")
		nozzle.rotation.z = 0.5
		cylinder(0.24, 0.52, Vector3(DRY_AT, 2.995, z), "#0b0b0b r0.9").rotation.z = 0.5
	box(Vector3(0.3, 0.3, 5.0), Vector3(DRY_AT + 0.1, 3.35, 0), "#5f8f96 r0.5 m0.3")
	for spot: Array in [[-7.5, 2.6, -1.0], [-7.5, 2.6, 1.0], [BRUSH_AT, 2.4, 0.0], [RINSE_AT, 2.6, -1.0], [RINSE_AT, 2.6, 1.0]]:
		_sprays.append(_spray(Vector3(spot[0], spot[1], spot[2])))
	# The lamps and the button at the way in.
	var post := Vector3(-LONG / 2.0 - 0.1, 0, 3.75)
	rounded(Vector3(0.12, 0.62, 0.3), 0.02, post + Vector3(0, 2.35, 0), "#1b1c1c r0.6")
	_stop = ball(0.09, post + Vector3(-0.07, 2.5, 0), "#50110c r0.3")
	_go = ball(0.09, post + Vector3(-0.07, 2.22, 0), "#0f3a1a r0.3")
	rounded(Vector3(0.1, 0.34, 0.26), 0.02, post + Vector3(0, 1.25, 0), "#b3482a r0.5")
	cylinder(0.05, 0.05, post + Vector3(-0.06, 1.27, 0), "#1f7a3a r0.4").rotation.z = PI / 2.0
	var label := words("WASH", 0.05, post + Vector3(-0.052, 1.37, 0), Color("f2e6c6"), "bold")
	label.rotation.y = -PI / 2.0
	handle("Start the wash", Vector3(0.16, 0.36, 0.28), post + Vector3(-0.03, 1.25, 0), func(_player: Player) -> void:
		sound("garage_click", post + Vector3.UP * 1.2, -6.0, 0.8)
		start())
	_noise = loop("loop_garage_wash", Vector3(BRUSH_AT, 1.5, 0), 0.0, 40.0)
	_blower = loop("loop_garage_fan", Vector3(DRY_AT, 2.8, 0), 4.0, 32.0)
	Blocks.light_from_probes(self)
	Basement.of(self).power_changed.connect(func(on: bool) -> void:
		if not on:
			running = 0.0
		_show())
	_show()
	var timer := Timer.new()
	timer.wait_time = 0.3
	timer.autostart = true
	timer.timeout.connect(_look)
	add_child(timer)
	set_process(false)


func start() -> void:
	if not Basement.of(self).power():
		return
	if running <= 0.0:
		running = RUNS
		_noise.play()
		_blower.play()
		for spray: GPUParticles3D in _sprays:
			spray.emitting = true
		_show()
	running = RUNS
	set_process(true)


func _look() -> void:
	if _inside(_car()):
		start()


func _car() -> GarageCar:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	return (player.station as GarageDriver).car if player != null and player.station is GarageDriver else null


func _inside(car: GarageCar) -> bool:
	if car == null:
		return false
	var at := to_local(car.global_position)
	return absf(at.x) < LONG / 2.0 and absf(at.z) < 4.0 and absf(at.y) < 1.5


func _process(delta: float) -> void:
	running -= delta
	_speed = move_toward(_speed, 1.0 if running > 1.2 else 0.0, delta * 0.8)
	_spin += _speed * delta * 9.0
	var car := _car()
	var near_car := 99.0
	var at := Vector3.ZERO
	if _inside(car):
		at = to_local(car.global_position)
		near_car = at.x - BRUSH_AT
	# The brushes close on a car between them, and the roller rides over it.
	var half: float = car.spec.half if near_car < 90.0 else 0.95
	var long: float = float(car.spec.length) / 2.0 if near_car < 90.0 else 2.4
	var touching := near_car < 90.0 and absf(near_car) < long + 0.2
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var goal := side * (half + 0.36) + (at.z if touching else 0.0) if touching else side * 2.55
		_arms[i].position.z = lerpf(_arms[i].position.z, goal, 1.0 - exp(-4.0 * delta))
		_brushes[i].rotation.y = _spin * -side
	var over := near_car < 90.0 and absf(near_car - 1.6) < long + 0.2
	var ride := 2.55
	if over:
		var along := -(near_car - 1.6) * signf(car.global_basis.z.dot(global_basis.x)) # Along the car.
		var top: float = car.spec.roof if along < float(car.spec.cabin[0]) - 0.3 and along > float(car.spec.cabin[1]) else car.spec.hood
		ride = top + 0.36
	_roller.position.y = lerpf(_roller.position.y, ride, 1.0 - exp(-5.0 * delta))
	_roller.get_child(0).rotation.z = _spin
	if near_car < 90.0 and _speed > 0.5:
		var wet: float = _wet.get(car, 0.0)
		if at.x < DRY_AT - 2.0:
			wet = move_toward(wet, 1.0, delta * 0.8)
		else:
			wet = move_toward(wet, 0.12, delta * 0.45)
		var dust := car.dust
		if touching or over:
			dust = move_toward(dust, 0.02, delta * 0.22)
		_wet[car] = wet
		car.wash(dust, wet)
	_noise.volume_linear = _speed
	_blower.volume_linear = _speed * 1.4
	_drip(delta)
	if running <= 0.0 and _speed <= 0.0:
		_noise.stop()
		_blower.stop()
		_show()
		if _wet.is_empty():
			set_process(false)
	elif running <= 1.2:
		for spray: GPUParticles3D in _sprays:
			spray.emitting = false


## Cars dry by themselves once they are out.
func _drip(delta: float) -> void:
	for car: Variant in _wet.keys():
		if not is_instance_valid(car):
			_wet.erase(car)
			continue
		if not _inside(car as GarageCar):
			_wet[car] = maxf(float(_wet[car]) - delta * 0.05, 0.0)
			(car as GarageCar).wash((car as GarageCar).dust, _wet[car])
			if _wet[car] <= 0.0:
				_wet.erase(car)
				return


func _show() -> void:
	var power := Basement.of(self).power()
	_go.material_override = Blocks.material("#3dff7a r0.3 g3") if power and running <= 0.0 else null
	_stop.material_override = Blocks.material("#ff3a22 r0.3 g3") if power and running > 0.0 else null


func _arch(x: float) -> void:
	for side: float in [-1.0, 1.0]:
		tube([Vector3(x, 0.02, side * 2.5), Vector3(x, 2.5, side * 2.5), Vector3(x, 2.72, side * 2.35), Vector3(x, 2.78, side * 2.1), Vector3(x, 2.78, 0)], 0.045, "#7d9ea3 r0.35 m0.7")
		Blocks.add_shape(self, "Pipe", Vector3(0.12, 2.6, 0.12), Vector3(x, 1.3, side * 2.5))
		for y: float in [0.5, 1.0, 1.5, 2.0]:
			cylinder(0.02, 0.06, Vector3(x, y, side * 2.44), "brass").rotation.x = PI / 2.0


## A drum of soft strips, red and blue.
func _bristles(parent: Node3D, long: float, radius: float, lying: bool) -> void:
	var node := MultiMeshInstance3D.new()
	var strips := MultiMesh.new()
	strips.transform_format = MultiMesh.TRANSFORM_3D
	strips.use_colors = true
	var blade := Blocks.box_mesh(Vector3(radius - 0.05, 0.13, 0.02), "#ffffff r0.95").duplicate() as BoxMesh
	var cloth := (blade.material as StandardMaterial3D).duplicate() as StandardMaterial3D
	cloth.vertex_color_use_as_albedo = true
	blade.material = cloth
	strips.mesh = blade
	var rows := int(long / 0.14)
	strips.instance_count = rows * 14
	for row: int in rows:
		for i: int in 14:
			var angle := TAU * (i + row * 0.37) / 14.0
			var turn := Basis(Vector3.UP, angle)
			var up := (row + 0.5) / rows * long
			var place := Transform3D(turn, turn * Vector3(0.05 + (radius - 0.05) / 2.0, 0, 0) + Vector3.UP * up)
			strips.set_instance_transform(row * 14 + i, place)
			strips.set_instance_color(row * 14 + i, Color("8c2f1e") if (row / 4) % 2 == 0 else Color("27506e"))
	node.multimesh = strips
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	if lying:
		node.rotation.x = PI / 2.0
		node.position.z = -long / 2.0
	else:
		node.position.y = 0.25


func _spray(at: Vector3) -> GPUParticles3D:
	var made := GPUParticles3D.new()
	made.amount = 90
	made.lifetime = 0.7
	made.emitting = false
	made.visibility_aabb = AABB(Vector3(-2, -3, -3), Vector3(4, 4, 6))
	var how := ParticleProcessMaterial.new()
	how.direction = Vector3(0.1, -1, 0)
	how.spread = 38.0
	how.initial_velocity_min = 2.5
	how.initial_velocity_max = 4.5
	how.gravity = Vector3(0, -7, 0)
	how.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	how.emission_box_extents = Vector3(0.05, 0.05, 1.0)
	made.process_material = how
	var drop := QuadMesh.new()
	drop.size = Vector2(0.022, 0.15)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(0.62, 0.72, 0.75, 0.2)
	look.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	drop.material = look
	made.draw_pass_1 = drop
	made.position = at
	add_child(made)
	return made
