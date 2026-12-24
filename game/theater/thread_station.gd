class_name ThreadStation
extends ActivityStation
## Threading the film: click each roller in the order the film runs.

signal threaded

## Where the rollers are, in this station's space, in order.
var points: Array = []

var _done := 0
var _markers: Array[MeshInstance3D] = []
var _path: MeshInstance3D
var _next: StandardMaterial3D
var _idle: StandardMaterial3D


func _init() -> void:
	super()
	prompt = "Thread the film"
	hint = "Click the glowing roller to lead the film around it"
	wants_mouse = true


func _ready() -> void:
	view = Marker3D.new()
	view.position = Vector3(0, 0, 0.72)
	add_child(view)
	Blocks.add_shape(self, "Shape", Vector3(0.42, 0.62, 0.06), Vector3.ZERO)
	_next = Blocks.paint("#ffb347 g3").duplicate()
	_idle = Blocks.paint("#5b4a30 r0.5").duplicate()
	for point: Vector3 in points:
		var dot := SphereMesh.new()
		dot.radius = 0.011
		dot.height = 0.022
		var marker := Blocks.add_mesh(self, "Marker", dot, point + Vector3(0, 0, 0.035))
		marker.hide()
		_markers.append(marker)
	_path = MeshInstance3D.new()
	add_child(_path)


func _begin() -> void:
	_done = 0
	_show()


func _finish() -> void:
	for marker: MeshInstance3D in _markers:
		marker.hide()
	_path.mesh = null


func _station_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var camera := get_viewport().get_camera_3d()
		var nearest := -1
		var best := get_viewport().get_visible_rect().size.y * 0.055
		for i: int in points.size():
			var away := camera.unproject_position(to_global(points[i])).distance_to(click.position)
			if away < best:
				best = away
				nearest = i
		if nearest >= 0:
			pick(nearest)
	elif event.is_action_pressed(&"interact"):
		pick(_done) # A controller or the E key follows the film along.


func pick(i: int) -> void:
	if player == null:
		return
	if i != _done:
		Sounds.play(self, "foley_ratchet", Vector3.ZERO, -26.0, 1.4)
		return
	_done += 1
	Sounds.play(self, "tile", Vector3.ZERO, -10.0, 0.9 + _done * 0.05)
	_show()
	if _done == points.size():
		await get_tree().create_timer(0.35).timeout
		if player != null:
			threaded.emit()
			leave()


func _show() -> void:
	for i: int in _markers.size():
		_markers[i].visible = i >= _done
		_markers[i].mesh.surface_set_material(0, _next if i == _done else _idle)
	var path: Array[Vector3] = [Vector3(0.23, 0.36, 0.03)]
	for i: int in _done:
		path.append(points[i])
	if path.size() > 1:
		path[path.size() - 1] += Vector3(-0.02, 0, 0)
		_path.mesh = Projector.ribbon(path)
