class_name HauntedArc
extends MeshInstance3D
## Lightning between two points of its parent, drawn anew many times a second.

const PACE := 0.045

var from := Vector3.ZERO
var to := Vector3.UP
## How far it strays, as a part of its length.
var wander := 0.12
var width := 0.012
var steps := 14
var on := false:
	set(value):
		on = value
		visible = value

var _wait := 0.0
var _strip := ImmediateMesh.new()

static var _light: StandardMaterial3D


static func add_to(parent: Node3D, start: Vector3, end: Vector3, thick := 0.012) -> HauntedArc:
	var arc := HauntedArc.new()
	arc.from = start
	arc.to = end
	arc.width = thick
	arc.on = false
	parent.add_child(arc)
	return arc


func _ready() -> void:
	mesh = _strip
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if _light == null:
		_light = StandardMaterial3D.new()
		_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_light.cull_mode = BaseMaterial3D.CULL_DISABLED
		_light.vertex_color_use_as_albedo = true
	material_override = _light


func _process(delta: float) -> void:
	if not on:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = PACE * randf_range(0.6, 1.4)
	draw_now()


func draw_now() -> void:
	_strip.clear_surfaces()
	var camera := get_viewport().get_camera_3d()
	if camera == null or from.is_equal_approx(to):
		return
	var eye := to_local(camera.global_position)
	var points := PackedVector3Array()
	var long := from.distance_to(to)
	var drift := Vector3.ZERO
	for i: int in steps + 1:
		var t := float(i) / steps
		drift = drift * 0.6 + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * long * wander
		points.append(from.lerp(to, t) + drift * sin(t * PI))
	_ribbon(points, eye, width * 3.5, Color(0.12, 0.2, 0.55))
	_ribbon(points, eye, width, Color(0.85, 0.95, 1.0))


func _ribbon(points: PackedVector3Array, eye: Vector3, wide: float, color: Color) -> void:
	_strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in points.size():
		var along := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var side := along.cross(eye - points[i]).normalized() * wide * 0.5
		_strip.surface_set_color(color)
		_strip.surface_add_vertex(points[i] + side)
		_strip.surface_set_color(color)
		_strip.surface_add_vertex(points[i] - side)
	_strip.surface_end()
