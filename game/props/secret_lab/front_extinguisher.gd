extends Prop
## A copper extinguisher on a bracket. It can be carried and puffed at things.

var _bottle: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	_bottle = part(_make(), Vector3(0, 0, 0.11))
	_handle = handle("Take the extinguisher", Vector3(0.28, 0.62, 0.26), Vector3(0, 0.28, 0.12), func(player: Player) -> void:
		if Hands.has(self, "lab_extinguisher"):
			Hands.of(player).discard()
			_bottle.show()
		elif _bottle.visible:
			_bottle.hide()
			Hands.of(player).take(_held())
		sound("lab_front_lever", Vector3.ZERO, -10.0, 1.3)
		_look())
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.autostart = true
	clock.timeout.connect(_look)
	add_child(clock)


func _look() -> void:
	if LabFrontKit.is_near(self, 5.0):
		_handle.prompt = "Hang the extinguisher up" if Hands.has(self, "lab_extinguisher") else ("Take the extinguisher" if _bottle.visible else "Look at the empty bracket")


func _held() -> Held:
	var held := Held.new(&"lab_extinguisher", "Extinguisher", Vector3(0.18, 0.55, 0.18))
	held.verb = "Puff"
	held.mass = 9.0
	held.pose = Transform3D(Basis.from_euler(Vector3(0.15, -0.5, 0.1)), Vector3(0.27, -0.66, -0.55))
	var mesh := MeshInstance3D.new()
	mesh.mesh = _bottle.mesh
	held.add_child(mesh)
	var puff := CPUParticles3D.new()
	puff.emitting = false
	puff.one_shot = true
	puff.amount = 26
	puff.lifetime = 0.9
	puff.explosiveness = 0.5
	puff.local_coords = false
	puff.position = Vector3(-0.09, 0.42, -0.06)
	puff.rotation.y = 0.5
	puff.direction = Vector3(-0.2, 0.25, -1)
	puff.spread = 9.0
	puff.initial_velocity_min = 2.5
	puff.initial_velocity_max = 4.0
	puff.damping_min = 2.5
	puff.damping_max = 3.5
	puff.gravity = Vector3(0, -0.6, 0)
	puff.scale_amount_min = 0.5
	puff.scale_amount_max = 1.4
	puff.mesh = Shapes.sphere(Vector3.ONE * 0.09, Blocks.material("#f2f0e6 r1 a0.22"), 8)
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	held.add_child(puff)
	held.on_use = func(player: Player) -> void:
		puff.restart()
		Sounds.play(player, "lab_front_powder", Vector3(0, 1.2, 0), -6.0, randf_range(0.93, 1.07))
	return held


func _make() -> ArrayMesh:
	return LabFrontKit.join([[Shapes.lathe(PackedVector2Array([Vector2(0.083, 0), Vector2(0.088, 0.012), Vector2(0.086, 0.03), Vector2(0.086, 0.38), Vector2(0.075, 0.43), Vector2(0.035, 0.46), Vector2(0.03, 0.475)]), Blocks.material("#b0693c r0.25 m0.95"), 22), Transform3D.IDENTITY],
		[Shapes.lathe(PackedVector2Array([Vector2(0.036, 0.475), Vector2(0.038, 0.5), Vector2(0.02, 0.512), Vector2(0, 0.515)]), Blocks.material("brass"), 18), Transform3D.IDENTITY],
		[Shapes.tube(PackedVector3Array([Vector3(-0.05, 0.505, 0), Vector3(-0.055, 0.54, 0), Vector3(0.055, 0.54, 0), Vector3(0.05, 0.505, 0)]), 0.007, Blocks.material("brass"), 8), Transform3D.IDENTITY],
		[Shapes.tube(PackedVector3Array([Vector3(0.03, 0.46, 0.02), Vector3(0.07, 0.47, 0.05), Vector3(0.1, 0.4, 0.06), Vector3(0.105, 0.22, 0.045), Vector3(0.1, 0.12, 0.04)]), 0.008, Blocks.material("#1a1a1b r0.8"), 8), Transform3D.IDENTITY],
		[Blocks.rounded_mesh(Vector3(0.1, 0.13, 0.012), 0.004, "brass"), LabFrontKit.at(0, 0.24, 0.082)]])
