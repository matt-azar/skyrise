class_name LabHangarExtinguisher
extends Prop
## A fire extinguisher on its bracket. It can be taken down and used.

var _bottle: Held
var _handle: Interactable
var _cloud: CPUParticles3D


func _ready() -> void:
	_bottle = Held.new(&"lab_extinguisher", "Fire extinguisher", Vector3(0.2, 0.55, 0.2))
	_bottle.verb = "Squeeze"
	_bottle.pose = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(0.26, -0.62, -0.55))
	LabHangarKit.model(_bottle, "bottle")
	_cloud = CPUParticles3D.new()
	_cloud.emitting = false
	_cloud.amount = 24
	_cloud.lifetime = 1.3
	_cloud.one_shot = true
	_cloud.explosiveness = 0.35
	_cloud.local_coords = false
	_cloud.direction = Vector3(1, 0.05, 0)
	_cloud.spread = 9.0
	_cloud.initial_velocity_min = 2.0
	_cloud.initial_velocity_max = 3.2
	_cloud.damping_min = 1.5
	_cloud.damping_max = 2.2
	_cloud.gravity = Vector3(0, -0.25, 0)
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(0.6, 1.0))
	grow.add_point(Vector2(1, 0.0))
	_cloud.scale_amount_curve = grow
	_cloud.mesh = Shapes.sphere(Vector3.ONE * 0.16, Blocks.material("#eeeeea r1"), 8)
	_cloud.position = Vector3(0.12, 0.42, 0)
	_bottle.add_child(_cloud)
	_bottle.on_use = func(_player: Player) -> void:
		Sounds.play(_bottle, "plant_hiss", Vector3.ZERO, -4.0, 1.2)
		_cloud.restart()
		_cloud.emitting = true
	_hang()
	_handle = handle("Take the fire extinguisher", Vector3(0.3, 0.65, 0.3), Vector3(0, 1.05, 0.12), func(player: Player) -> void:
		sound("lab_hangar_clank_1", Vector3(0, 1, 0.1), -12.0)
		if Hands.has(self, "lab_extinguisher"):
			_bottle = Hands.of(player).give()
			_hang()
			_handle.prompt = "Take the fire extinguisher"
		elif _bottle.get_parent() == self:
			Hands.of(player).take(_bottle)
			_handle.prompt = "Hang up the fire extinguisher")


func _hang() -> void:
	add_child(_bottle)
	_bottle.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.8, 0.13))
