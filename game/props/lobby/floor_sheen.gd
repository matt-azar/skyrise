class_name FloorSheen
extends MeshInstance3D
## A fresh shine or a wet patch on the floor, which fades. It works only while
## something is left to see.

const REDRAW := 0.1

var seconds := 24.0
var strength := 0.4

var _points: Array[Dictionary] = [] # {left, right, age, joined, wet}
var _wait := 0.0


## Makes one that lies in world space and goes when `from` does.
static func on_floor(from: Node3D, color: Color, new_seconds: float, new_strength: float) -> FloorSheen:
	var sheen := FloorSheen.new()
	sheen.name = "Sheen"
	sheen.top_level = true
	sheen.seconds = new_seconds
	sheen.strength = new_strength
	sheen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheen.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.03
	material.metallic_specular = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	sheen.material_override = material
	sheen.mesh = ImmediateMesh.new()
	from.add_child(sheen)
	sheen.global_transform = Transform3D.IDENTITY
	sheen.set_process(false)
	return sheen


## Adds a stretch between two points at the edges of the brush. `wet` is from 0 to 1.
func add(left: Vector3, right: Vector3, joined: bool, wet := 1.0) -> void:
	_points.append({"left": left, "right": right, "age": 0.0, "joined": joined, "wet": wet})
	set_process(true)


func size() -> int:
	return _points.size()


func _process(delta: float) -> void:
	for point: Dictionary in _points:
		point.age += delta
	while not _points.is_empty() and _points[0].age > seconds:
		_points.pop_front()
	_wait -= delta
	if _wait > 0.0 and not _points.is_empty():
		return
	_wait = REDRAW
	_draw_strip()
	if _points.is_empty():
		set_process(false)


func _draw_strip() -> void:
	var strip := mesh as ImmediateMesh
	strip.clear_surfaces()
	var drawn := false
	for i: int in range(1, _points.size()):
		if not _points[i].joined:
			continue
		if not drawn:
			strip.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			drawn = true
		var a := _points[i - 1]
		var b := _points[i]
		var tint_a := _tint(a)
		var tint_b := _tint(b)
		# Three strips across, so the sides fade out.
		for strand: Array in [[0.0, 0.18, 0.0, 1.0], [0.18, 0.82, 1.0, 1.0], [0.82, 1.0, 1.0, 0.0]]:
			var corners: Array[Array] = [
				[a, tint_a, 0], [b, tint_b, 0], [b, tint_b, 1], [a, tint_a, 0], [b, tint_b, 1], [a, tint_a, 1]]
			for corner: Array in corners:
				var side: int = corner[2]
				strip.surface_set_normal(Vector3.UP)
				strip.surface_set_color(Color(1, 1, 1, float(corner[1]) * float(strand[2 + side])))
				strip.surface_add_vertex((corner[0].left as Vector3).lerp(corner[0].right, strand[side]))
	if drawn:
		strip.surface_end()


func _tint(point: Dictionary) -> float:
	return strength * float(point.wet) * smoothstep(0.0, 0.4, point.age) * (1.0 - smoothstep(0.45, 1.0, point.age / seconds))
