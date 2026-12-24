class_name DeepAnimal
extends Node3D
## Base for the shy animals behind the portholes. It knows how long somebody
## has stood still at the glass, because that is all they want.

const FAR := 11.0

var tank: Tank
var species := ""
## Seconds the player has stood still in front of the glass.
var still_for := 0.0
var at := Vector3.ZERO
var clock := 0.0
## Seconds left of being startled.
var fright := 0.0

var _eye_was := Vector3.ZERO


func _init(new_tank: Tank) -> void:
	tank = new_tank


func _ready() -> void:
	add_to_group(&"sea_life")
	clock = randf() * 40.0
	tank.startled.connect(func(_where: Vector3) -> void: _on_startled())
	_build()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var eye := viewer()
	if not tank.awake or eye.distance_squared_to(tank.water.get_center()) > FAR * FAR:
		still_for = 0.0
		return
	clock += delta
	fright = maxf(fright - delta, 0.0)
	var moved := eye.distance_to(_eye_was) / maxf(delta, 0.001)
	_eye_was = eye
	var is_at_glass := eye.distance_to(front(0.0)) < 2.2
	still_for = still_for + delta if is_at_glass and moved < 0.12 and fright <= 0.0 else maxf(still_for - delta * 3.0, 0.0)
	_live(delta)


## The player's eyes, in the tank's space.
func viewer() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return tank.to_local(camera.global_position) if camera != null else front(-1.0)


## The middle of the round window, and so many meters behind it.
func front(deep: float) -> Vector3:
	var water := tank.water
	return Vector3(water.get_center().x, 1.6, water.position.z + deep)


func positions() -> PackedVector3Array:
	return PackedVector3Array([at])


func skin(shader: Shader, values := {}) -> ShaderMaterial:
	return tank.wet(shader, values)


func piece(mesh: Mesh, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


## A small living light that always faces the camera.
func spark(color: Color, wide: float, parent: Node3D = self) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var node := piece(quad, skin(preload("res://game/props/aquarium/soft_lure.gdshader"), {"color": color}), parent)
	node.scale = Vector3.ONE * wide
	node.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	return node


## A grid of points that a shader puts in place: UV is around and along.
static func sheet(tool: SurfaceTool, sides: int, steps: int, part: float) -> void:
	for i: int in steps:
		for side: int in sides:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				tool.set_uv(Vector2(float(side + step.x) / sides, float(i + step.y) / steps))
				tool.set_uv2(Vector2(part, 0))
				tool.add_vertex(Vector3.ZERO)


func _build() -> void:
	pass


func _live(_delta: float) -> void:
	pass


func _on_startled() -> void:
	fright = 6.0
	still_for = 0.0
