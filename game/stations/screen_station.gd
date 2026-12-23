class_name ScreenStation
extends ActivityStation
## A station with a real interface drawn on an in-world screen.
##
## The station's origin is the centre of the glass, facing +Z. The screen draws
## once and then stops until somebody uses it.

@export var screen_size := Vector2(0.52, 0.325)
@export var pixels := Vector2i(1024, 640)
@export var view_distance := 0.3

var viewport: SubViewport


func _ready() -> void:
	wants_mouse = true
	view = Marker3D.new()
	view.position.z = view_distance
	add_child(view)
	viewport = SubViewport.new()
	viewport.size = pixels
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	viewport.add_child(_make_interface())
	var quad := QuadMesh.new()
	quad.size = screen_size
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_texture = viewport.get_texture()
	glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	quad.material = glow
	Blocks.add_mesh(self, "Glass", quad, Vector3.ZERO)
	Blocks.add_shape(self, "Shape", Vector3(screen_size.x + 0.06, screen_size.y + 0.06, 0.04), Vector3.ZERO)


## Override to supply the interface.
func _make_interface() -> Control:
	return Control.new()


func _begin() -> void:
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _finish() -> void:
	viewport.gui_release_focus()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _station_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var mouse := event.duplicate() as InputEventMouse
		mouse.position = _to_pixels(event.position)
		mouse.global_position = mouse.position
		viewport.push_input(mouse, true)
	else:
		viewport.push_input(event, true)


## Finds the interface pixel under a point in the game window.
func _to_pixels(at: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var plane := Plane(global_basis.z.normalized(), global_position)
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if hit == null:
		return Vector2(-1, -1)
	var local := to_local(hit)
	return Vector2(local.x / screen_size.x + 0.5, 0.5 - local.y / screen_size.y) * Vector2(pixels)
